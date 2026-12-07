//
//  ToolButton.swift
//  TellMyTale
//
//  A round, slightly lopsided "sticker" button from the Sketchpad tool rail,
//  with an optional label underneath. See brand guide → ToolButton.
//

import SwiftUI

enum ToolButtonLook {
    /// White fill, 4 pt navy border (navy fill, sky-blue border in Dark Mode).
    case plain
    /// Orange-100 fill (deep amber in Dark Mode), 5 pt orange ring, scaled up 6%.
    case selected
    /// Always-orange action button (Save).
    case action
    /// Sky-blue Moods button.
    case moods
}

struct ToolButton<Icon: View>: View {
    /// Shown under the button, and used as the accessibility label.
    let title: String
    var showsTitle = true
    var size: CGFloat = 64
    let shape: HandDrawnShape
    /// Clockwise degrees.
    let tilt: Double
    var look: ToolButtonLook = .plain
    @ViewBuilder let icon: Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            icon
        }
        .buttonStyle(
            ToolButtonStyle(
                title: showsTitle ? title : nil,
                size: size,
                shape: shape,
                tilt: tilt,
                look: look
            )
        )
        .accessibilityLabel(title)
        .accessibilityAddTraits(look == .selected ? .isSelected : [])
    }
}

private struct ToolButtonStyle: ButtonStyle {
    let title: String?
    let size: CGFloat
    let shape: HandDrawnShape
    let tilt: Double
    let look: ToolButtonLook

    func makeBody(configuration: Configuration) -> some View {
        // Pressed (not drawn in the design; the guide's suggestion):
        // sink 3 pt and shrink the hard shadow to 1 pt.
        let pressed = configuration.isPressed
        let shadowDepth: CGFloat = 4

        VStack(spacing: 3) {
            configuration.label
                .frame(width: size, height: size)
                .background(shape.fill(fill))
                .overlay(shape.strokeBorder(border, lineWidth: borderWidth))
                .offset(y: pressed ? shadowDepth - 1 : 0)
                .background(shape.fill(Color.stickerShadow).offset(y: shadowDepth))
                .rotationEffect(.degrees(tilt))
                .scaleEffect(look == .selected ? 1.06 : 1)

            if let title {
                Text(title)
                    .font(.toolLabel)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 120)
            }
        }
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.08), value: pressed)
        .animation(.spring(duration: 0.2), value: look)
    }

    private var fill: Color {
        switch look {
        case .plain: .surface
        case .selected: .selectedFill
        case .action: .orange500
        case .moods: .sky300
        }
    }

    private var border: Color {
        switch look {
        case .plain: .outline
        case .selected: .orange500
        // Orange Save and sky-blue Moods keep their navy edge in both modes.
        case .action, .moods: .navy900
        }
    }

    private var borderWidth: CGFloat {
        look == .selected ? 5 : 4
    }
}
