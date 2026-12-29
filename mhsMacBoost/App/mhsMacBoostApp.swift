//
//  mhsMacBoostApp.swift
//  MacBoost
//
//  Created by Mohammad Hossein Soleymani.
//

import SwiftUI
import AppKit

@main
struct mhsMacBoostApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var settings = AppSettings.shared

    // Kept alive here but not observed: only the views that show this data should
    // redraw when it changes, not the whole scene tree.
    @State private var history = HistoryStore.shared
    @State private var cleaner = CleanerStore()
    @State private var largeFiles = LargeFilesStore()
    @State private var system = SystemStore()

    init() {
        FontLoader.registerBundledFonts()
    }

    /// MenuBarExtra writes this value back on every scene update. Publishing it even
    /// when nothing changed would trigger the next update, and so on without end.
    private var menuBarIsShown: Binding<Bool> {
        Binding(
            get: { settings.showMenuBar },
            set: { newValue in
                guard newValue != settings.showMenuBar else { return }
                Task { @MainActor in
                    if settings.showMenuBar != newValue { settings.showMenuBar = newValue }
                }
            }
        )
    }

    var body: some Scene {
        Window("MacBoost", id: "main") {
            RootView()
                .environmentObject(settings)
                .environmentObject(history)
                .environmentObject(cleaner)
                .environmentObject(largeFiles)
                .environmentObject(system)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1120, height: 800)
        .windowResizability(.contentMinSize)

        MenuBarExtra(isInserted: menuBarIsShown) {
            MenuBarView()
                .environmentObject(settings)
                .environmentObject(cleaner)
                .environmentObject(system)
        } label: {
            // Template image, so macOS colours it to suit the menu bar.
            Image("MenuBarIcon")
                .accessibilityLabel("MacBoost")
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        AppSettings.shared.applyAppearance()
    }

    /// With the menu bar icon on, closing the window keeps MacBoost available there.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !AppSettings.shared.showMenuBar
    }
}
