//
//  Sheets.swift
//  MacBoost
//
//  The last look before cleaning, and the honest result after it.
//

import SwiftUI

struct ConfirmSheet: View {
    @EnvironmentObject private var cleaner: CleanerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let items = cleaner.selectedItems
        let running = items.filter { cleaner.isRunning($0) }.map(\.name)
        let review = items.filter { $0.risk == .review && !$0.needsAdmin && $0.group != .trash }

        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text(t("Clean these caches?", "این کش‌ها پاک شوند؟")).font(.glass(20, bold: true))
                Text(t("They are deleted permanently. Apps build new ones when needed.",
                       "برای همیشه حذف می‌شوند و برنامه‌ها در صورت نیاز دوباره آن‌ها را می‌سازند."))
                    .foregroundStyle(Theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            breakdown(items)

            VStack(alignment: .leading, spacing: 10) {
                if items.contains(where: { $0.group == .trash }) {
                    warning("trash.fill", t("Files in the Trash will be gone for good.",
                                            "فایل‌های سطل زباله دیگر قابل بازگشت نیستند."))
                }
                if !running.isEmpty {
                    warning("app.badge", t("Quit these first for the best result: ",
                                           "برای نتیجهٔ بهتر اول این‌ها را ببندید: ") + names(running))
                }
                if !review.isEmpty {
                    warning("eye.fill", t("Slower to rebuild: ", "بازسازی این‌ها زمان‌برتر است: ")
                            + names(review.map(\.name)))
                }
                if items.contains(where: { $0.needsAdmin }) {
                    warning("key.fill", t("macOS will ask for an administrator password.",
                                          "macOS رمز مدیر سیستم را می‌پرسد."))
                }
            }

            HStack(spacing: 10) {
                Spacer()
                Button(t("Cancel", "انصراف")) { dismiss() }
                    .buttonStyle(SecondaryButtonStyle())
                    .keyboardShortcut(.cancelAction)
                Button(t("Clean \(Fmt.bytes(cleaner.selectedBytes))",
                         "پاک‌سازی \(Fmt.bytes(cleaner.selectedBytes))")) {
                    dismiss()
                    Task {
                        // Let this sheet close first; the result opens in another one.
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        await cleaner.cleanSelected()
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 500)
        .background(Theme.background)
        .glassEnvironment()
    }

    private func breakdown(_ items: [CacheItem]) -> some View {
        let groups = CacheGroup.allCases.filter { group in items.contains { $0.group == group } }
        return VStack(spacing: 0) {
            ForEach(groups) { group in
                let members = items.filter { $0.group == group }
                HStack(spacing: 10) {
                    Image(systemName: group.symbol)
                        .foregroundStyle(Theme.color(for: group))
                        .frame(width: 20)
                    Text(group.title)
                    Text(Fmt.count(members.count)).foregroundStyle(Theme.secondary)
                    Spacer()
                    Text(Fmt.bytes(CleanerStore.total(members))).font(.glass(13, bold: true))
                }
                .padding(.vertical, 9)
                if group != groups.last { Divider().overlay(Theme.border) }
            }
        }
        .glassCard(padding: 14, radius: 18)
    }

    private func names(_ list: [String]) -> String {
        let shown = list.prefix(4).joined(separator: t(", ", "، "))
        guard list.count > 4 else { return shown }
        let rest = list.count - 4
        return shown + t(" and \(rest) more", " و \(Fmt.count(rest)) مورد دیگر")
    }

    private func warning(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 12))
                .foregroundStyle(Theme.goldText)
                .frame(width: 18)
            Text(text)
                .font(.glass(12))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct ReportSheet: View {
    let report: CleanReport
    @Environment(\.dismiss) private var dismiss
    @State private var showsFailures = false

    init(report: CleanReport) {
        self.report = report
    }

    private var title: String {
        if report.freed > 0 { return t("Space freed", "فضای آزادشده") }
        return t("Nothing was removed", "چیزی حذف نشد")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: report.freed > 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(report.freed > 0 ? Theme.positive : Theme.amber)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).foregroundStyle(Theme.secondary)
                    BigSize(bytes: report.freed, size: 34)
                }
            }

            VStack(spacing: 10) {
                line(t("Items cleaned", "موارد پاک‌شده"), Fmt.count(report.cleanedItems))
                line(t("Free before", "فضای آزاد قبل"), Fmt.bytes(report.freeBefore))
                line(t("Free now", "فضای آزاد فعلی"), Fmt.bytes(report.freeAfter))
            }
            .glassCard(padding: 16, radius: 18)

            if report.stopped {
                Text(t("You stopped before everything was cleaned.",
                       "پیش از تمام شدن، پاک‌سازی را متوقف کردید."))
                    .font(.glass(12)).foregroundStyle(Theme.secondary)
            }
            if report.adminCancelled {
                Text(t("System-wide caches were skipped because the password was not entered.",
                       "چون رمز وارد نشد، کش‌های سراسری سیستم رد شدند."))
                    .font(.glass(12)).foregroundStyle(Theme.secondary)
            }
            if !report.failures.isEmpty { failures }

            HStack {
                Spacer()
                Button(t("Done", "تمام")) { dismiss() }
                    .buttonStyle(PrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 460)
        .background(Theme.background)
        .glassEnvironment()
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Theme.secondary)
            Spacer()
            Text(value).font(.glass(13, bold: true))
        }
    }

    private var failures: some View {
        DisclosureGroup(isExpanded: $showsFailures) {
            ScrollView {
                Text(report.failures.joined(separator: "\n"))
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 130)
            .alwaysLeftToRight()
        } label: {
            Text(t("\(report.failures.count) files are in use or protected and were left alone",
                   "\(Fmt.count(report.failures.count)) فایل در حال استفاده یا محافظت‌شده بود و دست نخورد"))
                .font(.glass(12))
        }
    }
}
