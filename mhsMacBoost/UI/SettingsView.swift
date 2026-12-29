//
//  SettingsView.swift
//  MacBoost
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var cleaner: CleanerStore

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                general
                scanning
                if !cleaner.hasFullDiskAccess { FullDiskAccessCard() }
                ignored
                about
            }
            .padding(.bottom, 28)
        }
    }

    private var general: some View {
        SettingsCard(title: t("General", "عمومی")) {
            SettingRow(title: t("Language", "زبان")) {
                Picker("", selection: $settings.language.deferred()) {
                    ForEach(AppLanguage.allCases) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }
            Divider().overlay(Theme.border)
            SettingRow(title: t("Appearance", "ظاهر"),
                       detail: t("System follows the light or dark mode of your Mac",
                                 "گزینهٔ سیستم از حالت روشن یا تیرهٔ مک پیروی می‌کند")) {
                Picker("", selection: $settings.appearance.deferred()) {
                    ForEach(AppearanceMode.allCases) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }
            Divider().overlay(Theme.border)
            SettingRow(title: t("Show in the menu bar", "نمایش در نوار منو"),
                       detail: t("Closing the window keeps MacBoost running there",
                                 "با بستن پنجره، MacBoost همان‌جا فعال می‌ماند")) {
                toggle($settings.showMenuBar.deferred())
            }
            Divider().overlay(Theme.border)
            SettingRow(title: t("Open at login", "اجرا هنگام ورود"), detail: settings.loginItemError) {
                toggle(Binding(
                    get: { settings.launchAtLogin },
                    set: { settings.setLaunchAtLogin($0) }
                ))
            }
        }
    }

    private var scanning: some View {
        SettingsCard(title: t("Scanning", "اسکن")) {
            SettingRow(title: t("Scan when MacBoost opens", "اسکن هنگام باز شدن برنامه")) {
                toggle($settings.scanOnLaunch.deferred())
            }
            Divider().overlay(Theme.border)
            SettingRow(title: t("Refresh sizes", "به‌روزرسانی حجم‌ها"),
                       detail: t("While the Cleaner is open. Your ticks are kept",
                                 "وقتی صفحهٔ پاک‌سازی باز است؛ تیک‌ها حفظ می‌شوند")) {
                Picker("", selection: $settings.autoRefreshMinutes.deferred()) {
                    Text(t("Off", "خاموش")).tag(0)
                    Text(t("Every minute", "هر دقیقه")).tag(1)
                    Text(t("Every 5 minutes", "هر ۵ دقیقه")).tag(5)
                }
                .labelsHidden()
                .fixedSize()
            }
            Divider().overlay(Theme.border)
            SettingRow(title: t("Hide items smaller than", "پنهان‌کردن موارد کوچک‌تر از")) {
                Picker("", selection: $settings.minimumItemMB.deferred()) {
                    Text(t("Show all", "نمایش همه")).tag(0)
                    Text(Fmt.bytes(1_000_000)).tag(1)
                    Text(Fmt.bytes(10_000_000)).tag(10)
                    Text(Fmt.bytes(50_000_000)).tag(50)
                }
                .labelsHidden()
                .fixedSize()
            }
        }
    }

    @ViewBuilder
    private var ignored: some View {
        if !settings.ignored.isEmpty {
            SettingsCard(title: t("Never shown", "پنهان‌شده‌ها")) {
                ForEach(settings.ignored, id: \.self) { path in
                    HStack {
                        Text(display(path))
                            .font(.glass(12))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .alwaysLeftToRight()
                        Spacer()
                        Button(t("Show again", "نمایش دوباره")) { settings.stopIgnoring(path) }
                            .buttonStyle(SecondaryButtonStyle(compact: true))
                    }
                }
                Text(t("Takes effect at the next scan.", "از اسکن بعدی اعمال می‌شود."))
                    .font(.glass(11))
                    .foregroundStyle(Theme.secondary)
            }
        }
    }

    private func display(_ id: String) -> String {
        let path = id.replacingOccurrences(of: "electron:", with: "")
        return (path as NSString).abbreviatingWithTildeInPath
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    }

    private var about: some View {
        SettingsCard(title: t("About", "درباره")) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("MacBoost " + version)
                    Text(t("Free and open source. Nothing leaves your Mac.",
                           "رایگان و متن‌باز؛ هیچ داده‌ای از مک شما خارج نمی‌شود."))
                        .font(.glass(12))
                        .foregroundStyle(Theme.secondary)
                }
                Spacer()
                if let site = URL(string: "https://mhsoleymani.ir") {
                    Link(t("Mohammad Hossein Soleymani", "محمد حسین سلیمانی"), destination: site)
                        .font(.glass(13, bold: true))
                }
            }
        }
    }

    private func toggle(_ binding: Binding<Bool>) -> some View {
        Toggle("", isOn: binding).labelsHidden().toggleStyle(.switch)
    }
}

private struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.glass(16, bold: true))
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(padding: 22)
    }
}

private struct SettingRow<Control: View>: View {
    let title: String
    var detail: String? = nil
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let detail {
                    Text(detail).font(.glass(11)).foregroundStyle(Theme.secondary)
                }
            }
            Spacer(minLength: 12)
            control
        }
    }
}
