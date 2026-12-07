//
//  StoryCard.swift
//  TellMyTale
//
//  Created by Bryce White on 12/1/26.
//
//  One saved drawing in the Storybook, like a photo taped into a scrapbook
//  (brand guide StoryCard): the drawing, its date and the moods picked that day.
//
import SwiftUI
import UIKit

struct StoryCard: View {
    var story: Story
    /// The card's place on its spread, which picks its tilt and tape.
    var position: Int = 0

    private static let tilts: [Double] = [-2, 1.5, -1, 2, -1.5, 1, 2.5, -2, 1]
    private static let tapeColors = [Tape.orange, Tape.sky, Tape.yellow]

    var body: some View {
        VStack(spacing: 6) {
            StoryPicture(story: story, height: 102, cornerRadius: 3)
            HStack(spacing: 4) {
                Text(story.shortDay)
                    .font(.rounded(14, .bold))
                    .foregroundStyle(Color.navy900)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Spacer(minLength: 0)
                HStack(spacing: 2) {
                    ForEach(story.moods, id: \.self) { mood in
                        Image(mood.face)
                            .resizable()
                            .frame(width: 24, height: 24)
                    }
                }
            }
        }
        .padding(EdgeInsets(top: 8, leading: 8, bottom: 6, trailing: 8))
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white)
                .shadow(color: Color.navy900.opacity(0.18), radius: 4, y: 3)
        )
        .overlay(alignment: .top) {
            Tape(color: Self.tapeColors[position % Self.tapeColors.count],
                 size: CGSize(width: 46, height: 16), cornerRadius: 2,
                 angle: position.isMultiple(of: 2) ? -4 : 5)
                .offset(y: -9)
        }
        .rotationEffect(.degrees(Self.tilts[position % Self.tilts.count]))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(story.drawingDescription)
    }
}
