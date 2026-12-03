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
    var onOpenMyStories: () -> Void = {}
    var onOpenForParents: () -> Void = {}

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .sky050, dot: .sky100, spacing: 28, diameter: 1.6, scale: scale)
        } content: { scale in
            ZStack(alignment: .topLeading) {
                doodles

                TitleBanner()
                    .place(x: 370, y: 42)

                AppTileButton(title: "Sketchpad", art: .tileSketchpad, action: onOpenSketchpad)
                    .place(x: 158, y: 180)

                // The Coloring Book belongs to another story; it's shown but
                // not wired up yet.
                AppTileButton(title: "Coloring Book", art: .tileColoringBook) {}
                    .place(x: 495, y: 180)

                AppTileButton(title: "My Stories", art: .tileMyStories, action: onOpenMyStories)
                    .place(x: 832, y: 180)

                AppTileButton(
                    title: "For Parents",
                    art: .tileForParents,
                    style: .settings,
                    tileSize: CGSize(width: 119, height: 115),
                    pillSize: CGSize(width: 137, height: 35),
                    isLocked: true,
                    action: onOpenForParents
                )
                .place(x: 832, y: 496)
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

/// "✦ Tell My Tale ✦" on an orange banner with a hard navy shadow.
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
        .frame(width: 440, height: 96)
        .background(shape.fill(Color.orange500))
        .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
        .background(shape.fill(Color.navy900).offset(y: 7))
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
