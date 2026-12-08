//
//  ShareDrawingsSheet.swift
//  TellMyTale
//
//  "Share the storybook" in For Parents: the parent taps the drawings they
//  want, then shares just those (Save to Photos, Messages, Mail…). Follows the
//  parent screens' style and text size, not the child screens'.
//

import SwiftUI
import UIKit

struct ShareDrawingsSheet: View {
    /// Every child's saved stories. Ones without a picture are left out.
    let stories: [Story]
    /// Each child's name, by profile, shown under their drawings when more
    /// than one child uses the app.
    var childNames: [UUID: String] = [:]

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<UUID> = []

    /// Newest first, like a photo library.
    private var drawings: [Story] {
        stories
            .filter { $0.artImage != nil }
            .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }

    private var allSelected: Bool {
        !drawings.isEmpty && selected.count == drawings.count
    }

    /// The chosen drawings, in the order shown. Each is shared as a branded
    /// picture: the sketchbook page with "Made with Tell My Tale" and an App Store card.
    private var chosenDrawings: [BrandedDrawing] {
        drawings
            .filter { selected.contains($0.id) }
            .map(BrandedDrawing.init(story:))
    }

    private let columns = [GridItem(.adaptive(minimum: 210, maximum: 300), spacing: 20)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Tap the drawings you want to share. Each one is saved as a sketchbook page with the Tell My Tale banner and an App Store badge.")
                        .font(.parent(.body, .medium))
                        .foregroundStyle(Color.inkSecondary)

                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(drawings) { story in
                            DrawingChoice(story: story, childName: childName(of: story),
                                          isSelected: selected.contains(story.id)) {
                                toggle(story)
                            }
                        }
                    }
                }
                .padding(28)
            }
            .background(Color.screenBackground)
            .safeAreaInset(edge: .bottom) { shareBar }
            .navigationTitle("Share the storybook")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(allSelected ? "Deselect All" : "Select All") {
                        selected = allSelected ? [] : Set(drawings.map(\.id))
                    }
                }
            }
        }
    }

    /// The orange Share button, with how many drawings it will send.
    private var shareBar: some View {
        let count = selected.count
        let title = count == 0 ? "Pick drawings to share"
            : "Share \(count) drawing\(count == 1 ? "" : "s")"

        return HStack {
            if count == 0 {
                ShareBarLabel(title: title)
                    .opacity(0.5)
            } else {
                ShareLink(
                    items: chosenDrawings,
                    preview: { drawing in
                        SharePreview("Drawing from Tell My Tale", image: Self.thumbnail(of: drawing.story))
                    }
                ) {
                    ShareBarLabel(title: title)
                }
                .buttonStyle(PressFadeStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.bar)
    }

    /// The plain drawing, for the share menu's small preview.
    private static func thumbnail(of story: Story) -> Image {
        story.artImage.flatMap(UIImage.init(data:)).map(Image.init(uiImage:)) ?? Image(systemName: "photo")
    }

    /// The child who made it, when there's more than one child.
    private func childName(of story: Story) -> String? {
        guard childNames.count > 1 else { return nil }
        return story.profileID.flatMap { childNames[$0] }
    }

    private func toggle(_ story: Story) {
        if selected.contains(story.id) {
            selected.remove(story.id)
        } else {
            selected.insert(story.id)
        }
    }
}

private struct ShareBarLabel: View {
    let title: String

    var body: some View {
        Label(title, systemImage: "square.and.arrow.up")
            .font(.parent(.headline, .bold))
            .foregroundStyle(Color.navy900)
            .padding(.horizontal, 32)
            .frame(minHeight: 56)
            .background(Capsule().fill(Color.orange500))
            .background(Capsule().fill(Color.orange700).offset(y: 4))
    }
}

/// One drawing in the picker: the picture, who made it and its day, with a
/// check when chosen.
private struct DrawingChoice: View {
    let story: Story
    let childName: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16)

        Button(action: action) {
            VStack(spacing: 8) {
                StoryPicture(story: story, height: 150, cornerRadius: 8)
                Text(childName.map { "\($0) · \(story.shortDay)" } ?? story.shortDay)
                    .font(.parent(.subheadline, .bold))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
            }
            .padding(10)
            .background(shape.fill(isSelected ? Color.selectedFill : Color.surface))
            .overlay(shape.strokeBorder(isSelected ? Color.orange500 : Color.outline.opacity(0.3),
                                        lineWidth: isSelected ? 4 : 2))
            .overlay(alignment: .topTrailing) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(isSelected ? Color.orange500 : Color.inkSecondary)
                    .background(Circle().fill(Color.surface).padding(3))
                    .padding(16)
            }
            .contentShape(shape)
            .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(childName.map { "\($0): \(story.drawingDescription)" } ?? story.drawingDescription)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
