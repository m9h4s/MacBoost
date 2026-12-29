//
//  SafetyGuard.swift
//  MacBoost
//
//  The last line of defence. Every path is checked here right before deletion,
//  no matter where it came from. It is an allow-list: anything not described
//  below is refused.
//

import Foundation

struct SafetyGuard: Sendable {
    /// Cache folders Chromium/Electron apps keep inside Application Support.
    static let electronCacheFolders: Set<String> = [
        "Cache", "Code Cache", "GPUCache", "CachedData", "CachedExtensionVSIXs",
        "DawnCache", "DawnGraphiteCache", "DawnWebGPUCache", "ShaderCache", "GrShaderCache"
    ]

    /// Folders in ~/Library/Caches that hold state macOS does not like to lose.
    static let protectedCacheNames: Set<String> = [
        "com.apple.homekit", "com.apple.homed", "cloudkit", "com.apple.cloudkit",
        "com.apple.cloudd", "com.apple.bird", "familycircle", "com.apple.familycircle", "familycircled",
        "com.apple.containermanagerd", "com.apple.tcc", "com.apple.findmy.fmipcore",
        "com.apple.findmy.fmfcore", "com.apple.ap.adprivacyd", "com.apple.passkit",
        "com.apple.keyboardservices", "passkit"
    ]

    /// Apple's folders whose names do not start with "com.apple.".
    static let appleNames: Set<String> = [
        "apple", "animoji", "askpermissiond", "colorsync", "coreduet", "crashreporter",
        "desktop pictures", "diagnosticreports", "familycircle", "gamekit", "geoservices", "familycircled",
        "storekitagent"
    ]

    static func isAppleName(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.hasPrefix("com.apple.") || appleNames.contains(lower)
    }

    /// Developer caches in fixed locations, relative to the home folder.
    static let fixedLocations: [String] = [
        "Library/Developer/Xcode/DerivedData",
        "Library/Developer/Xcode/iOS DeviceSupport",
        "Library/Developer/Xcode/watchOS DeviceSupport",
        "Library/Developer/Xcode/tvOS DeviceSupport",
        "Library/Developer/CoreSimulator/Caches",
        ".npm/_cacache",
        ".npm/_logs",
        ".yarn/berry/cache",
        ".bun/install/cache",
        ".composer/cache",
        ".gradle/caches",
        ".cargo/registry/cache"
    ]

    let home: String

    init(home: String = NSHomeDirectory()) {
        self.home = SafetyGuard.canonical(home)
    }

    static func canonical(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
    }

    static func isSymlink(_ path: String) -> Bool {
        let attributes = try? FileManager.default.attributesOfItem(atPath: path)
        return (attributes?[.type] as? FileAttributeType) == .typeSymbolicLink
    }

    static func isProtectedCache(_ name: String) -> Bool {
        protectedCacheNames.contains(name.lowercased())
    }

    /// True when the current user may delete this path (or its contents).
    func allowsUserDeletion(of path: String) -> Bool {
        guard path.hasPrefix("/"), !SafetyGuard.isSymlink(path) else { return false }

        // Resolving links first means a linked parent folder cannot lead us elsewhere.
        let real = SafetyGuard.canonical(path)
        guard home.count > 1, real.hasPrefix(home + "/") else { return false }

        let relative = String(real.dropFirst(home.count + 1))
        let parts = relative.split(separator: "/").map(String.init)
        guard let first = parts.first else { return false }

        if first == ".Trash" { return true }
        if first == ".cache" { return parts.count >= 2 }

        if first == "Library", parts.count >= 3 {
            switch parts[1] {
            case "Caches":
                return !SafetyGuard.isProtectedCache(parts[2])
            case "Logs":
                return true
            case "Application Support":
                return parts.count >= 4 && SafetyGuard.electronCacheFolders.contains(parts[3])
            case "Containers":
                return parts.count >= 6
                    && parts[3] == "Data" && parts[4] == "Library" && parts[5] == "Caches"
            default:
                break
            }
        }

        return SafetyGuard.fixedLocations.contains { location in
            relative == location || relative.hasPrefix(location + "/")
        }
    }

    /// True for direct, non-Apple children of /Library/Caches and /Library/Logs.
    func allowsAdminDeletion(of path: String) -> Bool {
        guard path.hasPrefix("/"), !SafetyGuard.isSymlink(path) else { return false }
        let real = SafetyGuard.canonical(path)
        guard real == path else { return false }
        let parts = real.split(separator: "/").map(String.init)
        guard parts.count == 3, parts[0] == "Library" else { return false }
        guard parts[1] == "Caches" || parts[1] == "Logs" else { return false }
        return SafetyGuard.isAllowedSystemName(parts[2])
    }

    static func isAllowedSystemName(_ name: String) -> Bool {
        !name.hasPrefix(".") && !isAppleName(name)
    }
}
