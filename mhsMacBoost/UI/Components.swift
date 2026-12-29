//
//  Components.swift
//  MacBoost
//

import SwiftUI

// MARK: - Bindings

extension Binding where Value: Equatable {
    /// Pickers, toggles and sheets may write their value while SwiftUI is still
    /// drawing. This waits for the drawing to finish, and skips unchanged values.
    func deferred() -> Binding<Value> {
        let source = self
        return Binding(
            get: { source.wrappedValue },
            set: { newValue in
                guard newValue != source.wrappedValue else { return }
                DispatchQueue.main.async { source.wrappedValue = newValue }
            }
        )
    }
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.glass(14, bold: true))
            .foregroundStyle(Color.white)
            .padding(.horizontal, 22)
            .frame(minHeight: 44)
            .background(
                LinearGradient(colors: [Color(hex: 0x1F86FF), Color(hex: 0x0068E0)],
                               startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: Theme.controlRadius, style: .continuous)
            )
            .shadow(color: Theme.accent.opacity(isEnabled ? 0.25 : 0), radius: 14, y: 7)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
            .contentShape(Rectangle())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    let compact: Bool
    @Environment(\.isEnabled) private var isEnabled

    init(compact: Bool = false) {
        self.compact = compact
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.glass(compact ? 12 : 13))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, compact ? 12 : 16)
            .frame(minHeight: compact ? 32 : 44)
            .background(
                configuration.isPressed ? Theme.hover : Theme.control,
                in: RoundedRectangle(cornerRadius: compact ? 11 : Theme.controlRadius, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: compact ? 11 : Theme.controlRadius, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            }
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(Rectangle())
    }
}

// MARK: - Checkbox

struct CheckMark: View {
    let state: CheckState
    var color: Color = Theme.accent

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        ZStack {
            shape.fill(state == .off ? Theme.checkFill : color)
            shape.strokeBorder(state == .off ? Theme.borderStrong : color, lineWidth: 1.5)
            if state != .off {
                Image(systemName: state == .on ? "checkmark" : "minus")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.white)
            }
        }
        .frame(width: 20, height: 20)
        .animation(.easeOut(duration: 0.12), value: state)
    }
}

// MARK: - Labels

struct Tag: View {
    enum Kind { case violet, gold, blue }

    let text: String
    let kind: Kind

    init(_ text: String, _ kind: Kind) {
        self.text = text
        self.kind = kind
    }

    private var colors: (fill: Color, text: Color) {
        switch kind {
        case .violet: return (Theme.violetFill, Theme.violetText)
        case .gold: return (Theme.goldFill, Theme.goldText)
        case .blue: return (Theme.blueFill, Theme.blueText)
        }
    }

    var body: some View {
        Text(text)
            .font(.glass(10, bold: true))
            .foregroundStyle(colors.text)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 2)
            .background(colors.fill, in: Capsule())
            .fixedSize()
    }
}

struct SectionTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.glass(20, bold: true))
            Text(subtitle)
                .font(.glass(13))
                .foregroundStyle(Theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A size with a large number and a smaller unit.
struct BigSize: View {
    let bytes: Int64
    var size: CGFloat = 32
    var color: Color = Theme.text

    var body: some View {
        let parts = Fmt.byteParts(bytes)
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(parts.value)
                .font(.glass(size, bold: true))
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(parts.unit)
                .font(.glass(max(12, size * 0.42)))
                .foregroundStyle(Theme.secondary)
        }
        .lineLimit(1)
        .animation(.snappy(duration: 0.25), value: bytes)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Search

struct SearchField: View {
    @Binding var text: String
    let prompt: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.secondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .font(.glass(12))
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t("Clear search", "پاک‌کردن جست‌وجو"))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .background(Theme.control, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Theme.border, lineWidth: 1)
        }
    }
}

// MARK: - Charts

struct BarSegment: Identifiable {
    let id: String
    let label: String
    let bytes: Int64
    let color: Color
}

