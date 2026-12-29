//
//  CleanerStore.swift
//  MacBoost
//
//  Drives the cleaner screen: scanning, ticking and cleaning.
//

import Foundation
import Combine

enum CheckState {
    case off, mixed, on
}

/// The two one-click cleanings offered in the menu bar.
enum QuickClean {
    /// Everything "Recommended" would tick.
    case apps
    /// /Library/Caches and /Library/Logs, with the administrator password.
    case system
}

struct CleanReport: Identifiable, Equatable {
    let id = UUID()
    var freed: Int64 = 0
    var cleanedItems = 0
    var failures: [String] = []
    var adminCancelled = false
    var stopped = false
    var freeBefore: Int64 = 0
    var freeAfter: Int64 = 0
}

@MainActor
final class CleanerStore: ObservableObject {
    enum Phase: Equatable {
        case idle, scanning, ready, cleaning
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var items: [CacheItem] = []
    @Published private(set) var selection: Set<String> = []
    @Published private(set) var progress: Double = 0
    @Published private(set) var currentName = ""
    @Published private(set) var disk = DiskInfo.current()
    @Published private(set) var hasFullDiskAccess = PermissionProbe.hasFullDiskAccess()
    @Published private(set) var lastScan: Date?
    @Published private(set) var isRefreshing = false
    /// Shown as a sheet in the main window.
    @Published var report: CleanReport?
    /// Shown inside the menu bar panel.
    @Published private(set) var quickReport: CleanReport?
    @Published private var runningKeys: Set<String> = []

    private var scanTask: Task<Void, Never>?
    private var stopRequested = false
    private let settings = AppSettings.shared
    private let parallelMeasurements = 4

    var isBusy: Bool { phase == .scanning || phase == .cleaning }

    // MARK: - Derived values

    /// Items big enough to show. Items still being measured are visible too.
    var visibleItems: [CacheItem] {
        let minimum = max(1, settings.minimumItemBytes)
        return items.filter { item in
            guard let bytes = item.bytes else { return true }
            return bytes >= minimum
        }
    }

    var selectedItems: [CacheItem] {
        visibleItems.filter { selection.contains($0.id) }
    }

    var foundBytes: Int64 { CleanerStore.total(visibleItems) }
    var selectedBytes: Int64 { CleanerStore.total(selectedItems) }

    static func total(_ items: [CacheItem]) -> Int64 {
        items.reduce(0) { $0 + ($1.bytes ?? 0) }
    }

    func isRunning(_ item: CacheItem) -> Bool {
        if let bundleID = item.bundleID, runningKeys.contains(bundleID.lowercased()) { return true }
        return runningKeys.contains(item.name.lowercased())
    }

    func isRecommended(_ item: CacheItem) -> Bool {
        item.risk == .safe && !item.needsAdmin && !isRunning(item)
    }

    func items(for kind: QuickClean) -> [CacheItem] {
        switch kind {
        case .apps: return visibleItems.filter { isRecommended($0) }
        case .system: return visibleItems.filter { $0.needsAdmin }
        }
    }

    func updateRunningApps() {
        let latest = AppResolver.shared.runningKeys()
        if latest != runningKeys { runningKeys = latest }
    }

    func dismissQuickReport() {
        if quickReport != nil { quickReport = nil }
    }

    // MARK: - Selection

    func state(of group: [CacheItem]) -> CheckState {
        let ticked = group.filter { selection.contains($0.id) }.count
        if ticked == 0 { return .off }
        return ticked == group.count ? .on : .mixed
    }

    func toggle(_ item: CacheItem) {
        if selection.contains(item.id) {
            selection.remove(item.id)
        } else {
            selection.insert(item.id)
        }
    }

    func toggle(_ group: [CacheItem]) {
        let ids = group.map(\.id)
        if state(of: group) == .on {
            selection.subtract(ids)
        } else {
            selection.formUnion(ids)
        }
    }

    func selectRecommended() {
        selection = Set(visibleItems.filter { isRecommended($0) }.map(\.id))
    }

    func selectAll() {
        selection = Set(visibleItems.map(\.id))
    }

    func selectNone() {
        selection = []
    }

    func ignore(_ item: CacheItem) {
        settings.ignore(item.id)
        selection.remove(item.id)
        items.removeAll { $0.id == item.id }
    }

    // MARK: - Scanning

    func scan() {
        guard phase != .cleaning else { return }
        scanTask?.cancel()
        scanTask = Task { await self.runScan(keepingSelection: false) }
    }

    /// Measures again without disturbing what the user has ticked.
    func refresh() {
        guard phase == .ready, !isRefreshing else { return }
        scanTask?.cancel()
        scanTask = Task { await self.runScan(keepingSelection: true) }
    }

    func cancelScan() {
        guard phase == .scanning else { return }
        scanTask?.cancel()
        dropUnmeasured()
        phase = .ready
    }

    /// Without this, items of an interrupted scan would show a spinner forever.
    private func dropUnmeasured() {
        items.removeAll { $0.bytes == nil }
    }

