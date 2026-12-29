//
//  Localization.swift
//  MacBoost
//
//  Lightweight in-code localization. Every user-facing string lives next to the
//  code that uses it, in both English and Persian.
//

import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case persian = "fa"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .english: return "English"
        case .persian: return "فارسی"
        }
    }
}

enum L10n {
    /// Written only from the main thread (by `AppSettings`).
    static var current: AppLanguage = .english
    static var isPersian: Bool { current == .persian }
}

/// Returns the string for the current language.
func t(_ english: String, _ persian: String) -> String {
    L10n.isPersian ? persian : english
}

/// A bilingual string that can be stored in models.
struct LText: Hashable, Sendable {
    let en: String
    let fa: String

    init(_ en: String, _ fa: String) {
        self.en = en
        self.fa = fa
    }

    var text: String { t(en, fa) }
}
