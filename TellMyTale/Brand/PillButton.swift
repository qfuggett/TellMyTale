//
//  PillButton.swift
//  TellMyTale
//
//  The white, navy-outlined pill used for header buttons such as Home on the
//  My Stories screen (navy with a sky-blue edge in Dark Mode): 54 pt tall, icon 26 + button-md label, hard navy shadow.
//

import SwiftUI

struct PillButton: View {
    private enum Icon {
        case art(ImageResource)
        case symbol(String)
    }

    let title: String
    private let icon: Icon
    let action: () -> Void

    /// A pill with one of the brand's icons.
    init(title: String, icon: ImageResource, action: @escaping () -> Void) {
        self.title = title
        self.icon = .art(icon)
        self.action = action
    }

    /// A pill with an SF Symbol, drawn bold at 20 pt.
    init(title: String, systemImage: String, action: @escaping () -> Void) {
        self.title = title
        self.icon = .symbol(systemImage)
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                switch icon {
                case .art(let art):
                    Image(art)
                        .resizable()
                        .frame(width: 26, height: 26)
                case .symbol(let name):
                    Image(systemName: name)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Color.ink)
                        .frame(width: 26, height: 26)
                }
                Text(title)
                    .font(.buttonMedium)
                    .foregroundStyle(Color.ink)
            }
        }
        .buttonStyle(PillButtonStyle())
    }
}

private struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        // Pressed (not drawn in the design): sink 3 pt onto the shadow.
        let pressed = configuration.isPressed
        let shape = Capsule()

        configuration.label
            .padding(.leading, 16)
            .padding(.trailing, 22)
            .padding(.vertical, 8)
            // Grows taller with the reader's text size; 54 pt at the default size.
            .frame(minHeight: 54)
            .background(shape.fill(Color.surface))
            .overlay(shape.strokeBorder(Color.outline, lineWidth: 4))
            .offset(y: pressed ? 3 : 0)
            .background(shape.fill(Color.stickerShadow).offset(y: 4))
            .contentShape(shape)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}
