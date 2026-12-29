//
//  CacheCatalog.swift
//  MacBoost
//
//  Knows where caches live and turns them into checkable items.
//  It only lists folders; measuring happens in DiskScanner.
//

import Foundation

enum CacheCatalog {

    private struct Known {
        let name: String
        let group: CacheGroup
        var bundleID: String? = nil
        var risk: RiskLevel = .safe
    }

    /// Friendly names for folders whose name is not a bundle identifier.
    private static let known: [String: Known] = [
        // Browsers
        "com.apple.Safari": Known(name: "Safari", group: .browsers, bundleID: "com.apple.Safari"),
        "Firefox": Known(name: "Firefox", group: .browsers, bundleID: "org.mozilla.firefox"),
        "Mozilla": Known(name: "Firefox updates", group: .browsers, bundleID: "org.mozilla.firefox"),
        "Microsoft Edge": Known(name: "Microsoft Edge", group: .browsers, bundleID: "com.microsoft.edgemac"),
        "Arc": Known(name: "Arc", group: .browsers, bundleID: "company.thebrowser.Browser"),
        "company.thebrowser.Browser": Known(name: "Arc", group: .browsers, bundleID: "company.thebrowser.Browser"),
        "com.operasoftware.Opera": Known(name: "Opera", group: .browsers, bundleID: "com.operasoftware.Opera"),
        "Vivaldi": Known(name: "Vivaldi", group: .browsers, bundleID: "com.vivaldi.Vivaldi"),
        "Chromium": Known(name: "Chromium", group: .browsers, bundleID: "org.chromium.Chromium"),
        "zen": Known(name: "Zen Browser", group: .browsers, bundleID: "app.zen-browser.zen"),
        // Developer tools
        "Homebrew": Known(name: "Homebrew downloads", group: .developer),
        "pip": Known(name: "pip", group: .developer),
        "uv": Known(name: "uv", group: .developer),
        "pypoetry": Known(name: "Poetry", group: .developer),
        "Yarn": Known(name: "Yarn", group: .developer),
        "pnpm": Known(name: "pnpm", group: .developer),
        "node-gyp": Known(name: "node-gyp", group: .developer),
        "typescript": Known(name: "TypeScript", group: .developer),
        "deno": Known(name: "Deno", group: .developer),
        "composer": Known(name: "Composer", group: .developer),
        "CocoaPods": Known(name: "CocoaPods", group: .developer),
        "org.carthage.CarthageKit": Known(name: "Carthage", group: .developer),
        "org.swift.swiftpm": Known(name: "Swift Package Manager", group: .developer),
        "com.apple.dt.Xcode": Known(name: "Xcode", group: .developer, bundleID: "com.apple.dt.Xcode"),
        "go-build": Known(name: "Go build cache", group: .developer),
        "golangci-lint": Known(name: "golangci-lint", group: .developer),
        "JetBrains": Known(name: "JetBrains IDEs", group: .developer, risk: .review),
        "ms-playwright": Known(name: "Playwright browsers", group: .developer, risk: .review),
        "Cypress": Known(name: "Cypress", group: .developer, risk: .review),
        "electron": Known(name: "Electron downloads", group: .developer),
        "electron-builder": Known(name: "electron-builder", group: .developer)
    ]

    /// Vendor folders that hold one cache folder per product.
    private static let vendorFolders: [String: [String: Known]] = [
        "Google": [
            "Chrome": Known(name: "Google Chrome", group: .browsers, bundleID: "com.google.Chrome"),
            "Chrome Beta": Known(name: "Chrome Beta", group: .browsers, bundleID: "com.google.Chrome.beta"),
            "Chrome Canary": Known(name: "Chrome Canary", group: .browsers, bundleID: "com.google.Chrome.canary")
        ],
        "BraveSoftware": [
            "Brave-Browser": Known(name: "Brave", group: .browsers, bundleID: "com.brave.Browser")
        ]
    ]

    /// Electron apps whose folder name differs from what running apps report.
    private static let electronApps: [String: Known] = [
        "Code": Known(name: "Visual Studio Code", group: .developer, bundleID: "com.microsoft.VSCode"),
        "Code - Insiders": Known(name: "VS Code Insiders", group: .developer, bundleID: "com.microsoft.VSCodeInsiders"),
        "Cursor": Known(name: "Cursor", group: .developer),
        "Windsurf": Known(name: "Windsurf", group: .developer),
        "Postman": Known(name: "Postman", group: .developer, bundleID: "com.postmanlabs.mac"),
        "GitHub Desktop": Known(name: "GitHub Desktop", group: .developer, bundleID: "com.github.GitHubClient"),
        "Slack": Known(name: "Slack", group: .apps, bundleID: "com.tinyspeck.slackmacgap"),
        "discord": Known(name: "Discord", group: .apps, bundleID: "com.hnc.Discord")
    ]

