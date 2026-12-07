//
//  Theme.swift
//  TellMyTale
//
//  Brand colors, type and sizes from the Tell My Tale brand guide (tokens.json).
//

import SwiftUI

// MARK: - Colors

extension Color {
    /// Builds a color from a 0xRRGGBB value.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    // Brand
    static let navy900 = Color(hex: 0x1F3A68)    // primary: text, outlines, icon strokes
    static let navy950 = Color(hex: 0x0F2246)    // hard shadow under navy pills
    static let sky300 = Color(hex: 0x7CCBF2)     // secondary: borders, Moods button
    static let orange500 = Color(hex: 0xF5891F)  // accent: the one thing to tap next
    static let orange700 = Color(hex: 0xC96A12)  // hard shadow under orange buttons
    static let orange100 = Color(hex: 0xFFE3C7)  // selected fill

    // Surfaces
    static let sky050 = Color(hex: 0xEAF6FD)     // Main Page background
    static let sky100 = Color(hex: 0xC4E5F8)     // Main Page dots
    static let sky200 = Color(hex: 0xB5E4FA)     // app tile gradient top
    static let sky400 = Color(hex: 0x5DB8EC)     // app tile gradient bottom
    static let skyDesk = Color(hex: 0x9AD8F5)    // drawing-screen background
    static let skyDeskDot = Color(hex: 0xB9E5FA) // drawing-screen dots
    static let paper = Color(hex: 0xF6F3F3)      // Sketchpad paper
    static let tileGrayTop = Color(hex: 0xE6E9EE)
    static let tileGrayBottom = Color(hex: 0x9AA1AC)

    // My Stories (the storybook)
    static let navySpine = Color(hex: 0x16294B)  // spine strip between the pages
    static let pageCream = Color(hex: 0xFFFDF7)  // storybook pages
    static let pageEdge = Color(hex: 0xE8E1D2)   // page edges under the cover
    static let cardMat = Color(hex: 0xFAF7F0)    // behind a drawing in a story card

    /// Behind popups: the full-screen scrim at 50%, the card's shadow at 35%.
    static let scrim = Color(hex: 0x12203A)

    // Text
    static let inkMuted = Color(hex: 0x4A5873)   // secondary text: subtitles, captions
    static let inkSubtle = Color(hex: 0x6B7890)  // storybook page numbers only (4.4:1)
    static let gearGray = Color(hex: 0x4F5562)   // For Parents gear
}

// MARK: - Type

extension Font {
    /// SF Pro Rounded at an exact size that ignores the reader's text size.
    /// Use only for text that is part of a picture (words written on a
    /// drawing) or for sizes that are already scaled, such as `@ScaledMetric`.
    /// Everything else uses `BrandFont`, which follows Dynamic Type.
    static func roundedFixed(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// Parent-facing text built on a system text style.
    static func parent(_ style: Font.TextStyle, _ weight: Font.Weight) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

/// A brand font (SF Pro Rounded) that grows and shrinks with the text size
/// chosen in iOS Settings → Accessibility → Display & Text Size → Larger Text.
///
/// The size given is the design size at the default text size. It is scaled
/// with `UIFontMetrics` for a matching text style, so body text and button
/// labels grow the most and big titles a little less, as in iOS itself.
/// Apply it with `.font(_:)`, exactly like a `Font`.
struct BrandFont {
    let size: CGFloat
    let weight: Font.Weight
    /// The iOS text style whose scaling curve this font follows.
    let textStyle: Font.TextStyle
    /// The most the font may grow, as a multiple of `size`. Child screens are
    /// drawn on a fixed 1180 × 820 canvas, so very large titles are held back
    /// a little to stay on screen. Body text and labels may grow 2.5×.
    let maxScale: CGFloat

    /// SF Pro Rounded at `size` design points, scaled with Dynamic Type.
    static func rounded(
        _ size: CGFloat,
        _ weight: Font.Weight,
        relativeTo textStyle: Font.TextStyle? = nil,
        maxScale: CGFloat? = nil
    ) -> BrandFont {
        let style = textStyle ?? Self.style(for: size)
        return BrandFont(
            size: size,
            weight: weight,
            textStyle: style,
            maxScale: maxScale ?? (size >= 34 ? 1.8 : 2.5)
        )
    }

    static let appTitle = rounded(44, .bold)
    static let dialogTitle = rounded(40, .bold)
    static let tileLabel = rounded(22, .semibold)
    static let buttonLarge = rounded(24, .bold, relativeTo: .title3)
    static let buttonMedium = rounded(19, .bold, relativeTo: .body)
    /// Sketchpad tool names. Eight of them stack in the 820 pt tall tool rail,
    /// so they grow up to 1.5× rather than 2.5×, to keep every tool on screen.
    static let toolLabel = rounded(15, .bold, maxScale: 1.5)
    static let screenTitle = rounded(38, .heavy)  // "My Stories" top bar
    static let pageTitle = rounded(26, .heavy)    // storybook page headings
    static let meta = rounded(15, .semibold)      // counts and date ranges

    /// Mood tile names: semibold, bold when the tile is selected.
    static func moodLabel(selected: Bool) -> BrandFont {
        rounded(20, selected ? .bold : .semibold)
    }

    /// The text style nearest to a design size, by iOS's default sizes.
    private static func style(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case 34...: .largeTitle
        case 28..<34: .title
        case 22..<28: .title2
        case 20..<22: .title3
        case 17..<20: .body
        case 16..<17: .callout
        case 15..<16: .subheadline
        case 13..<15: .footnote
        case 12..<13: .caption
        default: .caption2
        }
    }

    /// The point size for a given Dynamic Type setting.
    func scaledSize(for typeSize: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
        let scaled = UIFontMetrics(forTextStyle: textStyle.uiTextStyle)
            .scaledValue(for: size, compatibleWith: traits)
        return min(scaled, size * maxScale)
    }

    /// The font for a given Dynamic Type setting.
    func font(for typeSize: DynamicTypeSize) -> Font {
        .roundedFixed(scaledSize(for: typeSize), weight)
    }
}

private struct BrandFontModifier: ViewModifier {
    @Environment(\.dynamicTypeSize) private var typeSize
    let brandFont: BrandFont

    func body(content: Content) -> some View {
        content.font(brandFont.font(for: typeSize))
    }
}

extension View {
    /// Sets a brand font that follows the reader's text size (Dynamic Type).
    func font(_ brandFont: BrandFont) -> some View {
        modifier(BrandFontModifier(brandFont: brandFont))
    }
}

extension Font.TextStyle {
    var uiTextStyle: UIFont.TextStyle {
        switch self {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .body: .body
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        @unknown default: .body
        }
    }
}

// MARK: - Layout

enum Design {
    /// Every screen is laid out at this size (iPad Air 11-inch, landscape)
    /// and scaled to fit other iPads.
    static let screenSize = CGSize(width: 1180, height: 820)
}

// MARK: - Hard "sticker" shadow

extension View {
    /// The brand's unblurred offset shadow, e.g. `0 4px 0 navy-900`.
    func hardShadow(_ color: Color, x: CGFloat = 0, y: CGFloat) -> some View {
        shadow(color: color, radius: 0, x: x, y: y)
    }
}
