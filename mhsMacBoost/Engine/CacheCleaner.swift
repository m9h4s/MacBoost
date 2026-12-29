//
//  CacheCleaner.swift
//  MacBoost
//
//  Deletes what the user ticked and reports what was really freed: every item is
//  measured before and after, so a file that could not be removed is never counted.
//

import Foundation

enum CacheCleaner {
    private static let maximumReportedFailures = 50

    /// Empties each folder of the item. The folder itself stays, because many
    /// apps expect it to exist.
    static func clean(_ item: CacheItem, safety: SafetyGuard = SafetyGuard()) -> CleanOutcome {
        var outcome = CleanOutcome()
        let before = DiskScanner.measure(item.paths).bytes

        for path in item.paths {
            guard safety.allowsUserDeletion(of: path) else {
                outcome.failures.append(path)
                continue
            }
            var isDirectory: ObjCBool = false
            guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else { continue }

            if isDirectory.boolValue {
                do {
                    for child in try FileManager.default.contentsOfDirectory(atPath: path) {
                        remove(path + "/" + child, failures: &outcome.failures)
                    }
                } catch {
                    report(path, in: &outcome.failures)
                }
            } else {
                remove(path, failures: &outcome.failures)
            }
        }

        outcome.remaining = DiskScanner.measure(item.paths).bytes
        outcome.freed = max(0, before - outcome.remaining)
        return outcome
    }

    /// Tries the fast way first. If something inside is locked, goes one level
    /// deeper so that one stubborn file does not save the whole folder.
    private static func remove(_ path: String, failures: inout [String]) {
        do {
            try FileManager.default.removeItem(atPath: path)
        } catch {
            if (error as NSError).code == NSFileNoSuchFileError { return }
            var isDirectory: ObjCBool = false
            let exists = FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory)
            guard exists, isDirectory.boolValue, !SafetyGuard.isSymlink(path),
                  let children = try? FileManager.default.contentsOfDirectory(atPath: path),
                  !children.isEmpty else {
                if exists { report(path, in: &failures) }
                return
            }
            for child in children {
                remove(path + "/" + child, failures: &failures)
            }
            try? FileManager.default.removeItem(atPath: path)
        }
    }

    private static func report(_ path: String, in failures: inout [String]) {
        if failures.count < maximumReportedFailures { failures.append(path) }
    }

    // MARK: - Administrator items

    /// Uses the standard macOS password prompt. MacBoost never sees the password.
    static func cleanAsAdministrator(_ items: [CacheItem], safety: SafetyGuard = SafetyGuard()) -> CleanOutcome {
        let paths = items.flatMap(\.paths).filter { safety.allowsAdminDeletion(of: $0) }
        guard !paths.isEmpty else { return CleanOutcome() }
        let before = DiskScanner.measure(paths).bytes

        // Paths travel as arguments and are quoted by AppleScript itself.
        let script = [
            "on run argv",
            "set shellCommand to \"/bin/rm -rf --\"",
            "repeat with onePath in argv",
            "set shellCommand to shellCommand & \" \" & quoted form of (onePath as text)",
            "end repeat",
            "do shell script shellCommand with administrator privileges",
            "end run"
        ]
        let arguments = script.flatMap { ["-e", $0] } + paths
        let result = ProcessRunner.run("/usr/bin/osascript", arguments)

        var outcome = CleanOutcome()
        outcome.remaining = DiskScanner.measure(paths).bytes
        outcome.freed = max(0, before - outcome.remaining)
        if result.status != 0 {
            if result.stderr.contains("-128") {
                outcome.cancelled = true
            } else {
                outcome.failures = paths.filter { FileManager.default.fileExists(atPath: $0) }
            }
        }
        return outcome
    }
}
