//
//  PageWords.swift
//  TellMyTale
//
//  The Text tool: words the child types onto the page. They're kept apart
//  from the PencilKit drawing (which has no text) and saved with the story,
//  so a saved drawing can be edited later. Not in the designs; built in the
//  popups' style.
//

import SwiftUI

/// Words on the page.
struct TextItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var text: String
    /// Where the words are centered, in page points (the paper's inner box,
    /// like the drawing).
    var center: CGPoint
    var color: Color.Resolved

    static let fontSize: CGFloat = 36
    /// Longer words wrap onto more lines.
    static let maxWidth: CGFloat = 600
}

/// The child's words, drawn over the drawing at `scale` times page points.
/// With the Text tool: tap the paper to add words, tap words to change them,
/// drag them to move them.
struct PageWordsLayer: View {
    @Binding var items: [TextItem]
    /// True while the Text tool is selected. Otherwise touches go through to
    /// the drawing underneath.
    let isEditing: Bool
    let pageSize: CGSize
    let scale: CGFloat
    var onAdd: (CGPoint) -> Void = { _ in }
    var onEdit: (TextItem) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if isEditing {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        onAdd(CGPoint(x: location.x / scale, y: location.y / scale))
                    }
                    .accessibilityElement()
                    .accessibilityLabel("Drawing paper")
                    .accessibilityHint("Double-tap to add words.")
                    .accessibilityAddTraits(.isButton)
            }

            ForEach($items) { $item in
                MovableWords(item: $item, isEditing: isEditing, pageSize: pageSize, scale: scale) {
                    onEdit(item)
                }
            }
        }
        .frame(width: pageSize.width * scale, height: pageSize.height * scale, alignment: .topLeading)
        .allowsHitTesting(isEditing)
    }
}

/// One set of words, as drawn on the page and in the saved picture.
struct PageWords: View {
    let item: TextItem
    let scale: CGFloat

    var body: some View {
        WrapWidth(width: TextItem.maxWidth * scale) {
            Text(item.text)
                .font(.rounded(TextItem.fontSize * scale, .bold))
                .foregroundStyle(Color(item.color))
                .multilineTextAlignment(.center)
        }
    }
}

private struct MovableWords: View {
    @Binding var item: TextItem
    let isEditing: Bool
    let pageSize: CGSize
    let scale: CGFloat
    let onTap: () -> Void

    @GestureState private var dragged: CGSize = .zero

    var body: some View {
        PageWords(item: item, scale: scale)
            .padding(10 * scale)
            .overlay {
                // A dashed edge shows the words can be moved and changed.
                if isEditing {
                    RoundedRectangle(cornerRadius: 12 * scale)
                        .strokeBorder(Color.navy900.opacity(0.55), style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .gesture(
                // Global space: the words move with the finger, so their own
                // space would move too.
                DragGesture(minimumDistance: 6, coordinateSpace: .global)
                    .updating($dragged) { value, state, _ in
                        state = value.translation
                    }
                    .onEnded { value in
                        item.center = clamped(CGPoint(
                            x: item.center.x + value.translation.width / scale,
                            y: item.center.y + value.translation.height / scale
                        ))
                    }
            )
            .position(
                x: item.center.x * scale + dragged.width,
                y: item.center.y * scale + dragged.height
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.text)
            .accessibilityHint(isEditing ? "Double-tap to change these words." : "")
            .accessibilityAddTraits(isEditing ? .isButton : [])
    }

    /// Keeps the words' center on the page.
    private func clamped(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: min(max(point.x, 0), pageSize.width),
            y: min(max(point.y, 0), pageSize.height)
        )
    }
}

/// Wraps its text at `width`, but is only as wide as the text itself.
private struct WrapWidth: Layout {
    let width: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: nil)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// "Add your words": the child types the words for the page. It sits near
/// the top of the screen so the keyboard doesn't cover it.
struct TextEntryPopup: View {
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// True when changing words already on the page, so they can be removed.
    let canRemove: Bool
    /// Closes the popup without changing anything.
    let onClose: () -> Void
    /// Called with the typed words. Empty words are removed.
    let onDone: (String) -> Void

    @State private var text: String
    @FocusState private var isTyping: Bool

    init(
        text: String,
        canRemove: Bool,
        scale: CGFloat,
        onClose: @escaping () -> Void,
        onDone: @escaping (String) -> Void
    ) {
        _text = State(initialValue: text)
        self.canRemove = canRemove
        self.scale = scale
        self.onClose = onClose
        self.onDone = onDone
    }

    var body: some View {
        let field = RoundedRectangle(cornerRadius: 20)

        Popup(
            width: 760,
            padding: EdgeInsets(top: 28, leading: 36, bottom: 32, trailing: 36),
            scale: scale,
            top: 36
        ) {
            VStack(spacing: 22) {
                HStack(spacing: 16) {
                    Text("Add your words")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.navy900)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(bordered: true, action: onClose)
                }

                HStack(spacing: 14) {
                    TextField("Type here", text: $text)
                        .font(.rounded(30, .bold))
                        .foregroundStyle(Color.navy900)
                        .focused($isTyping)
                        .submitLabel(.done)
                        .onSubmit { onDone(text) }
                        .padding(.horizontal, 20)
                        .frame(height: 64)
                        .background(field.fill(Color.white))
                        .overlay(field.strokeBorder(Color.navy900, lineWidth: 4))

                    if canRemove {
                        Button {
                            onDone("")
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(Color.navy900)
                                .frame(width: 64, height: 64)
                                .background(Circle().fill(Color.white))
                                .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 4))
                                .contentShape(Circle())
                        }
                        .buttonStyle(PressFadeStyle())
                        .accessibilityLabel("Remove words")
                    }

                    PrimaryButton(title: "Done", sidePadding: 32) {
                        onDone(text)
                    }
                }
            }
        }
        .onAppear { isTyping = true }
    }
}
