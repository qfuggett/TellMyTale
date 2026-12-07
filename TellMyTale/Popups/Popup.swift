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
    var fill: Color = .surface
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// Centered when nil. Otherwise the card's distance from the top of the
    /// screen, in design points, e.g. to stay clear of the keyboard.
    var top: CGFloat? = nil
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
                .scaleEffect(scale, anchor: top == nil ? .center : .top)
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
                .padding(.top, (top ?? 0) * scale)
                .frame(maxHeight: .infinity, alignment: top == nil ? .center : .top)
        }
    }
}

/// The popups' round close button: 52 pt, `close.svg` at 24. Sky-050 on
/// sky-050 cards; white with a 3 pt navy edge on white cards, so it shows.
/// In Dark Mode the same, in the dark surface colors with a sky-blue edge.
struct PopupCloseButton: View {
    var bordered = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(.close)
                .resizable()
                .frame(width: 24, height: 24)
                .frame(width: 52, height: 52)
                .background(Circle().fill(bordered ? Color.surface : Color.surfaceSoft))
                .overlay {
                    if bordered {
                        Circle().strokeBorder(Color.outline, lineWidth: 3)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close")
    }
}