    // MARK: - Entry point

    static func discover(home: String = NSHomeDirectory(),
                         fullDiskAccess: Bool,
                         includeSystem: Bool = true,
                         ownBundleID: String? = Bundle.main.bundleIdentifier) -> [CacheItem] {
        var items: [CacheItem] = []
        items += libraryCaches(home: home, ownBundleID: ownBundleID)
        items += electronCaches(home: home)
        items += developerCaches(home: home)
        items += logs(home: home)
        if fullDiskAccess {
            items += sandboxedCaches(home: home, ownBundleID: ownBundleID)
            items += trash(home: home)
        }
        if includeSystem {
            items += systemWide()
        }

        // Nothing is offered that the cleaner would refuse to delete.
        let guardRail = SafetyGuard(home: home)
        var seen = Set<String>()
        return items.filter { item in
            guard !item.paths.isEmpty, seen.insert(item.id).inserted else { return false }
            return item.paths.allSatisfy { path in
                item.needsAdmin
                    ? guardRail.allowsAdminDeletion(of: path)
                    : guardRail.allowsUserDeletion(of: path)
            }
        }
    }

    // MARK: - Sources

    private static func libraryCaches(home: String, ownBundleID: String?) -> [CacheItem] {
        let root = home + "/Library/Caches"
        var items: [CacheItem] = []

        for name in children(of: root) {
            if name == ownBundleID || SafetyGuard.isProtectedCache(name) { continue }
            let path = root + "/" + name

            if let products = vendorFolders[name] {
                for product in children(of: path) {
                    let productPath = path + "/" + product
                    if let entry = products[product] {
                        items.append(item(entry, path: productPath))
                    } else {
                        items.append(CacheItem(id: productPath, group: .apps,
                                               name: name + " " + product, paths: [productPath]))
                    }
                }
                continue
            }

            if let entry = known[name] {
                items.append(item(entry, path: path))
                continue
            }

            let isApple = SafetyGuard.isAppleName(name)
            items.append(CacheItem(
                id: path,
                group: .apps,
                name: name,
                paths: [path],
                bundleID: bundleID(from: name),
                risk: isApple ? .review : .safe,
                note: isApple ? LText("Belongs to macOS. It is rebuilt, but the first launch may be slower",
                                      "متعلق به macOS است؛ دوباره ساخته می‌شود ولی اجرای اول شاید کندتر باشد") : nil
            ))
        }
        return items
    }

    private static func electronCaches(home: String) -> [CacheItem] {
        let root = home + "/Library/Application Support"
        var items: [CacheItem] = []

        for name in children(of: root) where !name.hasPrefix("com.apple.") {
            let folder = root + "/" + name
            // Only Chromium-based apps have these; a plain "Cache" folder proves nothing.
            guard isDirectory(folder + "/GPUCache") || isDirectory(folder + "/Code Cache") else { continue }

            let paths = SafetyGuard.electronCacheFolders.sorted()
                .map { folder + "/" + $0 }
                .filter { isDirectory($0) }
            let entry = electronApps[name]
            items.append(CacheItem(
                id: "electron:" + folder,
                group: entry?.group ?? .apps,
                name: entry?.name ?? name,
                paths: paths,
                bundleID: entry?.bundleID ?? bundleID(from: name)
            ))
        }
        return items
    }

