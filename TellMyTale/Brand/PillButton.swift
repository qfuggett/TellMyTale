//
//  PillButton.swift
//  TellMyTale
//
//  The white, navy-outlined pill used for header buttons such as Home on the
//  My Stories screen: 54 pt tall, icon 26 + button-md label, hard navy shadow.
//

import SwiftUI

struct PillButton: View {
    let title: String
    let icon: ImageResource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(icon)
                    .resizable()
                    .frame(width: 26, height: 26)
                Text(title)
                    .font(.buttonMedium)
                    .foregroundStyle(Color.navy900)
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
            .frame(height: 54)
            .background(shape.fill(Color.white))
            .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
            .offset(y: pressed ? 3 : 0)
            .background(shape.fill(Color.navy900).offset(y: 4))
            .contentShape(shape)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}
