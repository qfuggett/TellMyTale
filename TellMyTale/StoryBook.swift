//
//  StoryBook.swift
//  TellMyTale
//
//  The open book shared by the My Stories screens (brand guide §5 and §6):
//  a navy cover holding two cream pages with a spine between them, plus the
//  pieces drawn on its pages. Like the Sketchpad paper, the book looks the
//  same in Dark Mode; only a sky-blue rim is added so it stands off the desk.
//

import SwiftUI
import ImageIO

/// The open book, 1120 × 704 design points. `left` and `right` fill the two
/// 544-wide pages and add their own padding.
struct StoryBook<Left: View, Right: View>: View {
    @ViewBuilder var left: Left
    @ViewBuilder var right: Right

    @PhoneLayout private var isPhone

    var body: some View {
        let cover = RoundedRectangle(cornerRadius: 28)
        let edge = RoundedRectangle(cornerRadius: 26)

        HStack(spacing: 0) {
            BookPage(side: .left) { left }
            Color.navySpine.frame(width: 4)
            BookPage(side: .right) { right }
        }
        .padding(14)
        // Shorter on iPhone, clear of the camera on the left (page 4 of the
        // iPhone design).
        .frame(width: isPhone ? 1107 : 1120, height: isPhone ? 476 : 704)
        .background(cover.fill(Color.navy900))
        // Page edges peeking out under the cover.
        .background {
            edge.fill(Color.pageEdge)
                .overlay(edge.strokeBorder(Color.navy900, lineWidth: 3))
                .padding(EdgeInsets(top: 14, leading: 10, bottom: -6, trailing: 10))
        }
        // The pages, cards and buttons in the book keep their light colors.
        .environment(\.colorScheme, .light)
        // Dark Mode only: a sky-blue rim, so the navy cover shows on the navy desk.
        .overlay(cover.strokeBorder(Color.bookRim, lineWidth: 3))
        // The cover's flat shadow, `0 10px 0 rgba(31,58,104,0.25)`.
        .background(cover.fill(Color.bookShadow).offset(y: 10))
    }
}

/// One cream page, rounded on the outside, shaded toward the spine.
private struct BookPage<Content: View>: View {
    enum Side { case left, right }

    var side: Side
    @ViewBuilder var content: Content

    var body: some View {
        let shape = side == .left
            ? UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 16,
                                     bottomTrailingRadius: 4, topTrailingRadius: 4)
            : UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 4,
                                     bottomTrailingRadius: 16, topTrailingRadius: 16)
        let spine: UnitPoint = side == .left ? .trailing : .leading
        let outside: UnitPoint = side == .left ? .leading : .trailing

        content
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                ZStack(alignment: side == .left ? .trailing : .leading) {
                    Color.pageCream
                    LinearGradient(colors: [Color.navy900.opacity(0.14), .clear],
                                   startPoint: spine, endPoint: outside)
                        .frame(width: 44)
                }
                .clipShape(shape)
                .accessibilityHidden(true)
            }
    }
}

/// A strip of washi tape holding a picture to the page.
struct Tape: View {
    var color: Color
    var size: CGSize
    var cornerRadius: CGFloat
    var angle: Double

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(color)
            .frame(width: size.width, height: size.height)
            .rotationEffect(.degrees(angle))
            .accessibilityHidden(true)
    }

    static let orange = Color.orange500.opacity(0.55)
    static let sky = Color.sky300.opacity(0.8)
    static let yellow = Color(hex: 0xFFD166, opacity: 0.8)
}

/// The 54 pt round arrow buttons: Previous / Earlier day (white, pointing
/// left) and Next / Later day (orange, pointing right). Outside the book,
/// the white one turns navy with a sky-blue edge in Dark Mode.
struct RoundArrowButton: View {
    enum Direction { case back, forward }

    var direction: Direction
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(direction == .back ? .chevronLeft : .chevronRight)
                .resizable()
                .frame(width: 24, height: 24)
        }
        .buttonStyle(RoundArrowStyle(isOrange: direction == .forward))
        .accessibilityLabel(label)
    }
}

private struct RoundArrowStyle: ButtonStyle {
    var isOrange: Bool
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        // Same feel as the header pills: sinks 3 pt onto its navy shadow.
        let pressed = configuration.isPressed

        configuration.label
            .frame(width: 54, height: 54)
            .background(Circle().fill(isOrange ? Color.orange500 : Color.surface))
            // The orange one keeps its navy edge, which its navy arrow matches.
            .overlay(Circle().strokeBorder(isOrange ? Color.navy900 : Color.outline, lineWidth: 4))
            .offset(y: pressed ? 3 : 0)
            .background(Circle().fill(Color.stickerShadow).offset(y: 4))
            .contentShape(Circle())
            // Fade as one piece, so the navy shadow doesn't show through.
            .compositingGroup()
            .opacity(isEnabled ? 1 : 0.35)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

/// A saved drawing, fitted (not cropped) on the card mat.
struct StoryPicture: View {
    var story: Story
    var height: CGFloat
    var cornerRadius: CGFloat

    @State private var image: UIImage?

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.cardMat
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else if story.artImage == nil {
                    Image(systemName: "paintbrush")
                        .font(.system(size: height * 0.3, weight: .bold))
                        .foregroundStyle(Color.inkMuted)
                }
            }
            .task(id: story.id) {
                image = await StoryImages.picture(for: story, width: proxy.size.width)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .accessibilityHidden(true)
    }
}

/// Drawings are saved at twice the page size. Cards show them much smaller,
/// so they're shrunk off the main thread and kept, rather than holding a
/// spread's worth of full-size pictures in memory.
enum StoryImages {
    private static let cache = NSCache<NSString, UIImage>()

    static func picture(for story: Story, width: CGFloat) async -> UIImage? {
        guard let data = story.artImage, width > 0 else { return nil }
        // Enough pixels for a 2x screen, with room for larger iPads.
        let pixels = Int((width * 2.5).rounded(.up))
        let key = "\(story.id)-\(data.count)-\(pixels)" as NSString
        if let cached = cache.object(forKey: key) { return cached }

        let image = await shrink(data, maxPixels: pixels)
        if let image { cache.setObject(image, forKey: key) }
        return image
    }

    private nonisolated static func shrink(_ data: Data, maxPixels: Int) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true
            ]
            guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            else { return nil }
            return UIImage(cgImage: cgImage)
        }.value
    }
}

extension Story {
    /// A story can be changed only on the day it was made, so each page
    /// stays a record of how that day felt. It also needs its PencilKit
    /// drawing; older stories kept only the picture.
    var isEditable: Bool {
        guard drawing != nil, let date else { return false }
        return Calendar.current.isDateInToday(date)
    }

    /// "Mon, Nov 10". Stories saved before dates were kept show their title.
    var shortDay: String {
        date?.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) ?? title
    }

    /// "Tuesday, November 25", or the title for stories without a date.
    /// Nonisolated so the share sheet's file name (`BrandedDrawing`) can use it
    /// off the main actor.
    nonisolated var longDay: String {
        date?.formatted(.dateTime.weekday(.wide).month(.wide).day()) ?? title
    }

    /// The moods as words: "Happy", "Happy and Silly", "Happy, Silly and Tired".
    var moodNames: String {
        moods.map(\.displayName).formatted(.list(type: .and))
    }

    /// What VoiceOver reads for the drawing: "Drawing from Mon, Nov 10, felt Happy and Silly".
    var drawingDescription: String {
        "Drawing from \(shortDay), felt \(moodNames)"
    }
}
