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
    /// Optional, so words saved before sizes were added still load (as medium).
    var size: TextSize? = nil

    /// The words' font size, in page points.
    var fontSize: CGFloat { (size ?? .medium).pointSize }

    /// Longer words wrap onto more lines.
    static let maxWidth: CGFloat = 600
}

/// Three word sizes, so the choice stays easy for a child.
enum TextSize: String, Codable, CaseIterable {
    case small, medium, big

    var name: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .big: "Big"
        }
    }

    /// On the page, in page points.
    var pointSize: CGFloat {
        switch self {
        case .small: 24
        case .medium: 36
        case .big: 58
        }
    }

    /// The "Aa" on its button in the popup.
    fileprivate var sampleSize: CGFloat {
        switch self {
        case .small: 18
        case .medium: 26
        case .big: 36
        }
    }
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
                .font(.roundedFixed(item.fontSize * scale, .bold))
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

/// "Add your words": the child types the words for the page and picks
/// their color and size. It sits near the top of the screen so the keyboard
/// doesn't cover it.
struct TextEntryPopup: View {
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// iPhone: the Text tool, which the popup points at. See `Popup.pointingAt`.
    let pointingAt: CGPoint?
    /// True when changing words already on the page, so they can be removed.
    let canRemove: Bool
    /// Closes the popup without changing anything.
    let onClose: () -> Void
    /// Called with the typed words, their color and size. Empty words are removed.
    let onDone: (String, Color.Resolved, TextSize) -> Void

    @State private var text: String
    @State private var color: Color.Resolved
    @State private var size: TextSize
    @FocusState private var isTyping: Bool

    init(
        words: TextItem,
        canRemove: Bool,
        scale: CGFloat,
        pointingAt: CGPoint? = nil,
        onClose: @escaping () -> Void,
        onDone: @escaping (String, Color.Resolved, TextSize) -> Void
    ) {
        self.pointingAt = pointingAt
        _text = State(initialValue: words.text)
        _color = State(initialValue: words.color)
        _size = State(initialValue: words.size ?? .medium)
        self.canRemove = canRemove
        self.scale = scale
        self.onClose = onClose
        self.onDone = onDone
    }

    /// The same crayons as the Brush, white included (for words on dark paint).
    private static let crayons = BrushColorWheel.crayons
    private let colorColumns = Array(repeating: GridItem(.fixed(46), spacing: 10), count: 9)

    var body: some View {
        let field = RoundedRectangle(cornerRadius: 20)

        Popup(
            width: 900,
            padding: EdgeInsets(top: 26, leading: 36, bottom: 30, trailing: 36),
            scale: scale,
            top: 30,
            pointingAt: pointingAt,
            // Like Done, so typed words aren't lost.
            onTapOutside: { finish() }
        ) {
            VStack(spacing: 20) {
                HStack(spacing: 16) {
                    Text("Add your words")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(bordered: true, action: onClose)
                }

                HStack(spacing: 14) {
                    // Shows the words in the color and size they'll have, on
                    // white like the paper (in Dark Mode too). The placeholder
                    // is ink-muted, 7:1 on white; the system gray is fainter.
                    TextField("Type here", text: $text,
                              prompt: Text("Type here").foregroundStyle(Color.inkMuted))
                        .font(.rounded(fieldFontSize, .bold, maxScale: 1.6))
                        .foregroundColor(Color(color))
                        .lightInkOutline(isLight: color.isNearWhite)
                        .tint(Color.navy900)
                        .focused($isTyping)
                        .submitLabel(.done)
                        .onSubmit(finish)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .frame(minHeight: 72)
                        .background(field.fill(Color.white))
                        .overlay(field.strokeBorder(Color.navy900, lineWidth: 4))
                        .animation(.easeOut(duration: 0.12), value: size)

                    if canRemove {
                        Button {
                            onDone("", color, size)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(Color.ink)
                                .frame(width: 64, height: 64)
                                .background(Circle().fill(Color.surface))
                                .overlay(Circle().strokeBorder(Color.outline, lineWidth: 4))
                                .contentShape(Circle())
                        }
                        .buttonStyle(PressFadeStyle())
                        .accessibilityLabel("Remove words")
                    }

                    PrimaryButton(title: "Done", sidePadding: 32, action: finish)
                }

                HStack(alignment: .top, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("Color")
                        LazyVGrid(columns: colorColumns, spacing: 10) {
                            ForEach(Self.crayons) { crayon in
                                let resolved = crayon.color.resolve(in: EnvironmentValues())
                                WordColorDot(crayon: crayon, isSelected: resolved == color) {
                                    color = resolved
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        sectionLabel("Size")
                        HStack(spacing: 12) {
                            ForEach(TextSize.allCases, id: \.self) { option in
                                WordSizeButton(option: option, color: color, isSelected: option == size) {
                                    size = option
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear { isTyping = true }
    }

    /// The field grows with the size, but stays inside its box.
    private var fieldFontSize: CGFloat {
        switch size {
        case .small: 24
        case .medium: 32
        case .big: 42
        }
    }

    private func finish() {
        onDone(text, color, size)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.tileLabel)
            .foregroundStyle(Color.inkSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// One round color for the words. The current color has an orange ring.
private struct WordColorDot: View {
    let crayon: BrushColorWheel.Crayon
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(crayon.color)
                .overlay(Circle().strokeBorder(Color.outline, lineWidth: 3))
                .frame(width: 36, height: 36)
                .frame(width: 46, height: 46)
                .overlay {
                    if isSelected {
                        Circle().strokeBorder(Color.orange500, lineWidth: 4)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(crayon.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// "Aa" in one of the three sizes, drawn in the words' color.
private struct WordSizeButton: View {
    let option: TextSize
    let color: Color.Resolved
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22)

        Button(action: action) {
            // A size swatch: it matches the words on the page, so it stays fixed.
            Text("Aa")
                .font(.roundedFixed(option.sampleSize, .heavy))
                .foregroundStyle(Color(color))
                .lightInkOutline(isLight: color.isNearWhite)
                .frame(width: 90, height: 102)
                .background(shape.fill(isSelected ? Color.orange100 : Color.white))
                .overlay(shape.strokeBorder(isSelected ? Color.orange500 : Color.navy900,
                                            lineWidth: isSelected ? 5 : 3))
                .contentShape(shape)
                .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel("\(option.name) words")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

extension Color.Resolved {
    /// White and near-white, which would vanish on the popup's white boxes.
    var isNearWhite: Bool { red > 0.92 && green > 0.92 && blue > 0.92 }
}

private extension View {
    /// A thin navy edge around white letters, so they show on white.
    func lightInkOutline(isLight: Bool) -> some View {
        let edge = isLight ? Color.navy900 : .clear
        return self
            .shadow(color: edge, radius: 0, x: 1, y: 1)
            .shadow(color: edge, radius: 0, x: -1, y: -1)
            .shadow(color: edge, radius: 0, x: 1, y: -1)
            .shadow(color: edge, radius: 0, x: -1, y: 1)
    }
}
