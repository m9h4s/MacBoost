//
//  AppResolver.swift
//  MacBoost
//
//  Turns bundle identifiers into real app names and icons.
//

import AppKit

@MainActor
final class AppResolver {
    static let shared = AppResolver()

    private var urls: [String: URL?] = [:]
    private var icons: [String: NSImage] = [:]

    private init() {}

    private func location(of bundleID: String) -> URL? {
        if let cached = urls[bundleID] { return cached }
        let found = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
        urls.updateValue(found, forKey: bundleID)
        return found
    }

    func name(for bundleID: String?) -> String? {
        guard let bundleID, let url = location(of: bundleID) else { return nil }
        return url.deletingPathExtension().lastPathComponent
    }

    func icon(for bundleID: String?) -> NSImage? {
        guard let bundleID, let url = location(of: bundleID) else { return nil }
        return icon(atPath: url.path)
    }

    func icon(atPath path: String) -> NSImage {
        if let cached = icons[path] { return cached }
        let image = NSWorkspace.shared.icon(forFile: path)
        icons[path] = image
        return image
    }

    /// Bundle identifiers and lowercase names of everything running now.
    func runningKeys() -> Set<String> {
        var keys = Set<String>()
        for app in NSWorkspace.shared.runningApplications {
            if let bundleID = app.bundleIdentifier { keys.insert(bundleID.lowercased()) }
            if app.activationPolicy == .regular, let name = app.localizedName {
                keys.insert(name.lowercased())
            }
        }
        return keys
    }
}
