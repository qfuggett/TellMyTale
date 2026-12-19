//
//  DesignScreen.swift
//  TellMyTale
//
//  Screens are laid out in design points (1180 × 820, from the brand guide)
//  and scaled to fit the iPad they run on. The background fills the whole
//  display; the content stays centered at the right proportions.
//

import SwiftUI

struct DesignScreen<Background: View, Content: View>: View {
    /// The design size to lay the screen out at, when it isn't the usual
    /// iPhone or iPad one (the Sketchpad on the iPhone Duo's cover screen).
    var designSize: CGSize? = nil
    /// Draws the full-screen background. Receives the design scale.
    @ViewBuilder var background: (CGFloat) -> Background
    /// Draws the screen content. Receives the design scale.
    @ViewBuilder var content: (CGFloat) -> Content

    @PhoneLayout private var isPhone

    var body: some View {
        GeometryReader { proxy in
            let size = designSize ?? Design.screenSize(isPhone: isPhone)
            let scale = min(proxy.size.width / size.width, proxy.size.height / size.height)
            ZStack {
                background(scale)
                content(scale)
                    .environment(\.designScreenSize, designSize)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }
}

extension Design {
    /// How much to scale the iPhone or iPad design to fit `size`.
    static func scale(for size: CGSize, isPhone: Bool) -> CGFloat {
        let screenSize = screenSize(isPhone: isPhone)
        return min(size.width / screenSize.width, size.height / screenSize.height)
    }
}

/// Full-screen space for a popup shown outside a `DesignScreen`, such as over
/// a whole page. Passes in the design scale.
struct DesignScaleReader<Content: View>: View {
    @ViewBuilder var content: (CGFloat) -> Content

    @PhoneLayout private var isPhone

    var body: some View {
        GeometryReader { proxy in
            content(Design.scale(for: proxy.size, isPhone: isPhone))
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Lays this view out at the design size (iPhone, iPad, or the enclosing
    /// `DesignScreen`'s), then scales it by `scale`.
    /// Positions inside use design points measured from the top-left.
    func designScaled(_ scale: CGFloat) -> some View {
        modifier(DesignScaled(scale: scale))
    }

    /// Places this view with its top-left corner at `(x, y)` in design points.
    func place(x: CGFloat, y: CGFloat) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .offset(x: x, y: y)
    }
}

extension EnvironmentValues {
    /// The design size the enclosing `DesignScreen` was given, if any.
    @Entry var designScreenSize: CGSize? = nil
}

/// See `designScaled(_:)`. The design size is the enclosing `DesignScreen`'s,
/// or else follows `PhoneLayout`.
private struct DesignScaled: ViewModifier {
    let scale: CGFloat

    @PhoneLayout private var isPhone
    @Environment(\.designScreenSize) private var designScreenSize

    func body(content: Content) -> some View {
        let size = designScreenSize ?? Design.screenSize(isPhone: isPhone)
        content
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
    }
}

/// A flat color with a regular grid of small dots, as on the Main Page and the desk.
struct DottedBackground: View {
    var fill: Color
    var dot: Color
    /// Distance between dot centers, in design points.
    var spacing: CGFloat
    /// Dot diameter, in design points.
    var diameter: CGFloat
    var scale: CGFloat

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(fill))
            let step = spacing * scale
            let d = diameter * scale
            guard step > 0 else { return }
            var dots = Path()
            var y = step / 2
            while y < size.height {
                var x = step / 2
                while x < size.width {
                    dots.addEllipse(in: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d))
                    x += step
                }
                y += step
            }
            context.fill(dots, with: .color(dot))
        }
        .accessibilityHidden(true)
    }
}

/// Lays its content out `1 / scale` times bigger than offered, then shrinks
/// it by `scale`. A screen built for the iPad's sizes (like For Parents)
/// then fits an iPhone the way the iPhone design draws it. Unlike
/// `scaleEffect` alone, it takes up only the shrunk size, so scrolling and
/// touches still line up.
struct ZoomOut: Layout {
    let scale: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        let inner = ProposedViewSize(width: proposal.width.map { $0 / scale },
                                     height: proposal.height.map { $0 / scale })
        let size = child.sizeThatFits(inner)
        return CGSize(width: size.width * scale, height: size.height * scale)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: bounds.origin,
            anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width / scale, height: bounds.height / scale)
        )
    }
}

extension View {
    /// Shrinks this view by `scale` after laying it out that much bigger.
    /// See `ZoomOut`.
    func zoomedOut(_ scale: CGFloat) -> some View {
        ZoomOut(scale: scale) {
            self.scaleEffect(scale, anchor: .topLeading)
        }
    }
}

extension Design {
    /// iPhone: how much to shrink a screen laid out in iPad points (For
    /// Parents), so it matches the iPhone design. 1 on iPad. Goes by the
    /// device, not `PhoneLayout`: the iPhone Duo's open screen is only about
    /// 950 points wide, too narrow for For Parents at iPad size.
    static func phoneZoom(for width: CGFloat) -> CGFloat {
        isPhoneDevice ? min(1, width / phoneScreenSize.width) : 1
    }
}
