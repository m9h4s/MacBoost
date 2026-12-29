//
//  SystemStore.swift
//  MacBoost
//

import AppKit
import Combine

@MainActor
final class SystemStore: ObservableObject {
    @Published private(set) var snapshot = SystemSnapshot()
    @Published private(set) var cpuHistory: [Double] = []
    @Published private(set) var memoryHistory: [Double] = []
    @Published private(set) var downloadHistory: [Double] = []
    @Published private(set) var disk = DiskInfo.current()
    @Published private(set) var processes: [ProcessUsage] = []

    private let sampler = SystemSampler()
    private let historyLength = 60
    private var loop: Task<Void, Never>?

    init() {
        // The first reading only sets the baseline for CPU and network.
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.tick()
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
    }

    private func tick() async {
        let latest = await sampler.sample()
        snapshot = latest
        push(latest.cpu, to: &cpuHistory)
        push(latest.memoryFraction, to: &memoryHistory)
        push(latest.download, to: &downloadHistory)
        disk = await Task.detached(priority: .utility) { DiskInfo.current() }.value
    }

    func refreshNow() {
        Task { await self.tick() }
    }

    private func push(_ value: Double, to history: inout [Double]) {
        history.append(value)
        if history.count > historyLength { history.removeFirst(history.count - historyLength) }
    }

    /// Called only while the System screen is visible.
    func refreshProcesses() async {
        processes = await Task.detached(priority: .utility) {
            SystemSampler.topProcesses(limit: 8)
        }.value
    }

    private func application(for process: ProcessUsage) -> NSRunningApplication? {
        guard let path = process.appPath else { return nil }
        return NSWorkspace.shared.runningApplications.first { app in
            app.bundleURL?.path == path && app.activationPolicy == .regular
        }
    }

    func canQuit(_ process: ProcessUsage) -> Bool {
        guard let app = application(for: process) else { return false }
        return app.bundleIdentifier != Bundle.main.bundleIdentifier
            && app.bundleIdentifier != "com.apple.finder"
    }

    /// Asks politely, so the app can still offer to save open documents.
    func quit(_ process: ProcessUsage) {
        _ = application(for: process)?.terminate()
    }
}