    private func runScan(keepingSelection: Bool) async {
        if keepingSelection {
            isRefreshing = true
        } else {
            phase = .scanning
            items = []
            selection = []
            progress = 0
        }
        defer { isRefreshing = false }

        updateRunningApps()
        let ignored = Set(settings.ignored)

        let discovery = await Task.detached(priority: .userInitiated) { () -> (Bool, [CacheItem], DiskInfo) in
            let access = PermissionProbe.hasFullDiskAccess()
            return (access, CacheCatalog.discover(fullDiskAccess: access), DiskInfo.current())
        }.value
        if Task.isCancelled { return }

        hasFullDiskAccess = discovery.0
        disk = discovery.2

        var found: [CacheItem] = []
        for candidate in discovery.1 where !ignored.contains(candidate.id) {
            var item = candidate
            // Replace names like "com.vendor.App" with the real app name.
            if item.name.contains("."), let resolved = AppResolver.shared.name(for: item.bundleID) {
                item.name = resolved
            }
            found.append(item)
        }

        if keepingSelection {
            // Show the previous sizes until the new ones arrive.
            let previous = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            for index in found.indices {
                if let old = previous[found[index].id] {
                    found[index].bytes = old.bytes
                    found[index].fileCount = old.fileCount
                }
            }
            selection.formIntersection(found.map(\.id))
        }
        items = found

        await measure(found, selectRecommended: !keepingSelection)
        if Task.isCancelled { return }

        lastScan = Date()
        progress = 1
        if phase == .scanning { phase = .ready }
    }

    private func measure(_ targets: [CacheItem], selectRecommended: Bool) async {
        guard !targets.isEmpty else { return }
        let total = targets.count
        var done = 0
        var pending: [ItemMeasurement] = []
        var lastFlush = Date()

        await withTaskGroup(of: ItemMeasurement.self) { group in
            var next = 0

            while next < min(parallelMeasurements, total) {
                let target = targets[next]
                next += 1
                group.addTask(priority: .utility) {
                    ItemMeasurement(id: target.id, size: DiskScanner.measure(target.paths))
                }
            }

            while let measurement = await group.next() {
                if Task.isCancelled { break }
                done += 1
                pending.append(measurement)

                if next < total {
                    let target = targets[next]
                    next += 1
                    group.addTask(priority: .utility) {
                        ItemMeasurement(id: target.id, size: DiskScanner.measure(target.paths))
                    }
                }

                // Batch updates so that hundreds of tiny folders do not redraw the list each time.
                if pending.count >= 12 || Date().timeIntervalSince(lastFlush) > 0.12 || done == total {
                    apply(pending, selectRecommended: selectRecommended)
                    pending.removeAll()
                    lastFlush = Date()
                    progress = Double(done) / Double(total)
                }
            }
            group.cancelAll()
        }
    }

    private func apply(_ measurements: [ItemMeasurement], selectRecommended: Bool) {
        let sizes = Dictionary(measurements.map { ($0.id, $0.size) }, uniquingKeysWith: { first, _ in first })
        var updated = items
        var ticked = selection
        for index in updated.indices {
            guard let size = sizes[updated[index].id] else { continue }
            updated[index].bytes = size.bytes
            updated[index].fileCount = size.files
            if selectRecommended, size.bytes >= max(1, settings.minimumItemBytes), isRecommended(updated[index]) {
                ticked.insert(updated[index].id)
            }
        }
        items = updated
        selection = ticked
    }

    // MARK: - Cleaning

    func stopCleaning() {
        stopRequested = true
    }

    func cleanSelected() async {
        if let result = await clean(selectedItems) { report = result }
    }

    func quickClean(_ kind: QuickClean) async {
        // An app may have been opened since the last scan.
        updateRunningApps()
        if let result = await clean(items(for: kind)) { quickReport = result }
    }

    private func clean(_ targets: [CacheItem]) async -> CleanReport? {
        guard phase == .ready, !targets.isEmpty else { return nil }

        scanTask?.cancel()
        dropUnmeasured()
        phase = .cleaning
        stopRequested = false
        progress = 0

        var result = CleanReport()
        result.freeBefore = DiskInfo.current().free

        let userItems = targets.filter { !$0.needsAdmin }
        let adminItems = targets.filter { $0.needsAdmin }
        let steps = userItems.count + (adminItems.isEmpty ? 0 : 1)
        var cleanedNames: [String] = []

        for (index, item) in userItems.enumerated() {
            if stopRequested {
                result.stopped = true
                break
            }
            currentName = item.name
            let outcome = await Task.detached(priority: .userInitiated) {
                CacheCleaner.clean(item)
            }.value
            result.freed += outcome.freed
            result.failures += outcome.failures
            if outcome.freed > 0 { cleanedNames.append(item.name) }
            update(item.id, bytes: outcome.remaining)
            progress = Double(index + 1) / Double(steps)
        }

        if !adminItems.isEmpty && !stopRequested {
            currentName = CacheGroup.system.title
            let outcome = await Task.detached(priority: .userInitiated) {
                CacheCleaner.cleanAsAdministrator(adminItems)
            }.value
            result.freed += outcome.freed
            result.failures += outcome.failures
            result.adminCancelled = outcome.cancelled
            if outcome.freed > 0 { cleanedNames += adminItems.map(\.name) }
            await remeasure(adminItems)
        }

        result.cleanedItems = cleanedNames.count
        disk = await Task.detached { DiskInfo.current() }.value
        result.freeAfter = disk.free

        if result.freed > 0 {
            HistoryStore.shared.add(CleanRecord(
                freed: result.freed, items: cleanedNames, failures: result.failures.count
            ))
        }

        progress = 1
        currentName = ""
        phase = .ready
        return result
    }

    private func update(_ id: String, bytes: Int64) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].bytes = bytes
        selection.remove(id)
    }

    private func remeasure(_ targets: [CacheItem]) async {
        for target in targets {
            let size = await Task.detached { DiskScanner.measure(target.paths) }.value
            update(target.id, bytes: size.bytes)
        }
    }
}
