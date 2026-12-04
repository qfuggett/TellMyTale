//
//  ColoringPage.swift
//  TellMyTale
//
//  A Coloring Book page: line art laid on the Sketchpad's paper for the child
//  to color. See Screen specs → 4. Coloring Book – Classroom.
//

import SwiftUI

struct ColoringPage {
    /// The line art. Like the paper's inner box in the design, it's 992 × 768.
    let art: ImageResource
    /// How much of the art's top is cut off. The app's paper is 66 pt shorter
    /// than the design's (the Main button sits above it), so the art loses
    /// empty wall at the top and floor at the bottom; the drawing stays whole.
    let hiddenTop: CGFloat
    /// How a drawing made on this page is saved.
    let storyType: StoryType
    let storyTitle: String

    static let artSize = CGSize(width: 992, height: 768)
    /// The line color, `#1F1F1F`.
    static let ink = Color(hex: 0x1F1F1F)

    static let classroom = ColoringPage(
        art: .coloringPageClassroom,
        hiddenTop: 40,
        storyType: .school,
        storyTitle: "My School Day"
    )
}

/// The page as drawn: white shapes with dark lines. It goes under the child's
/// coloring. Laid out from the top-left of the paper's inner box, at
/// `scale` times page points.
struct ColoringPageArt: View {
    let page: ColoringPage
    let scale: CGFloat

    var body: some View {
        Image(page.art)
            .resizable()
            .frame(width: ColoringPage.artSize.width * scale, height: ColoringPage.artSize.height * scale)
            .offset(y: -page.hiddenTop * scale)
            .accessibilityHidden(true)
    }
}

/// Only the page's lines. They go over the child's coloring, so paint never
/// hides them. Made from the art itself: its white shapes turn see-through,
/// so a line that's behind something (the floor behind a desk) stays hidden.
struct ColoringPageInk: View {
    let page: ColoringPage
    let scale: CGFloat

    var body: some View {
        ColoringPage.ink
            .mask(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    Color.white
                    ColoringPageArt(page: page, scale: scale)
                }
                .compositingGroup()
                // Lines to full black and everything else to white, then
                // flipped: lines become opaque, everything else clear.
                .contrast(1.33)
                .colorInvert()
                .luminanceToAlpha()
            }
            .accessibilityHidden(true)
    }
}
