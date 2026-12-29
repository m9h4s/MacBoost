//
//  DiskScanner.swift
//  MacBoost
//

import Foundation

enum DiskScanner {
    private static let keys: Set<URLResourceKey> = [
        .isRegularFileKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey
    ]

    /// Space the paths really occupy on disk. Symbolic links are never followed.
    static func measure(_ paths: [String]) -> SizeInfo {
        var total = SizeInfo()
        for path in paths {
            let size = measure(path)
            total.bytes += size.bytes
            total.files += size.files
        }
        return total
    }

    static func measure(_ path: String) -> SizeInfo {
        var total = SizeInfo()
        guard !SafetyGuard.isSymlink(path) else { return total }

        let root = URL(fileURLWithPath: path)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
            return total
        }
        if !isDirectory.boolValue {
            add(root, to: &total)
            return total
        }

        let walker = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: { _, _ in true }   // skip unreadable folders, keep going
        )
        guard let enumerator = walker else { return total }

        var finished = false
        while !finished && !Task.isCancelled {
            // Drain temporary objects regularly; some caches hold 100k+ files.
            autoreleasepool {
                for _ in 0..<500 {
                    guard let url = enumerator.nextObject() as? URL else {
                        finished = true
                        return
                    }
                    add(url, to: &total)
                }
            }
        }
        return total
    }

    private static func add(_ url: URL, to total: inout SizeInfo) {
        guard let values = try? url.resourceValues(forKeys: keys),
              values.isRegularFile == true else { return }
        total.bytes += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
        total.files += 1
    }
}

enum PermissionProbe {
    /// macOS has no API for this. The TCC database is readable only with
    /// Full Disk Access, so opening it (without reading) answers the question.
    static func hasFullDiskAccess() -> Bool {
        let path = NSHomeDirectory() + "/Library/Application Support/com.apple.TCC/TCC.db"
        let descriptor = open(path, O_RDONLY)
        guard descriptor >= 0 else { return false }
        close(descriptor)
        return true
    }
}

enum LargeFileFinder {
    /// Finds big files, largest first. Bundles such as Photos libraries are skipped.
    static func find(in roots: [String], minimumBytes: Int64, limit: Int = 300) -> [LargeFile] {
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey, .totalFileAllocatedSizeKey, .contentModificationDateKey
        ]
        var found: [LargeFile] = []

        for root in roots {
            let walker = FileManager.default.enumerator(
                at: URL(fileURLWithPath: root),
                includingPropertiesForKeys: Array(keys),
                options: [.skipsHiddenFiles, .skipsPackageDescendants],
                errorHandler: { _, _ in true }
            )
            guard let enumerator = walker else { continue }

            var finished = false
            while !finished && !Task.isCancelled {
                autoreleasepool {
                    for _ in 0..<500 {
                        guard let url = enumerator.nextObject() as? URL else {
                            finished = true
                            return
                        }
                        guard let values = try? url.resourceValues(forKeys: keys),
                              values.isRegularFile == true else { continue }
                        let bytes = Int64(values.totalFileAllocatedSize ?? 0)
                        guard bytes >= minimumBytes else { continue }
                        found.append(LargeFile(
                            path: url.path,
                            bytes: bytes,
                            modified: values.contentModificationDate
                        ))
                    }
                }
            }
        }

        // The same file can appear twice when one chosen folder contains another.
        var seen = Set<String>()
        let unique = found.filter { seen.insert($0.path).inserted }
        return Array(unique.sorted { $0.bytes > $1.bytes }.prefix(limit))
    }
}
