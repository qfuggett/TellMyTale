//
//  SecretShape.swift
//  TellMyTale
//
//  A child's password: one of eight shapes, each its own color, picked when
//  they make their profile. Switching to their profile asks for it, so
//  children can't open each other's drawings by accident. Made for small
//  children, not for security; the parent password guards deleting.
//

import SwiftUI

enum SecretShape: String, Codable, CaseIterable, Identifiable {
    case circle, square, triangle, star, heart, diamond, pentagon, hexagon

    var id: String { rawValue }

    /// Its color and shape, e.g. "Red circle", for VoiceOver.
    var name: String {
        switch self {
        case .circle: "Red circle"
        case .square: "Blue square"
        case .triangle: "Green triangle"
        case .star: "Yellow star"
        case .heart: "Pink heart"
        case .diamond: "Purple diamond"
        case .pentagon: "Orange pentagon"
        case .hexagon: "Teal hexagon"
        }
    }

    var color: Color {
        switch self {
        case .circle: Color(hex: 0xE5484D)
        case .square: Color(hex: 0x5DB8EC)
        case .triangle: Color(hex: 0x4FB477)
        case .star: Color(hex: 0xFFD166)
        case .heart: Color(hex: 0xF28CB1)
        case .diamond: Color(hex: 0xA98BE0)
        case .pentagon: Color(hex: 0xF5891F)
        case .hexagon: Color(hex: 0x2FA4A9)
        }
    }

    /// The Shapes tool's outline for it, so it matches the Sketchpad.
    fileprivate var kind: PageShape.Kind {
        switch self {
        case .circle: .circle
        case .square: .square
        case .triangle: .triangle
        case .star: .star
        case .heart: .heart
        case .diamond: .diamond
        case .pentagon: .pentagon
        case .hexagon: .hexagon
        }
    }

    /// Its proportions, as width over height.
    fileprivate var aspect: CGFloat {
        switch self {
        case .circle, .square: 1
        case .triangle, .hexagon: 1.15
        case .diamond: 0.78
        case .star, .heart, .pentagon: 1.05
        }
    }
}

/// A secret shape: its color with an outline (navy, or sky blue in Dark Mode
/// so it shows on the dark cards). `size` is the longer side.
struct SecretShapeArt: View {
    let shape: SecretShape
    var size: CGFloat = 52

    var body: some View {
        let line: CGFloat = 3.5
        let outline = PageShapeOutline(kind: shape.kind, inset: line / 2)
        let width = shape.aspect >= 1 ? size : size * shape.aspect
        let height = shape.aspect >= 1 ? size / shape.aspect : size

        ZStack {
            outline.fill(shape.color)
            outline.stroke(Color.outline, style: StrokeStyle(lineWidth: line, lineJoin: .round))
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

/// One secret shape on a card, to pick or to tap as a password. A picked
/// one has an orange edge on a soft orange card.
struct SecretShapeButton: View {
    let shape: SecretShape
    var isSelected = false
    var cardSize = CGSize(width: 90, height: 84)
    let action: () -> Void

    var body: some View {
        let card = RoundedRectangle(cornerRadius: 20)

        Button(action: action) {
            SecretShapeArt(shape: shape, size: min(cardSize.width, cardSize.height) * 0.6)
                .frame(width: cardSize.width, height: cardSize.height)
                .background(card.fill(isSelected ? Color.selectedFill : Color.surfaceSoft))
                .overlay(card.strokeBorder(isSelected ? Color.orange500 : Color.outline,
                                           lineWidth: isSelected ? 5 : 3))
                .contentShape(card)
                .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(shape.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "Hi, Leo! Tap your secret shape.": switching to a child who has a
/// secret shape. A grown-up can let them in with the parent password if
/// they forget it.
struct ShapeLockPopup: View {
    let profile: ChildProfile
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    let onClose: () -> Void
    let onUnlock: () -> Void
    let onAskGrownUp: () -> Void

    @State private var problem: String?
    @State private var shakes: CGFloat = 0

    private let columns = Array(repeating: GridItem(.fixed(100), spacing: 14), count: 4)

    var body: some View {
        Popup(
            width: 560,
            padding: EdgeInsets(top: 24, leading: 36, bottom: 16, trailing: 36),
            scale: scale
        ) {
            VStack(spacing: 0) {
                Image(profile.character.art)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 60, height: 108)
                    .accessibilityHidden(true)

                Text(profile.hasName ? "Hi, \(profile.name)!" : "Hi!")
                    .font(.dialogTitle)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .padding(.top, 10)
                    .accessibilityAddTraits(.isHeader)

                Text(problem ?? "Tap your secret shape.")
                    .font(.rounded(22, .semibold))
                    .foregroundStyle(problem == nil ? Color.inkSecondary : Color.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(SecretShape.allCases) { shape in
                        SecretShapeButton(shape: shape, cardSize: CGSize(width: 100, height: 92)) {
                            tapped(shape)
                        }
                    }
                }
                .modifier(Shake(amount: shakes))
                .padding(.top, 22)

                Button("Forgot it? Ask a grown-up", action: onAskGrownUp)
                    .font(.rounded(18, .bold))
                    .underline()
                    .foregroundStyle(Color.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                    .accessibilityHint("Asks for the parent password.")
            }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topTrailing) {
                PopupCloseButton(bordered: true, action: onClose)
                    .offset(x: 12, y: -4)
            }
        }
    }

    private func tapped(_ shape: SecretShape) {
        if shape == profile.secretShape {
            onUnlock()
        } else {
            let message = "That's not it. Try again!"
            problem = message
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            AccessibilityNotification.Announcement(message).post()
        }
    }
}

#Preview("Secret shape", traits: .landscapeLeft) {
    DesignScaleReader { scale in
        ShapeLockPopup(profile: ChildProfile(name: "Leo", character: .bob, secretShape: .star),
                       scale: scale, onClose: {}, onUnlock: {}, onAskGrownUp: {})
    }
    .background(Color.screenBackground)
}
