//
//  StoryDetailView.swift
//  TellMyTale
//
//  Story detail (brand guide §6): the drawing the parent tapped, large, on the
//  right page, with the one saved before it on the left, so a parent can see
//  how their child felt that day. The arrows step one story earlier or later.
//

import SwiftUI

struct StoryDetailView: View {
    /// Every story, oldest first.
    var stories: [Story]
    /// The story on the right page.
    @Binding var index: Int
    var onBack: () -> Void
    /// Opens a story, by its place in `stories`, to keep drawing on it.
    var onEdit: (Int) -> Void = { _ in }

    @PhoneLayout private var isPhone

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .deskBackground, dot: .deskDot, spacing: 30, diameter: 2, scale: scale)
        } content: { scale in
            VStack(spacing: 14) {
                header
                StoryBook {
                    if index > 0 {
                        DayPage(story: stories[index - 1], side: .left,
                                onEdit: editAction(for: index - 1)) { index -= 1 }
                    } else {
                        Text("No earlier drawings")
                            .font(.meta)
                            .foregroundStyle(Color.inkMuted)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } right: {
                    DayPage(story: stories[index], side: .right,
                            onEdit: editAction(for: index),
                            canStep: index + 1 < stories.count) { index += 1 }
                }
            }
            .padding(isPhone
                     ? EdgeInsets(top: 14, leading: 96, bottom: 14, trailing: 96)
                     : EdgeInsets(top: 18, leading: 30, bottom: 20, trailing: 30))
            .designScaled(scale)
        }
    }

    /// Only today's stories can be changed (see `Story.isEditable`).
    private func editAction(for i: Int) -> (() -> Void)? {
        guard stories[i].isEditable else { return nil }
        return { onEdit(i) }
    }

    private var header: some View {
        ZStack(alignment: .leading) {
            PillButton(title: "Back to My Stories", icon: .chevronLeft, action: onBack)
            Text("My Stories")
                .font(.screenTitle)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
                .frame(width: 622, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(minHeight: 64)
    }
}

/// One day's page: its date, the drawing, the moods and an arrow to step on.
private struct DayPage: View {
    enum Side { case left, right }

    var story: Story
    var side: Side
    var onEdit: (() -> Void)?
    var canStep = true
    var onStep: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        let isLeft = side == .left

        VStack(spacing: isPhone ? 10 : 20) {
            HStack(spacing: 12) {
                Text(story.longDay)
                    .font(.pageTitle)
                    .foregroundStyle(Color.navy900)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                if let onEdit {
                    PillButton(title: "Edit", systemImage: "pencil", action: onEdit)
                        .accessibilityLabel("Edit drawing from \(story.shortDay)")
                }
            }

            // Smaller on iPhone, where the book is shorter.
            StoryPicture(story: story, height: isPhone ? 200 : 330, cornerRadius: 4)
                .padding(EdgeInsets(top: 12, leading: 12, bottom: 10, trailing: 12))
                .frame(width: isPhone ? 300 : 456)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white)
                        .shadow(color: Color.navy900.opacity(0.18), radius: 4, y: 3)
                )
                .overlay(alignment: .top) {
                    Tape(color: isLeft ? Tape.sky : Tape.orange,
                         size: CGSize(width: 90, height: 24), cornerRadius: 3,
                         angle: isLeft ? -4 : 5)
                        .offset(y: -13)
                }
                .rotationEffect(.degrees(isLeft ? -1.5 : 1.5))
                .accessibilityElement()
                .accessibilityLabel(story.drawingDescription)
                .accessibilityAddTraits(.isImage)

            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    ForEach(story.moods, id: \.self) { mood in
                        Image(mood.face)
                            .resizable()
                            .frame(width: 44, height: 44)
                    }
                }
                Text("Felt \(story.moodNames)")
                    .font(.rounded(22, .bold))
                    .foregroundStyle(Color.navy900)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            // Already part of the drawing's VoiceOver name.
            .accessibilityHidden(true)

            RoundArrowButton(direction: isLeft ? .back : .forward,
                             label: isLeft ? "Earlier day" : "Later day",
                             action: onStep)
                .disabled(!canStep)
        }
        .padding(EdgeInsets(top: 22, leading: 30, bottom: 14, trailing: 30))
    }
}

#Preview(traits: .landscapeLeft) {
    @Previewable @State var index = 1
    let stories = [
        Story(story_id: "preview-1", type: .school, title: "My School Day", mood: .sad,
              date: .now.addingTimeInterval(-86_400)),
        Story(story_id: "preview-2", type: .sketch, title: "My Sketch", mood: .happy,
              extraMoods: [.silly, .tired], date: .now)
    ]
    StoryDetailView(stories: stories, index: $index, onBack: {})
}
