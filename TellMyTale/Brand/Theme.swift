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
    /// SF Pro Rounded, the brand's only typeface.
    static func rounded(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static let appTitle = rounded(44, .bold)
    static let dialogTitle = rounded(40, .bold)
    static let tileLabel = rounded(22, .semibold)
    static let buttonLarge = rounded(24, .bold)
    static let buttonMedium = rounded(19, .bold)
    static let toolLabel = rounded(15, .bold)
    static let screenTitle = rounded(38, .heavy)  // "My Stories" top bar
    static let pageTitle = rounded(26, .heavy)    // storybook page headings
    static let meta = rounded(15, .semibold)      // counts and date ranges

    /// Mood tile names: semibold, bold when the tile is selected.
    static func moodLabel(selected: Bool) -> Font {
        rounded(20, selected ? .bold : .semibold)
    }

    /// Parent-facing text. It follows the reader's text size (Dynamic Type),
    /// unlike the child screens, which are drawn at a fixed design size.
    static func parent(_ style: Font.TextStyle, _ weight: Font.Weight) -> Font {
        .system(style, design: .rounded, weight: weight)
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
