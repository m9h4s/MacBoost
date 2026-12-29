//
//  LargeFilesView.swift
//  MacBoost
//

import SwiftUI
import AppKit

struct LargeFilesView: View {
    @EnvironmentObject private var store: LargeFilesStore
    @State private var isConfirming = false

    private let sizes = [50, 100, 500, 1000]

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 20) {
                SectionTitle(
                    title: t("Large files", "فایل‌های حجیم"),
                    subtitle: t("Your own files, largest first. Ticked files go to the Trash, so you can still put them back.",
                                "فایل‌های خودتان، از بزرگ به کوچک. موارد تیک‌خورده به سطل زباله می‌روند و قابل برگشت‌اند.")
                )
                if store.isScanning {
                    ProgressView().controlSize(.small)
                }
                Button(store.hasScanned ? t("Search again", "جست‌وجوی دوباره") : t("Find large files", "پیدا کردن فایل‌ها")) {
                    store.scan()
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(store.isScanning || store.folders.isEmpty)
                .fixedSize()

                Button(t("Move \(Fmt.bytes(store.selectedBytes)) to Trash",
                         "انتقال \(Fmt.bytes(store.selectedBytes)) به سطل زباله")) {
                    isConfirming = true
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.selection.isEmpty)
                .fixedSize()
            }

            filters
            if let message = store.message {
                Text(message)
                    .font(.glass(12))
                    .foregroundStyle(Theme.positive)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            results
        }
        .confirmationDialog(
            t("Move \(store.selection.count) files to the Trash?",
              "\(Fmt.count(store.selection.count)) فایل به سطل زباله منتقل شود؟"),
            isPresented: $isConfirming
        ) {
            Button(t("Move to Trash", "انتقال به سطل زباله"), role: .destructive) {
                Task { await store.moveSelectedToTrash() }
            }
            Button(t("Cancel", "انصراف"), role: .cancel) {}
        }
    }

    private var filters: some View {
        HStack(spacing: 10) {
            Picker(t("Larger than", "بزرگ‌تر از"), selection: $store.minimumMB.deferred()) {
                ForEach(sizes, id: \.self) { size in
                    Text(Fmt.bytes(Int64(size) * 1_000_000)).tag(size)
                }
            }
            .fixedSize()

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(store.folders, id: \.self) { folder in
                        folderChip(folder)
                    }
                }
            }

            Button(t("Add folder", "افزودن پوشه")) { addFolder() }
                .buttonStyle(SecondaryButtonStyle(compact: true))
                .fixedSize()
        }
    }

    private func folderChip(_ folder: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "folder.fill").foregroundStyle(Theme.accent)
            Text((folder as NSString).lastPathComponent)
            Button {
                store.folders.removeAll { $0 == folder }
            } label: {
                Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.secondary)
            .accessibilityLabel(t("Remove folder", "حذف پوشه از فهرست"))
        }
        .font(.glass(12))
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(Theme.muted, in: Capsule())
        .help(folder)
    }

    private func addFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls where !store.folders.contains(url.path) {
            store.folders.append(url.path)
        }
    }

    @ViewBuilder
    private var results: some View {
        if store.files.isEmpty {
            EmptyState(
                symbol: store.hasScanned ? "checkmark.circle" : "doc.badge.ellipsis",
                title: store.hasScanned ? t("No files this large", "فایلی با این حجم نیست")
                                        : t("Choose folders and search", "پوشه‌ها را انتخاب و جست‌وجو کنید"),
                message: store.hasScanned ? t("Lower the size or add another folder.", "حجم را کمتر کنید یا پوشهٔ دیگری اضافه کنید.")
                                          : t("macOS may ask for permission the first time.", "بار اول شاید macOS اجازه بگیرد.")
            )
            Spacer(minLength: 0)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(store.files) { file in
                        row(file)
                        if file.id != store.files.last?.id {
                            Divider().overlay(Theme.border.opacity(0.6))
                        }
                    }
                }
                .glassCard(padding: 0)
                .padding(.bottom, 28)
            }
        }
    }

    private func row(_ file: LargeFile) -> some View {
        let isTicked = store.selection.contains(file.id)
        return Button {
            store.toggle(file)
        } label: {
            HStack(spacing: 14) {
                CheckMark(state: isTicked ? .on : .off).padding(4)
                Image(nsImage: AppResolver.shared.icon(atPath: file.path))
                    .resizable()
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(file.name).font(.glass(13, bold: true)).lineLimit(1).truncationMode(.middle)
                    Text(((file.path as NSString).deletingLastPathComponent as NSString).abbreviatingWithTildeInPath)
                        .font(.glass(11))
                        .foregroundStyle(Theme.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .alwaysLeftToRight()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let modified = file.modified {
                    Text(Fmt.date(modified, time: false))
                        .font(.glass(11))
                        .foregroundStyle(Theme.secondary)
                }
                Text(Fmt.bytes(file.bytes))
                    .font(.glass(13, bold: true))
                    .frame(width: 110, alignment: .trailing)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 9)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isTicked ? .isSelected : [])
        .contextMenu {
            Button(t("Show in Finder", "نمایش در Finder")) {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: file.path)])
            }
            Button(t("Open", "باز کردن")) {
                NSWorkspace.shared.open(URL(fileURLWithPath: file.path))
            }
        }
    }
}
