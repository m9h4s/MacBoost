//
//  Theme.swift
//  MacBoost
//
//  "Persian Glass" design tokens: glass surfaces, Poppins for Latin and Estedad
//  for Persian. Light values come from the theme's design-tokens.json; dark ones
//  are matched to them.
//

import SwiftUI
import AppKit
import CoreText

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(nsColor: NSColor(hex: hex, opacity: opacity))
    }

    /// Resolves again by itself whenever the window switches between light and dark.
    init(light: UInt32, _ lightOpacity: Double = 1, dark: UInt32, _ darkOpacity: Double = 1) {
        let lightColor = NSColor(hex: light, opacity: lightOpacity)
        let darkColor = NSColor(hex: dark, opacity: darkOpacity)
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? darkColor : lightColor
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32, opacity: Double = 1) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: CGFloat(opacity)
        )
    }
}

enum Theme {
    // Surfaces
    static let background = Color(light: 0xF7F9FF, dark: 0x0F1422)
    static let card = Color(light: 0xFFFFFF, 0.79, dark: 0xB4C8FF, 0.07)
    static let control = Color(light: 0xFFFFFF, 0.86, dark: 0xB4C8FF, 0.10)
    static let muted = Color(light: 0xEDF1FA, dark: 0x27314A)
    static let hover = Color(light: 0xE8F0FF, dark: 0x25304B)
    static let checkFill = Color(light: 0xFFFFFF, dark: 0x1A2236)
    static let highlight = Color(light: 0xFFFFFF, 0.87, dark: 0xFFFFFF, 0.12)
    static let glowBlue = Color(light: 0xDCE9FF, dark: 0x1D3A70)
    static let glowViolet = Color(light: 0xECE0FF, dark: 0x392A66)

    // Text and lines
    static let text = Color(light: 0x15213B, dark: 0xEAEFFA)
    static let secondary = Color(light: 0x596981, dark: 0xA3B0C8)
    static let border = Color(light: 0xDCE3F1, dark: 0x2B3650)
    static let borderStrong = Color(light: 0xC5D2E9, dark: 0x53648A)

    // Meaning
    static let accent = Color(light: 0x007AFF, dark: 0x3D9BFF)
    static let positive = Color(light: 0x218060, dark: 0x54CFA0)
    static let negative = Color(light: 0xBF4763, dark: 0xF27D96)
    static let violet = Color(light: 0x7958D6, dark: 0xA68CF2)
    static let teal = Color(light: 0x219B9B, dark: 0x4BC7C7)
    static let amber = Color(light: 0xDA9634, dark: 0xE8AC52)
    static let neutralFill = Color(light: 0xE5EBF6, dark: 0x2A3550)
    static let otherData = Color(light: 0xA9B8D3, dark: 0x5C6D92)

    // Tinted labels
    static let violetFill = Color(light: 0xF0E9FA, dark: 0x35294F)
    static let violetText = Color(light: 0x7956A0, dark: 0xCDB4F2)
    static let goldFill = Color(light: 0xFFF1D8, dark: 0x43351B)
    static let goldText = Color(light: 0x8C641A, dark: 0xF0C878)
    static let blueFill = Color(light: 0xE9F1FF, dark: 0x1E345A)
    static let blueText = Color(light: 0x2B5F9B, dark: 0x9CC6FA)

    // Shape
    static let cardRadius: CGFloat = 24
    static let controlRadius: CGFloat = 14
    static let tabRadius: CGFloat = 20
    static let heroRadius: CGFloat = 32
    static let shadow = Color(light: 0x2B4682, dark: 0x000000)

    static func color(for group: CacheGroup) -> Color {
        switch group {
        case .apps: return accent
        case .browsers: return violet
        case .developer: return teal
        case .sandboxed: return Color(light: 0xCA639C, dark: 0xE88BBD)
        case .logs: return Color(light: 0x6C8D48, dark: 0xA0C274)
        case .system: return amber
        case .trash: return Color(light: 0xBC526D, dark: 0xE77F99)
        }
    }
}

// MARK: - Fonts

enum FontLoader {
    /// Registers the bundled fonts for this process only. Nothing is installed.
    static func registerBundledFonts() {
        guard let resources = Bundle.main.resourceURL,
              let enumerator = FileManager.default.enumerator(at: resources, includingPropertiesForKeys: nil) else {
            return
        }
        for case let url as URL in enumerator where url.pathExtension.lowercased() == "ttf" {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

extension Font {
    /// Poppins first, falling back to Estedad for Persian letters and digits.
    static func glass(_ size: CGFloat, bold: Bool = false) -> Font {
        let latinName = bold ? "Poppins-SemiBold" : "Poppins-Regular"
        let persianName = bold ? "Estedad-Bold" : "Estedad-Regular"
        guard let latin = NSFont(name: latinName, size: size) else {
            return .system(size: size, weight: bold ? .semibold : .regular)
        }
        let fallback = NSFontDescriptor(name: persianName, size: size)
        let descriptor = latin.fontDescriptor.addingAttributes([.cascadeList: [fallback]])
        let font = NSFont(descriptor: descriptor, size: size) ?? latin
        return Font(font as CTFont)
    }
}

// MARK: - Window background

private struct BehindWindowBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct GlassBackground: View {
    var body: some View {
        ZStack {
            BehindWindowBlur()
            Theme.background.opacity(0.88)
            RadialGradient(colors: [Theme.glowBlue.opacity(0.9), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 620)
            RadialGradient(colors: [Theme.glowViolet.opacity(0.6), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 520)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Shared modifiers

extension View {
    /// Direction, font and text colour for every window and sheet.
    func glassEnvironment() -> some View {
        self
            .environment(\.layoutDirection, L10n.isPersian ? .rightToLeft : .leftToRight)
            .font(.glass(13))
            .foregroundStyle(Theme.text)
            .tint(Theme.accent)
    }

    func glassCard(padding: CGFloat = 20, radius: CGFloat = Theme.cardRadius) -> some View {
        self
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            }
            .shadow(color: Theme.shadow.opacity(0.05), radius: 19, y: 12)
    }

    /// Paths and identifiers always read left to right.
    func alwaysLeftToRight() -> some View {
        environment(\.layoutDirection, .leftToRight)
    }
}
