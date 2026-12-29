//
//  LargeFilesStore.swift
//  MacBoost
//
//  Finds big personal files. These are never deleted, only moved to the Trash.
//

import Foundation
import Combine

@MainActor
final class LargeFilesStore: ObservableObject {
    @Published private(set) var files: [LargeFile] = []
    @Published private(set) var selection: Set<String> = []
    @Published private(set) var isScanning = false
    @Published private(set) var hasScanned = false
    @Published private(set) var message: String?
    @Published var minimumMB = 100
    @Published var folders: [String] = LargeFilesStore.defaultFolders

    private var task: Task<Void, Never>?

    static var defaultFolders: [String] {
        ["Downloads", "Desktop", "Documents", "Movies"].map { NSHomeDirectory() + "/" + $0 }
    }

    var selectedBytes: Int64 {
        files.filter { selection.contains($0.id) }.reduce(0) { $0 + $1.bytes }
    }
    var foundBytes: Int64 { files.reduce(0) { $0 + $1.bytes } }

    func toggle(_ file: LargeFile) {
        if selection.contains(file.id) {
            selection.remove(file.id)
        } else {
            selection.insert(file.id)
        }
    }

    func clearSelection() { selection = [] }

    func scan() {
        task?.cancel()
        isScanning = true
        message = nil
        selection = []
        let roots = folders
        let minimum = Int64(minimumMB) * 1_000_000
        task = Task {
            let worker = Task.detached(priority: .userInitiated) {
                LargeFileFinder.find(in: roots, minimumBytes: minimum)
            }
            let result = await withTaskCancellationHandler {
                await worker.value
            } onCancel: {
                worker.cancel()
            }
            if Task.isCancelled { return }
            self.files = result
            self.isScanning = false
            self.hasScanned = true
        }
    }

    func moveSelectedToTrash() async {
        let paths = files.filter { selection.contains($0.id) }.map(\.path)
        guard !paths.isEmpty else { return }

        let moved = await Task.detached(priority: .userInitiated) { () -> Set<String> in
            var done = Set<String>()
            for path in paths {
                let url = URL(fileURLWithPath: path)
                if (try? FileManager.default.trashItem(at: url, resultingItemURL: nil)) != nil {
                    done.insert(path)
                }
            }
            return done
        }.value

        let bytes = files.filter { moved.contains($0.path) }.reduce(Int64(0)) { $0 + $1.bytes }
        files.removeAll { moved.contains($0.path) }
        selection.subtract(moved)

        let failed = paths.count - moved.count
        var text = t("\(Fmt.bytes(bytes)) moved to the Trash. Empty the Trash to get the space back.",
                     "\(Fmt.bytes(bytes)) به سطل زباله رفت. برای آزاد شدن فضا، سطل زباله را خالی کنید.")
        if failed > 0 {
            text += " " + t("\(failed) could not be moved.", "\(Fmt.count(failed)) مورد جابه‌جا نشد.")
        }
        message = text
    }
}
