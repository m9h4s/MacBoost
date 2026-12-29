//
//  RootView.swift
//  MacBoost
//

import SwiftUI
import AppKit

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var cleaner: CleanerStore

    var body: some View {
        VStack(spacing: 20) {
            header
            page
        }
        .frame(maxWidth: 1120)
        .padding(.horizontal, 32)
        .padding(.top, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(GlassBackground())
        .glassEnvironment()
        .id(settings.language)          // rebuild every label after a language change
        .frame(minWidth: 940, minHeight: 640)
        .task {
            if settings.scanOnLaunch && cleaner.phase == .idle { cleaner.scan() }
        }
        .task(id: settings.autoRefreshMinutes) {
            await keepSizesLive()
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 44, height: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text("MacBoost").font(.glass(20, bold: true))
                    Text(t("Free cache cleaner for macOS", "پاک‌کنندهٔ رایگان کش برای macOS"))
                        .font(.glass(11))
                        .foregroundStyle(Theme.secondary)
                }
                .fixedSize()
            }
            Spacer(minLength: 12)
            PillTabs(selection: $settings.tab)
        }
    }

    @ViewBuilder
    private var page: some View {
        switch settings.tab {
        case .cleaner: CleanerView()
        case .largeFiles: LargeFilesView()
        case .system: SystemView()
        case .history: HistoryView()
        case .settings: SettingsView()
        }
    }

    /// Measures again every few minutes while the cleaner is in front of the user.
    private func keepSizesLive() async {
        let minutes = settings.autoRefreshMinutes
        guard minutes > 0 else { return }
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(minutes) * 60_000_000_000)
            if Task.isCancelled { return }
            if NSApp.isActive && settings.tab == .cleaner { cleaner.refresh() }
        }
    }
}

struct PillTabs: View {
    @Binding var selection: MainTab

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(MainTab.allCases.enumerated()), id: \.element) { index, tab in
                button(tab, shortcut: index + 1)
            }
        }
        .padding(6)
        .background(Theme.card,
                    in: RoundedRectangle(cornerRadius: Theme.tabRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.tabRadius, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        }
    }

    private func button(_ tab: MainTab, shortcut: Int) -> some View {
        let isSelected = tab == selection
        return Button {
            selection = tab
        } label: {
            HStack(spacing: 7) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(isSelected ? Theme.accent : Theme.secondary)
                Text(tab.title)
                    .font(.glass(13, bold: isSelected))
                    .foregroundStyle(isSelected ? Theme.text : Theme.secondary)
            }
            .fixedSize()
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(isSelected ? Theme.muted : Color.clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(KeyEquivalent(Character(String(shortcut))), modifiers: .command)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
