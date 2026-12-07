//
//  BrandedDrawing.swift
//  TellMyTale
//
//  The picture a parent saves or sends from "Share the storybook": the
//  drawing on the Sketchpad's spiral-bound paper, on the sky-blue desk, with
//  a "Made with Tell My Tale" banner and an "Available on the App Store" card.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// A saved story, shared as a branded PNG. The picture is only drawn when
/// the parent picks where it goes (Save Image, Messages…), not up front.
struct BrandedDrawing: Transferable {
    let story: Story

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            try await MainActor.run { try item.pngData() }
        }
        .suggestedFileName { "Tell My Tale – \($0.story.longDay).png" }
    }

    @MainActor
    func pngData() throws -> Data {
        let renderer = ImageRenderer(content: BrandedDrawingPage(story: story))
        renderer.scale = 2
        guard let data = renderer.uiImage?.pngData() else {
            throw CocoaError(.fileWriteUnknown)
        }
        return data
    }
}

/// The whole branded picture, drawn at a fixed size in design points.
/// It's an exported image, not on-screen text, so its words use fixed sizes
/// (`roundedFixed`) and don't change with the parent's text size.
struct BrandedDrawingPage: View {
    let story: Story

    static let size = CGSize(width: 1200, height: 1050)

    // The drawing keeps the Sketchpad page's shape (992 × 702).
    private static let inner = CGSize(width: 1040, height: 736)
    private static let border: CGFloat = 4
    private static let paper = CGRect(x: 96, y: 52,
                                      width: inner.width + border * 2,
                                      height: inner.height + border * 2)
    private static let paperShape = HandDrawnShape.points([18, 30, 22, 34], [30, 18, 34, 22])

    var body: some View {
        ZStack(alignment: .topLeading) {
            DottedBackground(fill: .skyDesk, dot: .skyDeskDot, spacing: 30, diameter: 2, scale: 1)

            sheet
            footer
                .frame(width: Self.size.width - 120)
                .place(x: 60, y: Self.paper.maxY + 44)
        }
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .environment(\.colorScheme, .light)
    }

    // MARK: - The sketchbook sheet

    private var sheet: some View {
        let paper = Self.paper
        let shape = Self.paperShape
        let innerShape = HandDrawnShape.points([14, 26, 18, 30], [26, 14, 30, 18])

        return ZStack(alignment: .topLeading) {
            shape
                .fill(Color.paper)
                .background(shape.fill(Color.navy900.opacity(0.22)).offset(x: 8, y: 10))
                .frame(width: paper.width, height: paper.height)
                .place(x: paper.minX, y: paper.minY)

            drawing
                .frame(width: Self.inner.width, height: Self.inner.height)
                .clipShape(innerShape)
                .place(x: paper.minX + Self.border, y: paper.minY + Self.border)

            shape
                .strokeBorder(Color.navy900, lineWidth: Self.border)
                .frame(width: paper.width, height: paper.height)
                .place(x: paper.minX, y: paper.minY)

            // Spiral down the left edge, like the Sketchpad.
            Image(.spiralBinding)
                .resizable()
                .frame(width: 70, height: 776)
                .offset(y: 10)
                .frame(width: 70, height: paper.height, alignment: .top)
                .clipped()
                .place(x: paper.minX - 18, y: paper.minY)

            // Washi tape: orange over the top edge, sky blue over the right.
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.orange500.opacity(0.6))
                .frame(width: 120, height: 32)
                .rotationEffect(.degrees(6))
                .place(x: paper.maxX - 190, y: paper.minY - 16)

            RoundedRectangle(cornerRadius: 3)
                .fill(Color.sky300.opacity(0.75))
                .frame(width: 100, height: 30)
                .rotationEffect(.degrees(-58))
                .place(x: paper.maxX - 78, y: paper.maxY - 90)
        }
    }

    @ViewBuilder
    private var drawing: some View {
        if let data = story.artImage, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Color.paper
        }
    }

    // MARK: - Banner, day, moods and App Store card

    private var footer: some View {
        HStack(alignment: .center, spacing: 28) {
            MadeWithBanner()

            // The day and moods sit centered in the space between the banner
            // and the App Store card.
            VStack(alignment: .center, spacing: 10) {
                Text(story.longDay)
                    .font(.roundedFixed(30, .heavy))
                    .foregroundStyle(Color.navy900)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 8) {
                    ForEach(story.moods, id: \.self) { mood in
                        Image(mood.face)
                            .resizable()
                            .frame(width: 40, height: 40)
                    }
                    Text("Felt \(story.moodNames)")
                        .font(.roundedFixed(22, .bold))
                        .foregroundStyle(Color.navy900)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)

            AppStoreCard()
        }
    }
}

/// "made with ✦ Tell My Tale ✦" in the Main Page's orange title banner style.
private struct MadeWithBanner: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)

        VStack(spacing: 0) {
            Text("made with")
                .font(.roundedFixed(20, .bold))
                .foregroundStyle(Color.navy900)
            HStack(spacing: 12) {
                star
                Text("Tell My Tale")
                    .font(.roundedFixed(38, .bold))
                    .tracking(0.5)
                    .foregroundStyle(Color.navy900)
                star
            }
        }
        .padding(.horizontal, 26)
        .frame(height: 104)
        .background(shape.fill(Color.orange500))
        .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
        .background(shape.fill(Color.navy900).offset(y: 7))
        .rotationEffect(.degrees(-2))
    }

    private var star: some View {
        Image(.bannerStar)
            .resizable()
            .frame(width: 22, height: 22)
    }
}

/// "Available on the App Store" with the app's icon, on a white card in the
/// brand's sticker style.
private struct AppStoreCard: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let iconShape = RoundedRectangle(cornerRadius: 19, style: .continuous)

        HStack(spacing: 16) {
            Image(.appIcon)
                .resizable()
                .scaledToFill()
                .frame(width: 84, height: 84)
                .clipShape(iconShape)
                .overlay(iconShape.strokeBorder(Color.navy900, lineWidth: 3))

            VStack(alignment: .leading, spacing: 0) {
                Text("Available on the")
                    .font(.roundedFixed(19, .bold))
                    .foregroundStyle(Color.inkMuted)
                Text("App Store")
                    .font(.roundedFixed(34, .heavy))
                    .foregroundStyle(Color.navy900)
            }
            .fixedSize()
        }
        .padding(EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 24))
        .background(shape.fill(Color.white))
        .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
        .background(shape.fill(Color.navy900).offset(y: 6))
        .rotationEffect(.degrees(2))
    }
}

#Preview(traits: .landscapeLeft) {
    BrandedDrawingPage(
        story: Story(story_id: "preview", type: .sketch, title: "My Sketch", mood: .happy,
                     extraMoods: [.silly, .excited], date: .now)
    )
    .scaleEffect(0.6)
}
