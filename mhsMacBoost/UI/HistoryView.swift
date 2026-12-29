//
//  HistoryView.swift
//  MacBoost
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Freed so far", "مجموع فضای آزادشده"))
                            .font(.glass(12))
                            .foregroundStyle(Theme.secondary)
                        BigSize(bytes: history.totalFreed, size: 36, color: Theme.positive)
                    }
                    Spacer()
                    if !history.records.isEmpty {
                        Button(t("Clear history", "پاک‌کردن تاریخچه")) { history.clear() }
                            .buttonStyle(SecondaryButtonStyle(compact: true))
                    }
                }

                if history.records.isEmpty {
                    EmptyState(symbol: "clock",
                               title: t("No cleanings yet", "هنوز پاک‌سازی انجام نشده"),
                               message: t("Each cleaning is listed here with the space it freed. The list stays on this Mac.",
                                          "هر پاک‌سازی با میزان فضای آزادشده اینجا ثبت می‌شود و فقط روی همین مک می‌ماند."))
                } else {
                    VStack(spacing: 0) {
                        ForEach(history.records) { record in
                            row(record)
                            if record.id != history.records.last?.id {
                                Divider().overlay(Theme.border.opacity(0.6))
                            }
                        }
                    }
                    .glassCard(padding: 0)
                }
            }
            .padding(.bottom, 28)
        }
    }

    private func row(_ record: CleanRecord) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.date(record.date)).font(.glass(13, bold: true))
                Text(record.items.joined(separator: t(", ", "، ")))
                    .font(.glass(11))
                    .foregroundStyle(Theme.secondary)
                    .lineLimit(2)
            }
            Spacer(minLength: 16)
            Text(Fmt.bytes(record.freed))
                .font(.glass(15, bold: true))
                .foregroundStyle(Theme.positive)
                .fixedSize()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}
