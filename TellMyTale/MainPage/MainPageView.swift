//
//  MainPageView.swift
//  TellMyTale
//
//  The home screen: title banner, the four app tiles and decorative doodles.
//  Layout follows Screen specs → 1. Main Page (positions in design points).
//

import SwiftUI

struct MainPageView: View {
    var onOpenSketchpad: () -> Void = {}
    var onOpenColoringBook: () -> Void = {}
    var onOpenMyStories: () -> Void = {}
    var onOpenForParents: () -> Void = {}

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .screenBackground, dot: .screenDot, spacing: 28, diameter: 1.6, scale: scale)
        } content: { scale in
            ZStack(alignment: .topLeading) {
                doodles

                // Centered on the screen (x 370 at the default text size),
                // so it stays centered when larger text makes it wider.
                TitleBanner()
                    .frame(width: Design.screenSize.width)
                    .place(x: 0, y: 42)

                AppTileButton(title: "Sketchpad", art: .tileSketchpad, action: onOpenSketchpad)
                    .place(x: 158, y: 180)

                AppTileButton(title: "Coloring Book", art: .tileColoringBook, action: onOpenColoringBook)
                    .place(x: 495, y: 180)

                // Stacked, so For Parents moves down when larger text makes
                // the My Stories label taller. At the default text size it
                // sits at y 496, as designed.
                VStack(spacing: 86) {
                    AppTileButton(title: "My Stories", art: .tileMyStories, action: onOpenMyStories)

                    AppTileButton(
                        title: "For Parents",
                        art: .tileForParents,
                        style: .settings,
                        tileSize: CGSize(width: 119, height: 115),
                        pillSize: CGSize(width: 137, height: 35),
                        isLocked: true,
                        action: onOpenForParents
                    )
                }
                .place(x: 832, y: 180)
            }
            .designScaled(scale)
        }
    }

    /// Decorative doodles, hidden from VoiceOver.
    private var doodles: some View {
        ZStack(alignment: .topLeading) {
            doodle(.doodleStar, width: 70, height: 70).place(x: 70, y: 54)
            doodle(.doodleSquiggle, width: 120, height: 50).place(x: 990, y: 70)
            doodle(.doodleRainbow, width: 150, height: 80).place(x: 515, y: 590)
            doodle(.doodleDashedCircle, width: 60, height: 60).place(x: 58, y: 700)
            doodle(.doodleSparkle, width: 56, height: 56).place(x: 1060, y: 710)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func doodle(_ art: ImageResource, width: CGFloat, height: CGFloat) -> some View {
        Image(art)
            .resizable()
            .frame(width: width, height: height)
    }
}

/// "✦ Tell My Tale ✦" on an orange banner with a hard navy shadow. In Dark
/// Mode the banner stays orange and its shadow turns light blue.
private struct TitleBanner: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)

        HStack(spacing: 16) {
            star
            Text("Tell My Tale")
                .font(.appTitle)
                .tracking(0.5)
                .foregroundStyle(Color.navy900)
            star
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 8)
        .frame(minWidth: 440, minHeight: 96)
        .background(shape.fill(Color.orange500))
        .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
        .background(shape.fill(Color.logoShadow).offset(y: 7))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tell My Tale")
        .accessibilityAddTraits(.isHeader)
    }

    private var star: some View {
        Image(.bannerStar)
            .resizable()
            .frame(width: 26, height: 26)
    }
}

#Preview(traits: .landscapeLeft) {
    MainPageView()
}

#Preview("Dark Mode", traits: .landscapeLeft) {
    MainPageView()
        .preferredColorScheme(.dark)
}
