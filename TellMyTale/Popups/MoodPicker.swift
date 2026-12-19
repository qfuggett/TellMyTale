//
//  MoodPicker.swift
//  TellMyTale
//
//  The "Today I felt…" popup. It opens when the Sketchpad opens and again
//  from the Moods button. See Screen specs → 3a.
//

import SwiftUI

extension Emotions {
    /// The mood's word, always shown with its face so the mood never
    /// depends on color alone.
    var displayName: String {
        switch self {
        case .happy: "Happy"
        case .mad: "Mad"
        case .sad: "Sad"
        case .excited: "Excited"
        case .calm: "Calm"
        case .silly: "Silly"
        case .scared: "Scared"
        case .tired: "Tired"
        }
    }

    /// The mood's face from the brand guide (`mood-*.svg`).
    var face: ImageResource {
        switch self {
        case .happy: .moodHappy
        case .mad: .moodMad
        case .sad: .moodSad
        case .excited: .moodExcited
        case .calm: .moodCalm
        case .silly: .moodSilly
        case .scared: .moodScared
        case .tired: .moodTired
        }
    }
}

struct MoodPicker: View {
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// Closes the popup without changing the moods.
    let onClose: () -> Void
    /// Called with the chosen moods (1 to 3, in the order picked)
    /// when the child taps "DRAW MY DAY!".
    let onConfirm: ([Emotions]) -> Void

    /// The highlighted tiles. They're only saved when the child taps "DRAW MY DAY!".
    @State private var choices: [Emotions]

    @PhoneLayout private var isPhone

    init(
        moods: [Emotions],
        scale: CGFloat,
        onClose: @escaping () -> Void,
        onConfirm: @escaping ([Emotions]) -> Void
    ) {
        let start = Array(moods.prefix(Story.maxMoods))
        _choices = State(initialValue: start.isEmpty ? [.happy] : start)
        self.scale = scale
        self.onClose = onClose
        self.onConfirm = onConfirm
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 4)

    var body: some View {
        // iPhone (page 2 of the iPhone design): wider and tighter, so it
        // fits the short screen at full size.
        Popup(
            width: isPhone ? 850 : 720,
            padding: isPhone
                ? EdgeInsets(top: 22, leading: 40, bottom: 28, trailing: 40)
                : EdgeInsets(top: 36, leading: 40, bottom: 40, trailing: 40),
            fill: .surfaceSoft,
            scale: scale,
            onTapOutside: onClose
        ) {
            VStack(spacing: isPhone ? 14 : 26) {
                HStack(spacing: 16) {
                    Text("Today I felt…")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(action: onClose)
                }

                Text("Pick up to \(Story.maxMoods) feelings")
                    .font(.tileLabel)
                    .foregroundStyle(Color.inkSecondary)
                    .padding(.top, isPhone ? -10 : -14)

                // `Emotions` lists the moods in the design's order:
                // Happy, Mad, Sad, Excited / Calm, Silly, Scared, Tired.
                LazyVGrid(columns: columns, spacing: isPhone ? 8 : 16) {
                    ForEach(Emotions.allCases, id: \.self) { mood in
                        let isSelected = choices.contains(mood)
                        MoodTile(
                            mood: mood,
                            isSelected: isSelected,
                            isDimmed: !isSelected && choices.count >= Story.maxMoods
                        ) {
                            toggle(mood)
                        }
                    }
                }

                PrimaryButton(title: "DRAW MY DAY!") {
                    onConfirm(choices)
                }
            }
        }
    }

    /// Picks or un-picks a mood. At most 3 can be picked, and the last one
    /// can't be un-picked, so every drawing keeps at least one mood.
    private func toggle(_ mood: Emotions) {
        if let index = choices.firstIndex(of: mood) {
            if choices.count > 1 { choices.remove(at: index) }
        } else if choices.count < Story.maxMoods {
            choices.append(mood)
        }
    }
}

/// One choice in the picker: the mood's face above its word.
private struct MoodTile: View {
    let mood: Emotions
    let isSelected: Bool
    /// Three moods are already picked, so this one can't be added.
    var isDimmed = false
    let action: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26)

        Button(action: action) {
            VStack(spacing: 8) {
                Image(mood.face)
                    .resizable()
                    .frame(width: 76, height: 76)
                Text(mood.displayName)
                    .font(.moodLabel(selected: isSelected))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(minHeight: 24)
            }
            // 14 / 8 / 12 inside a 4 pt border.
            .padding(isPhone
                     ? EdgeInsets(top: 10, leading: 12, bottom: 8, trailing: 12)
                     : EdgeInsets(top: 18, leading: 12, bottom: 16, trailing: 12))
            .frame(maxWidth: .infinity)
            // Unselected tiles match the card, so they have no visible edge.
            // That's the design as drawn; it notes white tiles would separate them.
            .background(shape.fill(isSelected ? Color.selectedFill : Color.surfaceSoft))
            .overlay(shape.strokeBorder(isSelected ? Color.orange500 : Color.surfaceSoft, lineWidth: 4))
            .contentShape(shape)
            .opacity(isDimmed ? 0.45 : 1)
            .animation(.easeOut(duration: 0.12), value: isSelected)
            .animation(.easeOut(duration: 0.12), value: isDimmed)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mood.displayName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview(traits: .landscapeLeft) {
    DesignScreen { scale in
        DottedBackground(fill: .deskBackground, dot: .deskDot, spacing: 30, diameter: 2, scale: scale)
    } content: { scale in
        MoodPicker(moods: [.happy, .silly], scale: scale, onClose: {}, onConfirm: { _ in })
    }
}
