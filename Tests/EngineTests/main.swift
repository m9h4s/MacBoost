//
//  EngineTests
//
//  Runs the real scan and clean code against a throw-away home folder.
//  No Xcode test target needed:  bash scripts/test.sh
//

import Foundation

let fm = FileManager.default
var failed = 0

func check(_ condition: Bool, _ message: String) {
    print((condition ? "  ok    " : "  FAIL  ") + message)
    if !condition { failed += 1 }
}

func write(_ path: String, kilobytes: Int = 64) {
    try! fm.createDirectory(atPath: (path as NSString).deletingLastPathComponent,
                            withIntermediateDirectories: true)
    try! Data(count: kilobytes * 1024).write(to: URL(fileURLWithPath: path))
}

let home = fm.temporaryDirectory.appendingPathComponent("macboost-tests-" + UUID().uuidString).path
try! fm.createDirectory(atPath: home, withIntermediateDirectories: true)
let support = home + "/Library/Application Support"

write(home + "/Library/Caches/com.example.editor/blob.bin", kilobytes: 512)
write(home + "/Library/Caches/com.example.editor/deep/er/blob.bin")
write(home + "/Library/Caches/Google/Chrome/Default/Cache/data_0")
write(home + "/Library/Caches/CloudKit/state.db")
write(home + "/Library/Caches/familycircled/x")
write(home + "/Library/Caches/com.apple.something/x")
write(home + "/Library/Caches/GeoServices/x")
write(home + "/Library/Logs/Example/today.log")
write(support + "/Slack/GPUCache/data")
write(support + "/Slack/Cache/data")
write(support + "/Slack/storage/important.json")
write(support + "/Plain App/Cache/data")
write(home + "/Library/Developer/Xcode/DerivedData/App/x.o")
write(home + "/Library/Developer/Xcode/Archives/App.xcarchive/binary")
write(home + "/.Trash/old.zip")
write(home + "/Documents/thesis.txt")
write(home + "/Documents/movie.mov", kilobytes: 4096)
write(home + "/Library/Containers/com.example.box/Data/Library/Caches/c")
write(home + "/Library/Containers/com.example.box/Data/Documents/d")
try! fm.createSymbolicLink(atPath: home + "/Library/Caches/link-to-documents",
                           withDestinationPath: home + "/Documents")
try! fm.createSymbolicLink(atPath: home + "/Library/Caches/com.example.editor/inner-link",
                           withDestinationPath: home + "/Documents")

print("Safety guard")
let safety = SafetyGuard(home: home)
for path in ["/", "/Library", "/System/Library/Caches/x", "/etc/hosts",
             home, home + "/Library", home + "/Library/Caches", home + "/Library/Logs",
             home + "/Documents", home + "/Documents/thesis.txt",
             home + "/Library/Caches/CloudKit",
             home + "/Library/Caches/../../Documents/thesis.txt",
             home + "/Library/Caches/link-to-documents",
             home + "/Library/Caches/link-to-documents/thesis.txt",
             support + "/Slack", support + "/Slack/storage",
             home + "/Library/Containers/com.example.box/Data/Documents",
             home + "/Library/Developer/Xcode/Archives",
             home + "/.cache", home + "/.ssh/id_ed25519", "relative/path", ""] {
    check(!safety.allowsUserDeletion(of: path), "refuses " + (path.isEmpty ? "(empty)" : path))
}
for path in [home + "/Library/Caches/com.example.editor", support + "/Slack/Cache",
             home + "/.Trash", home + "/Library/Developer/Xcode/DerivedData"] {
    check(safety.allowsUserDeletion(of: path), "allows " + path)
}
for path in ["/Library/Caches", "/Library/Caches/com.apple.x", "/Library/Caches/a/b",
             "/Library/Caches/../../etc", "/Library/Caches/ColorSync", "/Library/Caches/Desktop Pictures", "/Library/Fonts/a", "/System/Library/Caches/x"] {
    check(!safety.allowsAdminDeletion(of: path), "refuses as administrator " + path)
}

print("Catalog")
let items = CacheCatalog.discover(home: home, fullDiskAccess: true, includeSystem: false, ownBundleID: nil)
func item(_ suffix: String) -> CacheItem? { items.first { $0.id.hasSuffix(suffix) } }
check(item("/com.example.editor")?.risk == .safe, "third-party cache is recommended")
check(item("/com.apple.something")?.risk == .review, "Apple cache needs a look first")
check(item("/GeoServices")?.risk == .review, "Apple cache without a com.apple name too")
check(item("/Google/Chrome")?.group == .browsers, "Chrome is listed under browsers")
check(item("/Slack")?.paths.count == 2, "Slack has exactly its two cache folders")
check(item("/Plain App") == nil, "a non-Electron app folder is left out")
check(item("/CloudKit") == nil, "protected cache is left out")
check(item("/familycircled") == nil, "Family Sharing service cache is left out")
check(item("/link-to-documents") == nil, "symbolic link is left out")
check(item("/Archives") == nil, "Xcode archives are never offered")
check(item("/.Trash")?.risk == .review, "Trash is never preselected")
let limited = CacheCatalog.discover(home: home, fullDiskAccess: false, includeSystem: false, ownBundleID: nil)
check(!limited.contains { $0.group == .trash || $0.group == .sandboxed }, "private areas need Full Disk Access")

print("Measuring")
if let editor = item("/com.example.editor") {
    let size = DiskScanner.measure(editor.paths)
    check(size.files == 2, "counts two files and ignores the link")
    check(size.bytes >= 576 * 1024 && size.bytes < 2_000_000, "size matches the disk (\(size.bytes))")
} else {
    check(false, "editor cache found")
}
let large = LargeFileFinder.find(in: [home + "/Documents", home], minimumBytes: 2_000_000)
check(large.count == 1 && large.first?.name == "movie.mov", "finds the large file once")

print("Cleaning")
for target in items {
    let before = DiskScanner.measure(target.paths).bytes
    let outcome = CacheCleaner.clean(target, safety: safety)
    check(outcome.failures.isEmpty && outcome.remaining == 0 && outcome.freed == before,
          "cleaned " + target.name)
}
check(fm.fileExists(atPath: home + "/Library/Caches/com.example.editor"), "cache folder itself stays")
for path in [home + "/Documents/thesis.txt", home + "/Documents/movie.mov",
             support + "/Slack/storage/important.json", support + "/Plain App/Cache/data",
             home + "/Library/Caches/CloudKit/state.db",
             home + "/Library/Developer/Xcode/Archives/App.xcarchive/binary",
             home + "/Library/Containers/com.example.box/Data/Documents/d"] {
    check(fm.fileExists(atPath: path), "kept " + (path as NSString).lastPathComponent)
}

let forged = CacheItem(id: "x", group: .apps, name: "forged", paths: [home + "/Documents"])
let refusal = CacheCleaner.clean(forged, safety: safety)
check(refusal.freed == 0 && refusal.failures.count == 1, "cleaner refuses a forged item")
check(fm.fileExists(atPath: home + "/Documents/thesis.txt"), "documents still there")

print("Formatting")
L10n.current = .english
check(Fmt.bytes(12_340_000_000) == "12.34 GB", "English size")
check(Fmt.bytes(999) == "999 bytes", "small size")
L10n.current = .persian
check(Fmt.bytes(12_340_000_000) == "۱۲٫۳۴ گیگابایت", "Persian size")

try? fm.removeItem(atPath: home)
print(failed == 0 ? "\nAll checks passed." : "\n\(failed) check(s) failed.")
exit(failed == 0 ? 0 : 1)
