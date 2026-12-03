//
//  Popup.swift
//  TellMyTale
//
//  The dark scrim and centered card shared by the popups shown over the
//  Sketchpad and the Coloring Book. See Screen specs → 3. Popups.
//

import SwiftUI

struct Popup<Content: View>: View {
    /// Card width in design points, border included.
    let width: CGFloat
    /// Space between the border and the content, in design points.
    let padding: EdgeInsets
    var fill: Color = .white
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    @ViewBuilder let content: Content

    private static var borderWidth: CGFloat { 4 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 40)

        ZStack {
            // Covers the whole display and takes every touch, so nothing
            // underneath (the canvas included) reacts while the popup is up.
            Color.scrim.opacity(0.5)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .accessibilityHidden(true)

            content
                .padding(padding)
                .padding(Self.borderWidth)
                .frame(width: width)
                .background(
                    shape
                        .fill(fill)
                        .shadow(color: Color.scrim.opacity(0.35), radius: 30, y: 24)
                )
                .overlay(shape.strokeBorder(Color.sky300, lineWidth: Self.borderWidth))
                .scaleEffect(scale)
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
        }
    }
}

/// The popups' round close button: 52 pt, `close.svg` at 24. Sky-050 on
/// sky-050 cards; white with a 3 pt navy edge on white cards, so it shows.
struct PopupCloseButton: View {
    var bordered = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(.close)
                .resizable()
                .frame(width: 24, height: 24)
                .frame(width: 52, height: 52)
                .background(Circle().fill(bordered ? Color.white : Color.sky050))
                .overlay {
                    if bordered {
                        Circle().strokeBorder(Color.navy900, lineWidth: 3)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
}
