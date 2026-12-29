//
//  AppSettings.swift
//  MacBoost
//

import AppKit
import Combine
import ServiceManagement

enum MainTab: String, CaseIterable, Identifiable {
    case cleaner, largeFiles, system, history, settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cleaner: return t("Cleaner", "پاک‌سازی")
        case .largeFiles: return t("Large files", "فایل‌های حجیم")
        case .system: return t("System", "سیستم")
        case .history: return t("History", "تاریخچه")
        case .settings: return t("Settings", "تنظیمات")
        }
    }

    var symbol: String {
        switch self {
        case .cleaner: return "sparkles"
        case .largeFiles: return "doc.badge.ellipsis"
        case .system: return "gauge.with.dots.needle.50percent"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "slider.horizontal.3"
        }
    }
}

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return t("System", "سیستم")
        case .light: return t("Light", "روشن")
        case .dark: return t("Dark", "تیره")
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var next: AppearanceMode {
        switch self {
        case .system: return .light
        case .light: return .dark
        case .dark: return .system
        }
    }

    /// `nil` makes the app follow System Settings, including its automatic schedule.
    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

@MainActor
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private enum Key {
        static let language = "language"
        static let appearance = "appearance"
        static let scanOnLaunch = "scanOnLaunch"
        static let autoRefresh = "autoRefreshMinutes"
        static let minimumMB = "minimumItemMB"
        static let menuBar = "showMenuBar"
        static let ignored = "ignoredItems"
    }

    private let defaults = UserDefaults.standard

    /// Lives here (not in a view) so it survives a language change.
    @Published var tab: MainTab = .cleaner

    @Published var language: AppLanguage {
        didSet {
            L10n.current = language
            defaults.set(language.rawValue, forKey: Key.language)
        }
    }
    @Published var appearance: AppearanceMode {
        didSet {
            defaults.set(appearance.rawValue, forKey: Key.appearance)
            applyAppearance()
        }
    }
    @Published var scanOnLaunch: Bool {
        didSet { defaults.set(scanOnLaunch, forKey: Key.scanOnLaunch) }
    }
    /// 0 turns the live refresh off.
    @Published var autoRefreshMinutes: Int {
        didSet { defaults.set(autoRefreshMinutes, forKey: Key.autoRefresh) }
    }
    @Published var minimumItemMB: Int {
        didSet { defaults.set(minimumItemMB, forKey: Key.minimumMB) }
    }
    @Published var showMenuBar: Bool {
        didSet { defaults.set(showMenuBar, forKey: Key.menuBar) }
    }
    @Published private(set) var ignored: [String] {
        didSet { defaults.set(ignored, forKey: Key.ignored) }
    }
    @Published private(set) var launchAtLogin: Bool
    @Published private(set) var loginItemError: String?

    private init() {
        let store = UserDefaults.standard
        store.register(defaults: [
            Key.language: AppLanguage.english.rawValue,
            Key.scanOnLaunch: true,
            Key.autoRefresh: 1,
            Key.minimumMB: 1,
            Key.menuBar: true
        ])
        let saved = AppLanguage(rawValue: store.string(forKey: Key.language) ?? "") ?? .english
        language = saved
        appearance = AppearanceMode(rawValue: store.string(forKey: Key.appearance) ?? "") ?? .system
        scanOnLaunch = store.bool(forKey: Key.scanOnLaunch)
        autoRefreshMinutes = store.integer(forKey: Key.autoRefresh)
        minimumItemMB = store.integer(forKey: Key.minimumMB)
        showMenuBar = store.bool(forKey: Key.menuBar)
        ignored = store.stringArray(forKey: Key.ignored) ?? []
        launchAtLogin = SMAppService.mainApp.status == .enabled
        loginItemError = nil
        L10n.current = saved
    }

    /// Covers every window, sheet and the menu bar panel at once.
    func applyAppearance() {
        NSApplication.shared.appearance = appearance.nsAppearance
    }

    var minimumItemBytes: Int64 { Int64(minimumItemMB) * 1_000_000 }

    func ignore(_ id: String) {
        if !ignored.contains(id) { ignored.append(id) }
    }

    func stopIgnoring(_ id: String) {
        ignored.removeAll { $0 == id }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            loginItemError = nil
        } catch {
            loginItemError = error.localizedDescription
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}
