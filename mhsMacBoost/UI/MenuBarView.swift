//
//  MenuBarView.swift
//  MacBoost
//
//  The panel under the menu bar icon: live numbers, refresh and quick cleaning.
//

import SwiftUI
import AppKit

struct MenuBarView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var cleaner: CleanerStore
    @EnvironmentObject private var system: SystemStore
    @Environment(\.openWindow) private var openWindow

    /// The quick cleaning that is waiting for a second click.
    @State private var pending: QuickClean?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            gauges
            facts
            cleaning
            footer
        }
        .padding(16)
        .frame(width: 348)
        .background(GlassBackground())
        .glassEnvironment()
        .id(settings.language)
        .onAppear { cleaner.updateRunningApps() }
        .onDisappear { pending = nil }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text("MacBoost").font(.glass(15, bold: true))
                Text(statusText)
                    .font(.glass(10))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            iconButton(settings.appearance.symbol,
                       t("Appearance: ", "ظاهر: ") + settings.appearance.title) {
                settings.appearance = settings.appearance.next
            }
            refreshButton
            iconButton("power", t("Quit MacBoost", "خروج از MacBoost")) {
                NSApp.terminate(nil)
            }
        }
    }

    private var statusText: String {
        switch cleaner.phase {
        case .idle: return t("Not scanned yet", "هنوز اسکن نشده")
        case .scanning: return t("Scanning ", "در حال اسکن ") + Fmt.percent(cleaner.progress)
        case .cleaning: return t("Cleaning ", "پاک‌سازی ") + cleaner.currentName
        case .ready:
            if cleaner.isRefreshing { return t("Refreshing sizes", "به‌روزرسانی حجم‌ها") }
            guard let date = cleaner.lastScan else { return t("Ready", "آماده") }
            return t("Measured at ", "اندازه‌گیری: ") + Fmt.date(date)
        }
    }

    private var isWorking: Bool { cleaner.isBusy || cleaner.isRefreshing }

    @ViewBuilder
    private var refreshButton: some View {
        if isWorking {
            ProgressView()
                .controlSize(.small)
                .frame(width: 30, height: 30)
        } else {
            iconButton("arrow.clockwise", t("Refresh everything", "به‌روزرسانی همه")) { refresh() }
                .keyboardShortcut("r", modifiers: .command)
        }
    }

    private func refresh() {
        pending = nil
        cleaner.dismissQuickReport()
        system.refreshNow()
        if cleaner.phase == .ready {
            cleaner.refresh()
        } else {
            cleaner.scan()
        }
    }

    private func iconButton(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.secondary)
                .frame(width: 30, height: 30)
                .background(Theme.control, in: Circle())
                .overlay { Circle().strokeBorder(Theme.border, lineWidth: 1) }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }

    // MARK: Numbers

    private var gauges: some View {
        HStack(spacing: 0) {
            gauge(t("CPU", "پردازنده"), system.snapshot.cpu, Theme.accent)
            gauge(t("Memory", "حافظه"), system.snapshot.memoryFraction, Theme.violet)
            gauge(t("Disk", "دیسک"), system.disk.usedFraction, Theme.teal)
            if let battery = system.snapshot.battery {
                gauge(t("Battery", "باتری"), battery.level,
                      battery.level <= 0.2 && !battery.isPluggedIn ? Theme.negative : Theme.positive)
            }
        }
        .glassCard(padding: 12, radius: 18)
    }

    private func gauge(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 5) {
            RingGauge(fraction: value, color: color, size: 52)
            Text(title).font(.glass(10)).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var facts: some View {
        HStack(spacing: 10) {
            Label(Fmt.bytes(system.disk.free) + t(" free", " آزاد"), systemImage: "internaldrive")
            Spacer(minLength: 0)
            Label(Fmt.speed(system.snapshot.download), systemImage: "arrow.down")
            Label(Fmt.speed(system.snapshot.upload), systemImage: "arrow.up")
        }
        .font(.glass(10))
        .foregroundStyle(Theme.secondary)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .padding(.horizontal, 4)
    }

    // MARK: Quick cleaning

    private var cleaning: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(t("Quick clean", "پاک‌سازی سریع")).font(.glass(13, bold: true))

            if let pending {
                confirmation(pending)
            } else {
                quickRow(.apps)
                Divider().overlay(Theme.border)
                quickRow(.system)
            }

            if let report = cleaner.quickReport { result(report) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 14, radius: 18)
    }

    private func quickRow(_ kind: QuickClean) -> some View {
        let bytes = CleanerStore.total(cleaner.items(for: kind))
        return HStack(spacing: 10) {
            Image(systemName: kind.symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(kind.color)
                .frame(width: 30, height: 30)
                .background(kind.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(kind.title).font(.glass(12, bold: true))
                Text(kind.detail).font(.glass(10)).foregroundStyle(Theme.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 4)
            Button {
                cleaner.dismissQuickReport()
                pending = kind
            } label: {
                Text(Fmt.bytes(bytes))
                    .font(.glass(12, bold: true))
                    .foregroundStyle(bytes > 0 ? kind.color : Theme.secondary)
            }
            .buttonStyle(SecondaryButtonStyle(compact: true))
            .disabled(cleaner.phase != .ready || bytes == 0)
            .fixedSize()
            .help(t("Clean", "پاک‌سازی"))
            .accessibilityLabel(kind.title + ", " + Fmt.bytes(bytes))
            .accessibilityHint(t("Clean", "پاک‌سازی"))
        }
    }

    private func confirmation(_ kind: QuickClean) -> some View {
        let bytes = Fmt.bytes(CleanerStore.total(cleaner.items(for: kind)))
        return VStack(alignment: .leading, spacing: 10) {
            Text(kind.question)
                .font(.glass(12))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button(t("Cancel", "انصراف")) { pending = nil }
                    .buttonStyle(SecondaryButtonStyle())
                Button {
                    pending = nil
                    Task { await cleaner.quickClean(kind) }
                } label: {
                    Text(t("Clean \(bytes)", "پاک‌سازی \(bytes)")).frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    private func result(_ report: CleanReport) -> some View {
        let succeeded = report.freed > 0
        let text: String
        if succeeded {
            text = t("\(Fmt.bytes(report.freed)) freed", "\(Fmt.bytes(report.freed)) آزاد شد")
        } else if report.adminCancelled {
            text = t("Skipped, no password entered", "رمز وارد نشد؛ چیزی پاک نشد")
        } else {
            text = t("Nothing could be removed", "چیزی حذف نشد")
        }
        return Label(text, systemImage: succeeded ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
            .font(.glass(12, bold: true))
            .foregroundStyle(succeeded ? Theme.positive : Theme.goldText)
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: 8) {
            Button {
                open(.cleaner)
            } label: {
                Text(t("Open MacBoost", "باز کردن MacBoost")).frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())

            Button {
                open(.settings)
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .buttonStyle(SecondaryButtonStyle())
            .help(t("Settings", "تنظیمات"))
            .accessibilityLabel(t("Settings", "تنظیمات"))
        }
    }

    private func open(_ tab: MainTab) {
        settings.tab = tab
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
    }
}

private extension QuickClean {
    var title: String {
        switch self {
        case .apps: return t("App caches", "کش برنامه‌ها")
        case .system: return t("System caches", "کش‌های سیستمی")
        }
    }

    var detail: String {
        switch self {
        case .apps: return t("Safe ones, closed apps only", "موارد امن، فقط برنامه‌های بسته")
        case .system: return t("Asks for your password", "رمز مک را می‌پرسد")
        }
    }

    var question: String {
        switch self {
        case .apps:
            return t("Delete the recommended caches? Apps rebuild them when needed.",
                     "کش‌های پیشنهادی حذف شوند؟ برنامه‌ها در صورت نیاز دوباره آن‌ها را می‌سازند.")
        case .system:
            return t("Delete the caches and logs shared by all users? macOS will ask for your password.",
                     "کش‌ها و لاگ‌های مشترک همهٔ کاربران حذف شوند؟ macOS رمز شما را می‌پرسد.")
        }
    }

    var symbol: String {
        switch self {
        case .apps: return "sparkles"
        case .system: return "gearshape.2.fill"
        }
    }

    var color: Color {
        switch self {
        case .apps: return Theme.accent
        case .system: return Theme.amber
        }
    }
}