    private static func developerCaches(home: String) -> [CacheItem] {
        func make(_ relative: String, _ name: String, risk: RiskLevel = .safe,
                  bundleID: String? = nil, note: LText? = nil) -> CacheItem? {
            let path = home + "/" + relative
            guard isDirectory(path) else { return nil }
            return CacheItem(id: path, group: .developer, name: name, paths: [path],
                             bundleID: bundleID, risk: risk, note: note)
        }

        let symbols = LText("Xcode copies these again the next time you connect that device",
                            "با اتصال دوبارهٔ همان دستگاه، Xcode این‌ها را از نو کپی می‌کند")
        let downloads = LText("Will be downloaded again on the next build",
                              "در build بعدی دوباره دانلود می‌شود")
        let xcode = "com.apple.dt.Xcode"

        let candidates: [CacheItem?] = [
            make("Library/Developer/Xcode/DerivedData", "Xcode DerivedData", bundleID: xcode,
                 note: LText("Build products and indexes. The next build will be a full one",
                             "خروجی build و ایندکس‌ها؛ build بعدی کامل انجام می‌شود")),
            make("Library/Developer/Xcode/iOS DeviceSupport", "iOS device symbols", risk: .review,
                 bundleID: xcode, note: symbols),
            make("Library/Developer/Xcode/watchOS DeviceSupport", "watchOS device symbols", risk: .review,
                 bundleID: xcode, note: symbols),
            make("Library/Developer/Xcode/tvOS DeviceSupport", "tvOS device symbols", risk: .review,
                 bundleID: xcode, note: symbols),
            make("Library/Developer/CoreSimulator/Caches", "Simulator caches"),
            make(".npm/_cacache", "npm"),
            make(".npm/_logs", "npm logs"),
            make(".yarn/berry/cache", "Yarn Berry"),
            make(".bun/install/cache", "Bun"),
            make(".composer/cache", "Composer"),
            make(".gradle/caches", "Gradle", risk: .review, note: downloads),
            make(".cargo/registry/cache", "Cargo", note: downloads)
        ]
        var items: [CacheItem] = candidates.compactMap { $0 }

        // ~/.cache can hold very large downloads (for example AI models), so it is never preselected.
        for name in children(of: home + "/.cache") {
            let path = home + "/.cache/" + name
            items.append(CacheItem(
                id: path, group: .developer, name: name, paths: [path], risk: .review,
                note: LText("Created by a command-line tool. May contain large downloads",
                            "ساختهٔ یک ابزار خط فرمان؛ شاید شامل دانلودهای حجیم باشد")
            ))
        }
        return items
    }

    private static func logs(home: String) -> [CacheItem] {
        let root = home + "/Library/Logs"
        return children(of: root).map { name in
            let path = root + "/" + name
            return CacheItem(id: path, group: .logs,
                             name: name == "DiagnosticReports" ? "Crash reports" : name,
                             paths: [path], bundleID: bundleID(from: name))
        }
    }

    private static func sandboxedCaches(home: String, ownBundleID: String?) -> [CacheItem] {
        let root = home + "/Library/Containers"
        var items: [CacheItem] = []
        for name in children(of: root) where name != ownBundleID {
            let path = root + "/" + name + "/Data/Library/Caches"
            guard isDirectory(path), !children(of: path).isEmpty else { continue }
            items.append(CacheItem(
                id: path, group: .sandboxed, name: name, paths: [path],
                bundleID: bundleID(from: name),
                risk: name.lowercased().hasPrefix("com.apple.") ? .review : .safe
            ))
        }
        return items
    }

    private static func trash(home: String) -> [CacheItem] {
        let path = home + "/.Trash"
        guard isDirectory(path) else { return [] }
        return [CacheItem(
            id: path, group: .trash, name: "Trash", paths: [path], risk: .review,
            note: LText("Files are removed permanently", "فایل‌ها برای همیشه حذف می‌شوند")
        )]
    }

    private static func systemWide() -> [CacheItem] {
        var items: [CacheItem] = []
        for root in ["/Library/Caches", "/Library/Logs"] {
            for name in children(of: root) where SafetyGuard.isAllowedSystemName(name) {
                let path = root + "/" + name
                items.append(CacheItem(id: path, group: .system, name: name, paths: [path],
                                       bundleID: bundleID(from: name), risk: .review, needsAdmin: true))
            }
        }
        return items
    }

    // MARK: - Helpers

    private static func item(_ entry: Known, path: String) -> CacheItem {
        CacheItem(id: path, group: entry.group, name: entry.name, paths: [path],
                  bundleID: entry.bundleID, risk: entry.risk)
    }

    /// Names of visible children. Symbolic links are left out on purpose.
    private static func children(of path: String) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []
        return names
            .filter { !$0.hasPrefix(".") && !SafetyGuard.isSymlink(path + "/" + $0) }
            .sorted()
    }

    private static func isDirectory(_ path: String) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &directory)
            && directory.boolValue
            && !SafetyGuard.isSymlink(path)
    }

    /// "com.vendor.App.ShipIt" -> "com.vendor.App"; `nil` for names that are not reverse-DNS.
    static func bundleID(from name: String) -> String? {
        var candidate = name
        for suffix in [".ShipIt", ".helper", ".log"] where candidate.hasSuffix(suffix) {
            candidate = String(candidate.dropLast(suffix.count))
        }
        let parts = candidate.split(separator: ".")
        guard parts.count >= 3, !candidate.contains(" ") else { return nil }
        return candidate
    }
}
