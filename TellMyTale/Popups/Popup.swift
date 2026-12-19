//
//  Popup.swift
//  TellMyTale
//
//  The dark scrim and centered card shared by the popups shown over the
//  Sketchpad and the Coloring Book. See Screen specs → 3. Popups.
//

import SwiftUI
import UIKit

struct Popup<Content: View>: View {
    /// Card width in design points, border included.
    let width: CGFloat
    /// Space between the border and the content, in design points.
    let padding: EdgeInsets
    var fill: Color = .surface
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// Centered when nil. Otherwise the card's distance from the top of the
    /// screen, in design points, e.g. to stay clear of the keyboard. (iPad.)
    var top: CGFloat? = nil
    /// iPhone: the tool this popup belongs to, in design points. The card
    /// sits just left of it, with a small arrow pointing at it, as in the
    /// iPhone design. Ignored on iPad, where popups are centered.
    var pointingAt: CGPoint? = nil
    /// Called when the child taps outside the card, to close it. Nil keeps
    /// the popup open until a button in it is used (the password, say).
    var onTapOutside: (() -> Void)? = nil
    @ViewBuilder let content: Content

    private static var borderWidth: CGFloat { 4 }
    /// The arrow's length from the card's edge to its tip, in design points.
    private static var arrowLength: CGFloat { 18 }

    /// The card's size before scaling, measured once it's laid out.
    @State private var cardSize: CGSize = .zero
    /// The top of the on-screen keyboard, in screen points, while it shows.
    @State private var keyboardTop: CGFloat?

    @PhoneLayout private var isPhone
    @Environment(\.designScreenSize) private var designScreenSize

    var body: some View {
        GeometryReader { proxy in
            let screen = proxy.size
            let placement = place(on: screen)

            ZStack(alignment: .topLeading) {
                // Covers the whole display and takes every touch, so nothing
                // underneath (the canvas included) reacts while the popup is up.
                Color.scrim.opacity(0.5)
                    .contentShape(Rectangle())
                    .onTapGesture { onTapOutside?() }
                    .accessibilityHidden(true)

                if let arrow = placement.arrow {
                    PopupArrow()
                        .fill(fill)
                        .overlay(PopupArrow(open: true).stroke(Color.sky300, lineWidth: Self.borderWidth * placement.scale))
                        .frame(width: Self.arrowLength * placement.scale + 4,
                               height: Self.arrowLength * 2 * placement.scale)
                        .position(arrow)
                        .accessibilityHidden(true)
                }

                card
                    .scaleEffect(placement.scale)
                    .position(placement.center)
            }
            .frame(width: screen.width, height: screen.height)
        }
        .ignoresSafeArea()
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { note in
            guard isPhone,
                  let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            withAnimation(.easeOut(duration: 0.2)) { keyboardTop = frame.minY }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.2)) { keyboardTop = nil }
        }
    }

    private var card: some View {
        let shape = RoundedRectangle(cornerRadius: 40)

        return content
            .padding(padding)
            .padding(Self.borderWidth)
            .frame(width: width)
            .background(
                shape
                    .fill(fill)
                    .shadow(color: Color.scrim.opacity(0.35), radius: 30, y: 24)
            )
            .overlay(shape.strokeBorder(Color.sky300, lineWidth: Self.borderWidth))
            .onGeometryChange(for: CGSize.self) { $0.size } action: { cardSize = $0 }
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
    }

    private struct Placement {
        var scale: CGFloat
        var center: CGPoint
        var arrow: CGPoint?
    }

    /// Where the card goes on a `screen`-sized display, and how big.
    private func place(on screen: CGSize) -> Placement {
        let size = cardSize == .zero ? CGSize(width: width, height: 0) : cardSize

        guard isPhone else {
            // iPad: centered, or `top` from the top, at the design scale.
            let y = top.map { $0 * scale + size.height * scale / 2 } ?? screen.height / 2
            return Placement(scale: scale, center: CGPoint(x: screen.width / 2, y: y))
        }

        // iPhone: as big as designed, but never bigger than the screen (or
        // the space above the keyboard), with a little room around it.
        let margin: CGFloat = 8
        let keyboard = keyboardTop.map { max(0, screen.height - $0) } ?? 0
        let room = CGSize(width: screen.width - margin * 2,
                          height: screen.height - keyboard - margin * 2)
        let fitted = min(scale,
                         room.width / max(size.width, 1),
                         size.height > 0 ? room.height / size.height : scale)
        let half = CGSize(width: size.width * fitted / 2, height: size.height * fitted / 2)
        var center = CGPoint(x: screen.width / 2, y: margin + room.height / 2)

        // Beside its tool, when there's no keyboard in the way.
        guard let pointingAt, keyboard == 0 else {
            return Placement(scale: fitted, center: center)
        }
        let designSize = designScreenSize ?? Design.screenSize(isPhone: isPhone)
        let canvas = CGSize(width: designSize.width * scale, height: designSize.height * scale)
        let tip = CGPoint(x: (screen.width - canvas.width) / 2 + pointingAt.x * scale,
                          y: (screen.height - canvas.height) / 2 + pointingAt.y * scale)
        let arrow = Self.arrowLength * fitted
        center.x = tip.x - arrow - half.width
        // Centered on the screen if the tool is beside the card; otherwise
        // moved up or down just enough to keep the arrow on the card.
        let reach = 44 * fitted
        center.y = min(max(center.y, tip.y - half.height + reach), tip.y + half.height - reach)
        center.y = min(max(center.y, margin + half.height), screen.height - margin - half.height)
        return Placement(scale: fitted, center: center,
                         arrow: CGPoint(x: tip.x - arrow / 2, y: tip.y))
    }
}

/// The small triangle from a popup's right edge to its tool. `open` draws
/// only its two outer sides, for the border.
private struct PopupArrow: Shape {
    var open = false

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - 2, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        if !open { path.closeSubpath() }
        return path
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
