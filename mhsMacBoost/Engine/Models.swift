//
//  Models.swift
//  MacBoost
//

import Foundation

/// How comfortable we are deleting something without the user looking at it first.
enum RiskLevel: Int, Sendable {
    /// Recreated automatically. Part of the recommended selection.
    case safe
    /// Fine to delete, but it costs time or bandwidth to rebuild. Never preselected.
    case review
}

enum CacheGroup: String, CaseIterable, Identifiable, Sendable {
    case apps
    case browsers
    case developer
    case sandboxed
    case logs
    case system
    case trash

    var id: String { rawValue }

    var title: String {
        switch self {
        case .apps: return t("Application caches", "کش برنامه‌ها")
        case .browsers: return t("Browsers", "مرورگرها")
        case .developer: return t("Developer tools", "ابزارهای توسعه")
        case .sandboxed: return t("App Store & sandboxed apps", "برنامه‌های App Store و سندباکس")
        case .logs: return t("Logs", "لاگ‌ها")
        case .system: return t("System-wide caches", "کش‌های سراسری سیستم")
        case .trash: return t("Trash", "سطل زباله")
        }
    }

    var subtitle: String {
        switch self {
        case .apps:
            return t("Temporary files apps rebuild when they need them",
                     "فایل‌های موقتی که برنامه‌ها در صورت نیاز دوباره می‌سازند")
        case .browsers:
            return t("Cached pages and images. Passwords, history and cookies stay",
                     "صفحه‌ها و تصویرهای کش‌شده؛ رمزها، تاریخچه و کوکی‌ها می‌مانند")
        case .developer:
            return t("Xcode, package managers, editors",
                     "Xcode، مدیر بسته‌ها و ویرایشگرها")
        case .sandboxed:
            return t("Caches inside each app's private container",
                     "کش‌های داخل محفظهٔ اختصاصی هر برنامه")
        case .logs:
            return t("Diagnostic text files written by apps",
                     "فایل‌های متنی عیب‌یابی که برنامه‌ها می‌نویسند")
        case .system:
            return t("Shared by all users. macOS will ask for your password",
                     "مشترک بین همهٔ کاربران؛ macOS رمز شما را می‌پرسد")
        case .trash:
            return t("Emptying the Trash cannot be undone",
                     "خالی‌کردن سطل زباله برگشت‌پذیر نیست")
        }
    }

    var symbol: String {
        switch self {
        case .apps: return "square.grid.2x2.fill"
        case .browsers: return "globe"
        case .developer: return "hammer.fill"
        case .sandboxed: return "shippingbox.fill"
        case .logs: return "doc.text.fill"
        case .system: return "gearshape.2.fill"
        case .trash: return "trash.fill"
        }
    }
}

/// One checkbox in the cleaner. It can cover several folders of the same app.
struct CacheItem: Identifiable, Hashable, Sendable {
    let id: String
    let group: CacheGroup
    var name: String
    let paths: [String]
    var bundleID: String? = nil
    var risk: RiskLevel = .safe
    var needsAdmin: Bool = false
    var note: LText? = nil

    /// `nil` until the folder has been measured.
    var bytes: Int64? = nil
    var fileCount: Int = 0

    var primaryPath: String { paths.first ?? "" }
}

struct SizeInfo: Hashable, Sendable {
    var bytes: Int64 = 0
    var files: Int = 0
}

struct ItemMeasurement: Sendable {
    let id: String
    let size: SizeInfo
}

struct CleanOutcome: Sendable {
    var freed: Int64 = 0
    var remaining: Int64 = 0
    var failures: [String] = []
    var cancelled = false
}

struct DiskInfo: Equatable, Sendable {
    var total: Int64 = 0
    var free: Int64 = 0

    var used: Int64 { max(0, total - free) }
    var usedFraction: Double { total > 0 ? Double(used) / Double(total) : 0 }

    static func current() -> DiskInfo {
        let url = URL(fileURLWithPath: NSHomeDirectory())
        let keys: Set<URLResourceKey> = [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey
        ]
        guard let values = try? url.resourceValues(forKeys: keys) else { return DiskInfo() }
        let total = Int64(values.volumeTotalCapacity ?? 0)
        let important = values.volumeAvailableCapacityForImportantUsage ?? 0
        let plain = Int64(values.volumeAvailableCapacity ?? 0)
        return DiskInfo(total: total, free: important > 0 ? important : plain)
    }
}

struct LargeFile: Identifiable, Hashable, Sendable {
    let path: String
    let bytes: Int64
    let modified: Date?

    var id: String { path }
    var name: String { (path as NSString).lastPathComponent }
}
