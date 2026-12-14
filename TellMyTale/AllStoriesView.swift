//
//  AllStoriesView.swift
//  TellMyTale
//
//  Created by Bryce White on 12/1/26.
//
//  My Stories, the Storybook (brand guide §5): every saved drawing, 15 to a
//  spread, oldest first. Tapping one opens Story detail.
//

import SwiftUI

struct AllStoriesView: View {
    @Environment(StoriesManager.self) var storiesManager
    var onGoToMain: () -> Void

    /// The spread being shown, from 0.
    @State private var spread = 0
    /// The story open in Story detail, by its place in `stories`.
    @State private var openStory: Int?
    /// The story open in the Sketchpad to be changed, by its place in `stories`.
    @State private var editingStory: Int?

    /// iPhone pages are shorter: two rows of three on each page.
    private static let perSpread = Design.isPhone ? 12 : 15
    private static let perLeftPage = Design.isPhone ? 6 : 9

    var body: some View {
        // Stories are saved in order, so the list is already oldest first.
        let stories = storiesManager.stories

        if let editingStory, stories.indices.contains(editingStory) {
            let story = stories[editingStory]
            SketchpadView(
                coloringPage: story.type == .school ? .classroom : nil,
                editing: story,
                onGoToMain: { self.editingStory = nil }
            )
            // A fresh Sketchpad for each story edited.
            .id(story.id)
        } else if let openStory, stories.indices.contains(openStory) {
            StoryDetailView(
                stories: stories,
                index: Binding(get: { openStory }, set: { self.openStory = $0 }),
                onBack: {
                    // Back to the spread holding the story last shown.
                    spread = openStory / Self.perSpread
                    self.openStory = nil
                },
                onEdit: { editingStory = $0 }
            )
        } else {
            storybook(stories)
        }
    }

    private func storybook(_ stories: [Story]) -> some View {
        let spreadCount = max(1, (stories.count + Self.perSpread - 1) / Self.perSpread)
        let shown = min(spread, spreadCount - 1)
        let first = shown * Self.perSpread
        let onSpread = Array(stories[first..<min(first + Self.perSpread, stories.count)])
        let left = Array(onSpread.prefix(Self.perLeftPage))
        let right = Array(onSpread.dropFirst(Self.perLeftPage))

        return DesignScreen { scale in
            DottedBackground(fill: .deskBackground, dot: .deskDot, spacing: 30, diameter: 2, scale: scale)
        } content: { scale in
            VStack(spacing: 14) {
                header(spread: shown, of: spreadCount)
                StoryBook {
                    page(number: shown * 2 + 1) {
                        if stories.isEmpty {
                            emptyPage
                        } else {
                            pageHeader(title: Self.monthTitle(onSpread),
                                       detail: onSpread.count == 1 ? "1 drawing" : "\(onSpread.count) drawings")
                            grid(left, firstIndex: first)
                        }
                    }
                } right: {
                    page(number: shown * 2 + 2) {
                        if !onSpread.isEmpty {
                            pageHeader(title: nil, detail: Self.dayRange(onSpread))
                            grid(right, firstIndex: first + Self.perLeftPage)
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if shown + 1 < spreadCount {
                            TurnPageCorner { turnPage(by: 1, of: spreadCount) }
                        }
                    }
                }
            }
            .padding(Design.isPhone
                     ? EdgeInsets(top: 14, leading: 96, bottom: 14, trailing: 96)
                     : EdgeInsets(top: 18, leading: 30, bottom: 20, trailing: 30))
            .designScaled(scale)
        }
    }

    // MARK: Header

    private func header(spread: Int, of spreadCount: Int) -> some View {
        ZStack {
            HStack(spacing: 12) {
                Image(.storybook)
                    .resizable()
                    .frame(width: 40, height: 40)
                    .accessibilityHidden(true)
                Text("My Stories")
                    .font(.screenTitle)
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }

            HStack {
                PillButton(title: "Main", icon: .home, action: onGoToMain)
                Spacer()
                HStack(spacing: 10) {
                    RoundArrowButton(direction: .back, label: "Previous page") {
                        turnPage(by: -1, of: spreadCount)
                    }
                    .disabled(spread == 0)
                    Text("Page \(spread + 1) of \(spreadCount)")
                        .font(.rounded(18, .bold))
                        .foregroundStyle(Color.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(minWidth: 96)
                    RoundArrowButton(direction: .forward, label: "Next page") {
                        turnPage(by: 1, of: spreadCount)
                    }
                    .disabled(spread + 1 >= spreadCount)
                }
            }
        }
        .frame(minHeight: 64)
    }

    private func turnPage(by step: Int, of spreadCount: Int) {
        spread = min(max(spread + step, 0), spreadCount - 1)
    }

    // MARK: Pages

    /// A page's padding, its content from the top and its number at the bottom.
    private func page<Content: View>(number: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            content()
            Spacer(minLength: 0)
            Text("\(number)")
                .font(.rounded(14, .semibold))
                .foregroundStyle(Color.inkMuted)
                .accessibilityHidden(true)
        }
        .padding(EdgeInsets(top: 20, leading: 24, bottom: 14, trailing: 24))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// "November 2026 … 15 drawings" on the left page; only the date range,
    /// on the same baseline, on the right.
    private func pageHeader(title: String?, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title ?? " ")
                .font(.pageTitle)
                .foregroundStyle(Color.navy900)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHidden(title == nil)
            Spacer()
            Text(detail)
                .font(.meta)
                .foregroundStyle(Color.inkMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }

    private func grid(_ stories: [Story], firstIndex: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3),
                  spacing: 18) {
            ForEach(Array(stories.enumerated()), id: \.element.id) { offset, story in
                let index = firstIndex + offset
                Button {
                    openStory = index
                } label: {
                    StoryCard(story: story, position: index % Self.perSpread)
                }
                .buttonStyle(PressFadeStyle())
                .accessibilityHint("Opens this story")
            }
        }
    }

