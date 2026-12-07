//
//  PrimaryButton.swift
//  TellMyTale
//
//  The orange pill that moves the child forward ("Let's draw!",
//  "Start drawing!"): 64 pt tall, navy button-lg label, hard orange-700 shadow.
//  The label is navy, never white: white on orange is too hard to read.
//

import SwiftUI

struct PrimaryButton: View {
    let title: String
    /// Space on each side of the label.
    var sidePadding: CGFloat = 48
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.buttonLarge)
                .foregroundStyle(Color.navy900)
                .multilineTextAlignment(.center)
        }
        .buttonStyle(PrimaryButtonStyle(sidePadding: sidePadding))
    }
}

private struct PrimaryButtonStyle: ButtonStyle {
    let sidePadding: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        // Pressed (not drawn in the design): sink 4 of the shadow's 5 pt.
        let pressed = configuration.isPressed
        let shape = Capsule()

        configuration.label
            .padding(.horizontal, sidePadding)
            .padding(.vertical, 10)
            // Grows taller with the reader's text size; 64 pt at the default size.
            .frame(minHeight: 64)
            .background(shape.fill(Color.orange500))
            .offset(y: pressed ? 4 : 0)
            .background(shape.fill(Color.orange700).offset(y: 5))
            .contentShape(shape)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}