/// The whole disk in one bar.
struct CapacityBar: View {
    let segments: [BarSegment]
    var height: CGFloat = 18

    private var total: Double {
        max(1, segments.reduce(0.0) { $0 + Double($1.bytes) })
    }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 2) {
                ForEach(segments.filter { $0.bytes > 0 }) { segment in
                    Rectangle()
                        .fill(segment.color)
                        .frame(width: width(of: segment, in: proxy.size.width))
                }
                Spacer(minLength: 0)
            }
            .frame(width: proxy.size.width, alignment: .leading)
            .clipShape(Capsule())
        }
        .frame(height: height)
        .animation(.snappy(duration: 0.3), value: segments.map(\.bytes))
        .accessibilityElement()
        .accessibilityLabel(segments.map { $0.label + " " + Fmt.bytes($0.bytes) }.joined(separator: ", "))
    }

    /// Small segments stay visible, so a few hundred MB on a 1 TB disk can still be seen.
    private func width(of segment: BarSegment, in available: CGFloat) -> CGFloat {
        let shown = segments.filter { $0.bytes > 0 }
        let minimum: CGFloat = 5
        let usable = max(0, available - CGFloat(max(0, shown.count - 1)) * 2 - CGFloat(shown.count) * minimum)
        return minimum + usable * CGFloat(Double(segment.bytes) / total)
    }
}

struct LegendItem: View {
    let segment: BarSegment

    var body: some View {
        HStack(spacing: 7) {
            Circle().fill(segment.color).frame(width: 8, height: 8)
            Text(segment.label).foregroundStyle(Theme.secondary)
            Text(Fmt.bytes(segment.bytes)).font(.glass(12, bold: true))
        }
        .font(.glass(12))
        .lineLimit(1)
        .fixedSize()
    }
}

struct Sparkline: View {
    let values: [Double]
    /// `nil` scales to the largest value in view.
    var maximum: Double? = 1
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let points = layout(in: proxy.size)
            ZStack {
                if points.count > 1 {
                    area(points, height: proxy.size.height)
                        .fill(LinearGradient(colors: [color.opacity(0.2), color.opacity(0.01)],
                                             startPoint: .top, endPoint: .bottom))
                    line(points)
                        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
        }
        // Time runs left to right in both languages.
        .alwaysLeftToRight()
        .accessibilityHidden(true)
    }

    private func layout(in size: CGSize) -> [CGPoint] {
        guard values.count > 1 else { return [] }
        let top = max(maximum ?? (values.max() ?? 1), 0.0001)
        let step = size.width / CGFloat(values.count - 1)
        return values.enumerated().map { index, value in
            let fraction = CGFloat(min(1, max(0, value / top)))
            return CGPoint(x: CGFloat(index) * step, y: (size.height - 2) * (1 - fraction) + 1)
        }
    }

    private func line(_ points: [CGPoint]) -> Path {
        Path { path in path.addLines(points) }
    }

    private func area(_ points: [CGPoint], height: CGFloat) -> Path {
        Path { path in
            guard let first = points.first, let last = points.last else { return }
            path.move(to: CGPoint(x: first.x, y: height))
            for point in points { path.addLine(to: point) }
            path.addLine(to: CGPoint(x: last.x, y: height))
            path.closeSubpath()
        }
    }
}

struct RingGauge: View {
    let fraction: Double
    let color: Color
    var size: CGFloat = 64

    var body: some View {
        ZStack {
            Circle().stroke(Theme.neutralFill, lineWidth: 7)
            Circle()
                .trim(from: 0, to: CGFloat(max(0, min(1, fraction))))
                .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: fraction)
            Text(Fmt.percent(fraction)).font(.glass(size * 0.21, bold: true))
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.accent)
            Text(title).font(.glass(17, bold: true))
            Text(message)
                .font(.glass(13))
                .foregroundStyle(Theme.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 56)
    }
}