    private var emptyPage: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No stories yet")
                .font(.pageTitle)
                .foregroundStyle(Color.navy900)
                .accessibilityAddTraits(.isHeader)
            Text("Drawings saved in the Sketchpad or Coloring Book show up here.")
                .font(.meta)
                .foregroundStyle(Color.inkMuted)
        }
    }

    // MARK: Dates

    /// "November 2026", or "November – December 2026" when a spread spans months.
    private static func monthTitle(_ stories: [Story]) -> String {
        let dates = stories.compactMap(\.date)
        guard let first = dates.first, let last = dates.last else { return "My Stories" }
        let calendar = Calendar.current
        if calendar.isDate(first, equalTo: last, toGranularity: .month) {
            return first.formatted(.dateTime.month(.wide).year())
        }
        if calendar.isDate(first, equalTo: last, toGranularity: .year) {
            return "\(first.formatted(.dateTime.month(.wide))) – \(last.formatted(.dateTime.month(.wide).year()))"
        }
        return "\(first.formatted(.dateTime.month(.abbreviated).year())) – \(last.formatted(.dateTime.month(.abbreviated).year()))"
    }

    /// "Nov 10 – Nov 28", or one day when that's all the spread holds.
    private static func dayRange(_ stories: [Story]) -> String {
        let dates = stories.compactMap(\.date)
        guard let first = dates.first, let last = dates.last else { return "" }
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        if Calendar.current.isDate(first, inSameDayAs: last) {
            return first.formatted(style)
        }
        return "\(first.formatted(style)) – \(last.formatted(style))"
    }
}

/// The curled corner at the bottom-right of the right page. Same as Next.
private struct TurnPageCorner: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                Image(.pageCurl)
                    .resizable()
                    .frame(width: 150, height: 120)
                HStack(spacing: 4) {
                    Text("Turn page")
                        .font(.rounded(16, .bold))
                        .foregroundStyle(Color.navy900)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Image(.chevronRight)
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 18, height: 18)
                        .foregroundStyle(Color.orange500)
                }
                .padding(16)
            }
            .frame(width: 150, height: 120)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel("Turn page")
    }
}

#Preview(traits: .landscapeLeft) {
    AllStoriesView(onGoToMain: {})
        .environment(StoriesManager())
}
