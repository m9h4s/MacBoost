//
//  CleanerView.swift
//  MacBoost
//
//  The main screen: what is using space, what is ticked, and how much free space
//  you will have afterwards.
//

import SwiftUI
import AppKit

struct CleanerView: View {
    @EnvironmentObject private var cleaner: CleanerStore

    @State private var query = ""
    @State private var collapsed: Set<CacheGroup> = []
    @State private var showingAll: Set<CacheGroup> = []
    @State private var isConfirming = false

    private let previewRows = 6

    var body: some View {
        VStack(spacing: 16) {
            CleanerHero(isConfirming: $isConfirming)
            toolbar
            ScrollView {
                VStack(spacing: 14) {
                    if !cleaner.hasFullDiskAccess && cleaner.phase != .idle {
                        FullDiskAccessCard()
                    }
                    groupList
                }
                .padding(.bottom, 28)
            }
            .scrollIndicators(.automatic)
        }
        .sheet(isPresented: $isConfirming) {
            ConfirmSheet()
                .environmentObject(cleaner)
        }
        .sheet(item: $cleaner.report.deferred()) { report in
            ReportSheet(report: report)
        }
    }

    // MARK: Toolbar

    private var toolbar: some View {
        HStack(spacing: 8) {
            SearchField(text: $query, prompt: t("Search caches", "جست‌وجو در کش‌ها"))
                .frame(maxWidth: 280)

            if let date = cleaner.lastScan {
                HStack(spacing: 6) {
                    if cleaner.isRefreshing {
                        ProgressView().controlSize(.mini)
                    }
                    Text(t("Measured at ", "اندازه‌گیری در ") + Fmt.date(date))
                }
                .font(.glass(11))
                .foregroundStyle(Theme.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            Group {
                Button(t("Recommended", "پیشنهادی")) { cleaner.selectRecommended() }
                    .help(t("Ticks everything that is safe and not in use right now",
                            "همهٔ موارد امنی را که الان در حال استفاده نیستند تیک می‌زند"))
                Button(t("All", "همه")) { cleaner.selectAll() }
                Button(t("None", "هیچ‌کدام")) { cleaner.selectNone() }
            }
            .buttonStyle(SecondaryButtonStyle(compact: true))
            .disabled(cleaner.items.isEmpty || cleaner.phase == .cleaning)
        }
    }

    // MARK: Groups

    private func rows(in group: CacheGroup, from items: [CacheItem]) -> [CacheItem] {
        items
            .filter { item in
                guard item.group == group else { return false }
                guard !query.isEmpty else { return true }
                return item.name.localizedCaseInsensitiveContains(query)
                    || item.primaryPath.localizedCaseInsensitiveContains(query)
            }
            .sorted { first, second in
                let left = first.bytes ?? -1
                let right = second.bytes ?? -1
                return left == right ? first.name < second.name : left > right
            }
    }

    @ViewBuilder
    private var groupList: some View {
        let visible = cleaner.visibleItems
        let sections = CacheGroup.allCases
            .map { GroupSection(group: $0, items: rows(in: $0, from: visible)) }
            .filter { !$0.items.isEmpty }

        if sections.isEmpty {
            emptyState
        } else {
            ForEach(sections) { section in
                card(for: section)
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if cleaner.phase == .scanning {
            EmptyState(symbol: "magnifyingglass",
                       title: t("Looking for caches…", "در حال پیدا کردن کش‌ها…"),
                       message: t("Results appear here as they are measured.",
                                  "نتیجه‌ها هم‌زمان با اندازه‌گیری همین‌جا دیده می‌شوند."))
        } else if !query.isEmpty {
            EmptyState(symbol: "text.magnifyingglass",
                       title: t("Nothing matches “\(query)”", "موردی با «\(query)» پیدا نشد"),
                       message: t("Try an app name or part of a folder path.",
                                  "نام برنامه یا بخشی از مسیر پوشه را امتحان کنید."))
        } else if cleaner.phase == .idle {
            EmptyState(symbol: "sparkles",
                       title: t("Ready when you are", "آمادهٔ شروع"),
                       message: t("Scan to see which apps keep caches and how much space they take. Nothing is deleted by scanning.",
                                  "اسکن کنید تا ببینید کدام برنامه‌ها کش دارند و چقدر فضا گرفته‌اند. اسکن چیزی را پاک نمی‌کند."))
        } else {
            EmptyState(symbol: "checkmark.circle",
                       title: t("Nothing left to clean", "چیزی برای پاک‌سازی نمانده"),
                       message: t("Smaller items can be shown from Settings.",
                                  "موارد کوچک‌تر را می‌توانید از تنظیمات نمایش دهید."))
        }
    }

    private func toggleOpen(_ group: CacheGroup) {
        if collapsed.contains(group) {
            collapsed.remove(group)
        } else {
            collapsed.insert(group)
        }
    }

    private func card(for section: GroupSection) -> some View {
        // While searching, every match is shown.
        let isOpen = !query.isEmpty || !collapsed.contains(section.group)
        let isComplete = !query.isEmpty || showingAll.contains(section.group)
        let shown = isComplete ? section.items : Array(section.items.prefix(previewRows))
        let hiddenCount = section.items.count - shown.count

        return VStack(spacing: 0) {
            GroupHeader(section: section, isOpen: isOpen) {
                withAnimation(.easeOut(duration: 0.16)) { toggleOpen(section.group) }
            }
            if isOpen {
                ForEach(shown) { item in
                    Divider().overlay(Theme.border.opacity(0.6))
                    CacheRow(item: item, largest: section.items.first?.bytes ?? 0)
                }
                if hiddenCount > 0 {
                    Divider().overlay(Theme.border.opacity(0.6))
                    Button {
                        showingAll.insert(section.group)
                    } label: {
                        Text(t("Show \(hiddenCount) more", "نمایش \(Fmt.count(hiddenCount)) مورد دیگر"))
                            .font(.glass(12, bold: true))
                            .foregroundStyle(Theme.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .glassCard(padding: 0)
        .disabled(cleaner.phase == .cleaning)
    }
}

private struct GroupSection: Identifiable {
    let group: CacheGroup
    let items: [CacheItem]
    var id: String { group.id }
}

// MARK: - Hero

private struct CleanerHero: View {
    @EnvironmentObject private var cleaner: CleanerStore
    @Binding var isConfirming: Bool

    init(isConfirming: Binding<Bool>) {
        _isConfirming = isConfirming
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 24) {
                summary
                Spacer(minLength: 12)
                actions
            }
            CapacityBar(segments: segments)
            legend
        }
        .padding(24)
        .background(heroSurface)
        .overlay {
            RoundedRectangle(cornerRadius: Theme.heroRadius, style: .continuous)
                .strokeBorder(Theme.highlight, lineWidth: 1)
        }
        .shadow(color: Theme.shadow.opacity(0.12), radius: 30, y: 16)
    }

    private var heroSurface: some View {
        ZStack {
            Theme.card
            RadialGradient(colors: [Theme.glowBlue.opacity(0.8), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 520)
            RadialGradient(colors: [Theme.glowViolet.opacity(0.55), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 420)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.heroRadius, style: .continuous))
    }

    // MARK: Left side

    @ViewBuilder
    private var summary: some View {
        switch cleaner.phase {
        case .cleaning:
            VStack(alignment: .leading, spacing: 8) {
                Text(t("Cleaning", "در حال پاک‌سازی")).font(.glass(24, bold: true))
                Text(cleaner.currentName)
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
                ProgressView(value: cleaner.progress).frame(maxWidth: 360)
            }
        default:
            VStack(alignment: .leading, spacing: 2) {
                Text(t("Will be freed", "فضایی که آزاد می‌شود"))
                    .font(.glass(12))
                    .foregroundStyle(Theme.blueText)
                BigSize(bytes: cleaner.selectedBytes, size: 40)
                Text(countText)
                    .font(.glass(13))
                    .foregroundStyle(Theme.secondary)
                if cleaner.phase == .scanning {
                    ProgressView(value: cleaner.progress)
                        .frame(maxWidth: 300)
                        .padding(.top, 6)
                }
            }
        }
    }

    private var countText: String {
        let ticked = cleaner.selectedItems.count
        let all = cleaner.visibleItems.count
        let found = Fmt.bytes(cleaner.foundBytes)
        return t("\(ticked) of \(all) items ticked, \(found) found",
                 "\(Fmt.count(ticked)) مورد از \(Fmt.count(all)) تیک خورده، \(found) پیدا شده")
    }

    // MARK: Right side

    @ViewBuilder
    private var actions: some View {
        switch cleaner.phase {
        case .cleaning:
            Button(t("Stop", "توقف")) { cleaner.stopCleaning() }
                .buttonStyle(SecondaryButtonStyle())
        case .scanning:
            Button(t("Stop scan", "توقف اسکن")) { cleaner.cancelScan() }
                .buttonStyle(SecondaryButtonStyle())
        case .idle:
            Button(t("Scan", "اسکن")) { cleaner.scan() }
                .buttonStyle(PrimaryButtonStyle())
        case .ready:
            HStack(spacing: 10) {
                Button {
                    cleaner.scan()
                } label: {
                    Label(t("Scan again", "اسکن دوباره"), systemImage: "arrow.clockwise")
                }
                .buttonStyle(SecondaryButtonStyle())
                .keyboardShortcut("r", modifiers: .command)

                Button {
                    isConfirming = true
                } label: {
                    Label(cleanTitle, systemImage: "sparkles")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(cleaner.selectedBytes == 0)
                .keyboardShortcut(.return, modifiers: .command)
            }
        }
    }

    private var cleanTitle: String {
        guard cleaner.selectedBytes > 0 else { return t("Clean", "پاک‌سازی") }
        let size = Fmt.bytes(cleaner.selectedBytes)
        return t("Clean \(size)", "پاک‌سازی \(size)")
    }

    // MARK: Disk

    private var segments: [BarSegment] {
        let disk = cleaner.disk
        let selected = cleaner.selectedBytes
        let unticked = max(0, cleaner.foundBytes - selected)
        let other = max(0, disk.used - cleaner.foundBytes)
        return [
            BarSegment(id: "other", label: t("Other data", "داده‌های دیگر"),
                       bytes: other, color: Theme.otherData),
            BarSegment(id: "unticked", label: t("Caches kept", "کش‌های باقی‌مانده"),
                       bytes: unticked, color: Theme.amber),
            BarSegment(id: "selected", label: t("Ticked", "تیک‌خورده"),
                       bytes: selected, color: Theme.accent),
            BarSegment(id: "free", label: t("Free now", "آزاد فعلی"),
                       bytes: disk.free, color: Theme.neutralFill)
        ]
    }

    private var legend: some View {
        HStack(spacing: 18) {
            ForEach(segments) { LegendItem(segment: $0) }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Text(t("Free after cleaning", "آزاد پس از پاک‌سازی"))
                    .foregroundStyle(Theme.secondary)
                Text(Fmt.bytes(cleaner.disk.free + cleaner.selectedBytes))
                    .font(.glass(14, bold: true))
                    .foregroundStyle(Theme.positive)
            }
            .font(.glass(12))
            .fixedSize()
        }
    }
}

// MARK: - Rows

private struct GroupHeader: View {
    @EnvironmentObject private var cleaner: CleanerStore
    let section: GroupSection
    let isOpen: Bool
    let onToggleOpen: () -> Void

    init(section: GroupSection, isOpen: Bool, onToggleOpen: @escaping () -> Void) {
        self.section = section
        self.isOpen = isOpen
        self.onToggleOpen = onToggleOpen
    }

    private var ticked: Int64 {
        CleanerStore.total(section.items.filter { cleaner.selection.contains($0.id) })
    }

    var body: some View {
        let state = cleaner.state(of: section.items)
        let color = Theme.color(for: section.group)

        HStack(spacing: 14) {
            Button {
                cleaner.toggle(section.items)
            } label: {
                CheckMark(state: state).padding(4).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(section.group.title)
            .accessibilityValue(state.spoken)

            Button(action: onToggleOpen) {
                HStack(spacing: 14) {
                    Image(systemName: section.group.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(color)
                        .frame(width: 36, height: 36)
                        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(section.group.title).font(.glass(15, bold: true))
                        Text(section.group.subtitle)
                            .font(.glass(11))
                            .foregroundStyle(Theme.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 12)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(Fmt.bytes(CleanerStore.total(section.items))).font(.glass(15, bold: true))
                        Text(t("\(Fmt.bytes(ticked)) ticked", "\(Fmt.bytes(ticked)) تیک‌خورده"))
                            .font(.glass(11))
                            .foregroundStyle(ticked > 0 ? Theme.accent : Theme.secondary)
                    }
                    .fixedSize()
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.secondary)
                        .frame(width: 16)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(isOpen ? t("Collapse", "بستن") : t("Expand", "باز کردن"))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }
}

private struct CacheRow: View {
    @EnvironmentObject private var cleaner: CleanerStore
    let item: CacheItem
    let largest: Int64

    @State private var isHovering = false

    init(item: CacheItem, largest: Int64) {
        self.item = item
        self.largest = largest
    }

    var body: some View {
        let isTicked = cleaner.selection.contains(item.id)

        Button {
            cleaner.toggle(item)
        } label: {
            HStack(spacing: 14) {
                CheckMark(state: isTicked ? .on : .off).padding(4)
                icon
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(item.group == .trash ? item.group.title : item.name)
                            .font(.glass(13, bold: true))
                            .lineLimit(1)
                        tags
                    }
                    detail
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                size
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .background(isHovering ? Theme.hover.opacity(0.6) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityAddTraits(isTicked ? .isSelected : [])
        .contextMenu { menu }
    }

    @ViewBuilder
    private var icon: some View {
        if let image = AppResolver.shared.icon(for: item.bundleID) {
            Image(nsImage: image).resizable().frame(width: 26, height: 26)
        } else {
            Image(systemName: item.group.symbol)
                .font(.system(size: 13))
                .foregroundStyle(Theme.color(for: item.group))
                .frame(width: 26, height: 26)
        }
    }

    @ViewBuilder
    private var tags: some View {
        if cleaner.isRunning(item) {
            Tag(t("Open now", "در حال اجرا"), .blue)
        }
        if item.needsAdmin {
            Tag(t("Password", "نیازمند رمز"), .gold)
        } else if item.risk == .review {
            Tag(t("Review first", "اول بررسی کنید"), .violet)
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let note = item.note {
            Text(note.text)
                .font(.glass(11))
                .foregroundStyle(Theme.secondary)
                .lineLimit(1)
                .help(item.paths.joined(separator: "\n"))
        } else {
            Text((item.primaryPath as NSString).abbreviatingWithTildeInPath)
                .font(.glass(11))
                .foregroundStyle(Theme.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .alwaysLeftToRight()
                .help(item.paths.joined(separator: "\n"))
        }
    }

    @ViewBuilder
    private var size: some View {
        if let bytes = item.bytes {
            HStack(spacing: 12) {
                shareBar(bytes)
                VStack(alignment: .trailing, spacing: 0) {
                    Text(Fmt.bytes(bytes)).font(.glass(13, bold: true))
                    Text(t("\(item.fileCount) files", "\(Fmt.count(item.fileCount)) فایل"))
                        .font(.glass(10))
                        .foregroundStyle(Theme.secondary)
                }
                .frame(width: 118, alignment: .trailing)
            }
        } else {
            ProgressView().controlSize(.small).frame(width: 118, alignment: .trailing)
        }
    }

    /// Size compared with the largest item of the same group.
    private func shareBar(_ bytes: Int64) -> some View {
        let fraction = largest > 0 ? CGFloat(Double(bytes) / Double(largest)) : 0
        return ZStack(alignment: .leading) {
            Capsule().fill(Theme.neutralFill)
            Capsule()
                .fill(Theme.color(for: item.group).opacity(0.75))
                .frame(width: max(3, 90 * min(1, fraction)))
        }
        .frame(width: 90, height: 5)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var menu: some View {
        Button(t("Show in Finder", "نمایش در Finder")) {
            let urls = item.paths.map { URL(fileURLWithPath: $0) }
            NSWorkspace.shared.activateFileViewerSelecting(urls)
        }
        Button(t("Copy path", "کپی مسیر")) {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(item.primaryPath, forType: .string)
        }
        Divider()
        Button(t("Never show this again", "دیگر نشان نده")) {
            cleaner.ignore(item)
        }
    }
}

private extension CheckState {
    var spoken: String {
        switch self {
        case .on: return t("Ticked", "تیک‌خورده")
        case .off: return t("Not ticked", "بدون تیک")
        case .mixed: return t("Partly ticked", "بخشی تیک‌خورده")
        }
    }
}

// MARK: - Full Disk Access

struct FullDiskAccessCard: View {
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.fill")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.goldText)
                .frame(width: 36, height: 36)
                .background(Theme.goldFill, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(t("Some caches are hidden", "بعضی کش‌ها دیده نمی‌شوند"))
                    .font(.glass(14, bold: true))
                Text(t("Safari, sandboxed apps and the Trash need Full Disk Access. Turn it on for MacBoost, then scan again.",
                       "Safari، برنامه‌های سندباکس و سطل زباله به Full Disk Access نیاز دارند. آن را برای MacBoost روشن و دوباره اسکن کنید."))
                    .font(.glass(12))
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            Button(t("Open System Settings", "باز کردن System Settings")) {
                SystemSettingsLink.openFullDiskAccess()
            }
            .buttonStyle(SecondaryButtonStyle(compact: true))
            .fixedSize()
        }
        .glassCard(padding: 16)
    }
}

enum SystemSettingsLink {
    @MainActor
    static func openFullDiskAccess() {
        let address = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}
