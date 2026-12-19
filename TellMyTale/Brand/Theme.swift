//
//  Theme.swift
//  TellMyTale
//
//  Brand colors, type and sizes from the Tell My Tale brand guide (tokens.json).
//

import SwiftUI
import UIKit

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
    static let inkSubtle = Color(hex: 0x6B7890)  // 4.4:1 on page-cream, under 4.5:1: not for text
    static let gearGray = Color(hex: 0x4F5562)   // For Parents gear

    // Dark mode
    static let navyNight = Color(hex: 0x1F3760)  // screen background in Dark Mode
    static let navyNightDot = Color(hex: 0x2A4675) // dots on navy-night
}

// MARK: - Light and Dark Mode

// The brand colors above never change. The colors below follow iOS Settings →
// Display & Brightness → Light / Dark, and are for everything around the
// drawing: screens, buttons, popups, text and icons. The Sketchpad paper,
// coloring pages, storybook pages and saved pictures keep the fixed colors
// in both modes, so a drawing always looks the way it was made.
//
// Every text color here is at least 4.5:1 on what it sits on (WCAG AA).
// Dark Mode: ink on surface 7.8:1, on navy-night 10.8:1, on selected 9.3:1;
// ink-secondary on surface 5.0:1, on surface-soft 5.9:1, on navy-night 7.0:1;
// navy-900 on sky-300 6.3:1 and on orange-500 4.55:1. Edges: sky-300 outline
// 6.6:1 on navy-night and 4.8:1 on surface (3:1 needed for shapes).

extension Color {
    /// A color that switches with iOS Light / Dark appearance.
    nonisolated init(light: Color, dark: Color) {
        let lightColor = UIColor(light)
        let darkColor = UIColor(dark)
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        })
    }

    // Screens
    /// Main Page and For Parents.
    static let screenBackground = Color(light: .sky050, dark: .navyNight)
    static let screenDot = Color(light: .sky100, dark: .navyNightDot)
    /// The desk behind the Sketchpad, Coloring Book and My Stories.
    static let deskBackground = Color(light: .skyDesk, dark: .navyNight)
    static let deskDot = Color(light: .skyDeskDot, dark: .navyNightDot)
    /// Behind the parent help sheets.
    static let sheetBackground = Color(light: .white, dark: .navyNight)

    // Stickers: pills, tool buttons, cards and popups
    /// Fill of white stickers: header pills, tool buttons, cards, popups.
    static let surface = Color(light: .white, dark: Color(hex: 0x2D4C80))
    /// Fill of pale sky-050 pieces: mood tiles, keypad keys, chips, icon circles.
    static let surfaceSoft = Color(light: .sky050, dark: Color(hex: 0x26426F))
    /// Fill of a selected tool, mood, chip or size, with an orange-500 ring.
    static let selectedFill = Color(light: .orange100, dark: Color(hex: 0x5A3A17))
    /// The chunky 3–4 pt edge around stickers.
    static let outline = Color(light: .navy900, dark: .sky300)
    /// The hard, unblurred shadow under stickers.
    static let stickerShadow = Color(light: .navy900, dark: .navy950)
    /// Thin lines between rows and around info pills.
    static let divider = Color(light: .sky100, dark: Color(hex: 0x3C5C90))
    /// The track of a switch that's off.
    static let switchOff = Color(light: .tileGrayTop, dark: Color(hex: 0x4B5E80))

    // Text and icons
    /// Titles, labels, body text and icon strokes on screens and stickers.
    static let ink = Color(light: .navy900, dark: .sky050)
    /// Subtitles, captions and hints.
    static let inkSecondary = Color(light: .inkMuted, dark: Color(hex: 0xB6C8E0))
    /// The white inside an icon (the paint bucket), navy in Dark Mode.
    static let iconFill = Color(light: .white, dark: .navyNight)
    static let gear = Color(light: .gearGray, dark: Color(hex: 0xAEB7C6))

    /// The hard shadow under the orange "Tell My Tale" banner: navy, or light
    /// blue in Dark Mode so it shows on the navy screen. The banner itself
    /// stays orange with navy letters (4.55:1) in both modes.
    static let logoShadow = Color(light: .navy900, dark: .sky300)

    // Main Page tile name pills: navy with white words, or in Dark Mode
    // sky-300 with navy words, so they stand out on the navy screen.
    static let namePill = Color(light: .navy900, dark: .sky300)
    static let namePillText = Color(light: .white, dark: .navy900)

    /// Words and icons for deleting things, e.g. "Delete Profile": dark red
    /// on white (6.6:1), light coral on the dark surface (5.0:1).
    static let danger = Color(light: Color(hex: 0xB42318), dark: Color(hex: 0xFFB4A9))

    // Soft shadows and edges around the paper, tiles and storybook
    static let paperShadow = Color(light: .navy900.opacity(0.22), dark: .black.opacity(0.4))
    static let tileShadow = Color(light: .navy900.opacity(0.25), dark: .black.opacity(0.4))
    static let bookShadow = Color(light: .navy900.opacity(0.25), dark: .black.opacity(0.4))
    /// A sky-blue rim around the navy storybook cover, Dark Mode only, so it
    /// doesn't melt into the navy desk.
    static let bookRim = Color(light: .clear, dark: .sky300)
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
    /// The device itself is an iPhone (the iPhone Duo too, open or closed).
    /// Only for what really depends on the device, like its name and its
    /// buttons. Which layout a screen uses follows `PhoneLayout` instead.
    static let isPhoneDevice = UIDevice.current.userInterfaceIdiom == .phone

    /// Every screen is laid out at this size and scaled to fit the device.
    /// iPad layouts: 1180 × 820 (iPad Air 11-inch, landscape). iPhone
    /// layouts: 1300 × 598, the iPhone's shape in the same units, so
    /// buttons, faces and text keep their iPad sizes and end up about 70% as
    /// big on the phone, as in the iPhone design. (iPhone design pixels ×
    /// 1 / 0.7 = these points.)
    static func screenSize(isPhone: Bool) -> CGSize {
        isPhone ? phoneScreenSize : padScreenSize
    }

    /// "iPhone" or "iPad", for words that name the device.
    static let deviceName = isPhoneDevice ? "iPhone" : "iPad"

    static let padScreenSize = CGSize(width: 1180, height: 820)
    static let phoneScreenSize = CGSize(width: 1300, height: 598)
}

/// Whether a view uses the iPhone layouts (from "Tell My Tale – iPhone
/// landscape") or the iPad ones. It follows the screen's height, not the
/// device: a short screen (compact height: every iPhone in landscape, and
/// the iPhone Duo closed) gets the iPhone layouts; a tall one (regular
/// height: every iPad, and the iPhone Duo open) gets the iPad layouts, so
/// the Duo's big, nearly square screen is filled. It changes when the Duo
/// opens or closes.
///
///     @PhoneLayout private var isPhone
@propertyWrapper
struct PhoneLayout: DynamicProperty {
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var wrappedValue: Bool { verticalSizeClass != .regular }
}

// MARK: - Hard "sticker" shadow

extension View {
    /// The brand's unblurred offset shadow, e.g. `0 4px 0 navy-900`.
    func hardShadow(_ color: Color, x: CGFloat = 0, y: CGFloat) -> some View {
        shadow(color: color, radius: 0, x: x, y: y)
    }
}
