//
//  Fmt.swift
//  MacBoost
//
//  Number, size and date formatting for both languages.
//

import Foundation

enum Fmt {
    private static let persianDigits: [Character] = Array("۰۱۲۳۴۵۶۷۸۹")

    /// Converts Latin digits to Persian ones when the UI is in Persian.
    static func digits(_ value: String) -> String {
        guard L10n.isPersian else { return value }
        var result = ""
        for character in value {
            if character.isASCII, let number = character.wholeNumberValue {
                result.append(persianDigits[number])
            } else if character == "." {
                result.append("٫")
            } else {
                result.append(character)
            }
        }
        return result
    }

    static func count(_ value: Int) -> String {
        digits(String(value))
    }

    static func percent(_ fraction: Double) -> String {
        let clamped = max(0, min(1, fraction))
        let number = digits(String(Int((clamped * 100).rounded())))
        return L10n.isPersian ? number + "٪" : number + "%"
    }

    /// Splits a size into number and unit. Uses decimal units, like Finder does.
    static func byteParts(_ bytes: Int64) -> (value: String, unit: String) {
        let english = ["bytes", "KB", "MB", "GB", "TB"]
        let persian = ["بایت", "کیلوبایت", "مگابایت", "گیگابایت", "ترابایت"]
        var value = Double(max(0, bytes))
        var index = 0
        while value >= 1000 && index < english.count - 1 {
            value /= 1000
            index += 1
        }
        let decimals: Int
        if index < 2 {
            decimals = 0
        } else if index == 2 {
            decimals = value < 10 ? 1 : 0
        } else {
            decimals = value < 100 ? 2 : 1
        }
        let number = digits(String(format: "%.\(decimals)f", value))
        return (number, L10n.isPersian ? persian[index] : english[index])
    }

    static func bytes(_ bytes: Int64) -> String {
        let parts = byteParts(bytes)
        return parts.value + " " + parts.unit
    }

    static func speed(_ bytesPerSecond: Double) -> String {
        bytes(Int64(max(0, bytesPerSecond))) + t("/s", " بر ثانیه")
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        if days > 0 {
            return digits(t("\(days)d \(hours)h", "\(days) روز و \(hours) ساعت"))
        }
        if hours > 0 {
            return digits(t("\(hours)h \(minutes)m", "\(hours) ساعت و \(minutes) دقیقه"))
        }
        return digits(t("\(minutes)m", "\(minutes) دقیقه"))
    }

    static func date(_ date: Date, time: Bool = true) -> String {
        let formatter = DateFormatter()
        if L10n.isPersian {
            formatter.calendar = Calendar(identifier: .persian)
            formatter.locale = Locale(identifier: "fa_IR")
        } else {
            formatter.locale = Locale(identifier: "en_US")
        }
        formatter.dateStyle = .medium
        formatter.timeStyle = time ? .short : .none
        return formatter.string(from: date)
    }
}
