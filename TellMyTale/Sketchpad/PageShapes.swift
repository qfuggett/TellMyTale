//
//  PageShapes.swift
//  TellMyTale
//
//  The Shapes tool: the child picks a shape from a popup and it lands on
//  the page with a dragger to make it bigger or smaller. Shapes can be
//  moved, removed, and filled with the Fill tool. They're kept apart from
//  the PencilKit drawing and saved with the story, so a saved drawing can be
//  changed later. Not in the designs; built in the popups' style.
//

import SwiftUI

/// A shape on the page.
nonisolated struct PageShape: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: Kind
    /// Center, in page points (the paper's inner box, like the drawing).
    var center: CGPoint
    /// In page points.
    var size: CGSize
    /// Set with the Fill tool. Until then the inside is see-through.
    var fillColor: Color.Resolved?
    /// True when the shape sits under the child's drawing, so they can draw
    /// over it. New shapes start this way; "Bring to front" sets it to false.
    /// Optional, so stories saved before shapes had layers still load (with
    /// every shape in front, as they were saved).
    var isBehind: Bool? = nil

    /// Under the drawing (new shapes, "Send to back"), or on top of it
    /// ("Bring to front", and shapes from older stories).
    var behind: Bool { isBehind ?? false }

    static let lineWidth: CGFloat = 5
    static let smallestSide: CGFloat = 40
    static let largestSide: CGFloat = 680

    var frame: CGRect {
        CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2,
               width: size.width, height: size.height)
    }

    /// True when `point` (page points) is on or inside the shape.
    func contains(_ point: CGPoint) -> Bool {
        kind.path(in: frame).contains(point)
    }

    /// In the popup's order: five across, two rows.
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case circle, square, triangle, star, heart
        case oval, rectangle, diamond, pentagon, hexagon

        var id: String { rawValue }
        var name: String { rawValue.capitalized }

        /// Size when added to the page, in page points.
        var startSize: CGSize {
            switch self {
            case .circle, .square: CGSize(width: 200, height: 200)
            case .oval: CGSize(width: 260, height: 180)
            case .rectangle: CGSize(width: 280, height: 180)
            case .triangle, .hexagon: CGSize(width: 230, height: 200)
            case .diamond: CGSize(width: 180, height: 230)
            case .pentagon, .star, .heart: CGSize(width: 220, height: 210)
            }
        }

        func path(in rect: CGRect) -> Path {
            switch self {
            case .circle, .oval:
                return Path(ellipseIn: rect)
            case .square, .rectangle:
                return Path(rect)
            case .triangle:
                return Self.polygon([(0.5, 0), (1, 1), (0, 1)], in: rect)
            case .diamond:
                return Self.polygon([(0.5, 0), (1, 0.5), (0.5, 1), (0, 0.5)], in: rect)
            case .pentagon:
                return Self.polygon(Self.regular(sides: 5, startDegrees: -90), in: rect)
            case .hexagon:
                return Self.polygon(Self.regular(sides: 6, startDegrees: 0), in: rect)
            case .star:
                return Self.polygon(Self.starPoints, in: rect)
            case .heart:
                return Self.heart(in: rect)
            }
        }

        /// Points on a unit circle, stretched to fill a 0…1 box.
        private static func regular(sides: Int, startDegrees: Double) -> [(Double, Double)] {
            fitted((0..<sides).map { side in
                let angle = (startDegrees + Double(side) * 360 / Double(sides)) * .pi / 180
                return (cos(angle), sin(angle))
            })
        }

        private static let starPoints: [(Double, Double)] = fitted((0..<10).map { point in
            let angle = (-90 + Double(point) * 36) * .pi / 180
            let radius = point.isMultiple(of: 2) ? 1 : 0.45
            return (cos(angle) * radius, sin(angle) * radius)
        })

        /// Scales points so they span exactly 0…1 both ways.
        private static func fitted(_ points: [(Double, Double)]) -> [(Double, Double)] {
            let xs = points.map(\.0), ys = points.map(\.1)
            let minX = xs.min()!, maxX = xs.max()!, minY = ys.min()!, maxY = ys.max()!
            return points.map { ((($0.0 - minX) / (maxX - minX)), (($0.1 - minY) / (maxY - minY))) }
        }

        private static func polygon(_ points: [(Double, Double)], in rect: CGRect) -> Path {
            var path = Path()
            path.addLines(points.map { point(rect, $0.0, $0.1) })
            path.closeSubpath()
            return path
        }

        /// The heart from `tool-shapes.svg` (x 4…36, y 6…34 on its 40 grid).
        private static func heart(in rect: CGRect) -> Path {
            func p(_ x: Double, _ y: Double) -> CGPoint { point(rect, (x - 4) / 32, (y - 6) / 28) }
            var path = Path()
            path.move(to: p(20, 34))
            path.addCurve(to: p(4, 14), control1: p(10, 27), control2: p(4, 21))
            path.addCurve(to: p(12, 6), control1: p(4, 9), control2: p(8, 6))
            path.addCurve(to: p(20, 11), control1: p(16, 6), control2: p(18.5, 8.5))
            path.addCurve(to: p(28, 6), control1: p(21.5, 8.5), control2: p(24, 6))
            path.addCurve(to: p(36, 14), control1: p(32, 6), control2: p(36, 9))
            path.addCurve(to: p(20, 34), control1: p(36, 21), control2: p(30, 27))
            path.closeSubpath()
            return path
        }

        private static func point(_ rect: CGRect, _ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
        }
    }
}

/// A shape kind as a SwiftUI shape, drawn `inset` in from its frame so a
/// stroke stays inside it.
struct PageShapeOutline: Shape {
    let kind: PageShape.Kind
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        kind.path(in: rect.insetBy(dx: inset, dy: inset))
    }
}

/// One shape as drawn on the page and in the saved picture: its fill, then
/// its outline in the coloring pages' ink.
struct PageShapeArt: View {
    let shape: PageShape
    let scale: CGFloat

    var body: some View {
        let line = PageShape.lineWidth * scale
        let outline = PageShapeOutline(kind: shape.kind, inset: line / 2)

        ZStack {
            if let fill = shape.fillColor {
                outline.fill(Color(fill))
            }
            outline.stroke(ColoringPage.ink, style: StrokeStyle(lineWidth: line, lineJoin: .round))
        }
        .frame(width: shape.size.width * scale, height: shape.size.height * scale)
    }
}

/// Shapes drawn under the child's drawing (new ones, "Send to back"), at `scale`
/// times page points. Only their art: touching them happens in
/// `PageShapesLayer`, which sits on top.
struct PageShapesArtLayer: View {
    let shapes: [PageShape]
    let pageSize: CGSize
    let scale: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(shapes) { shape in
                PageShapeArt(shape: shape, scale: scale)
                    .position(x: shape.center.x * scale, y: shape.center.y * scale)
            }
        }
        .frame(width: pageSize.width * scale, height: pageSize.height * scale, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The shapes on the page, drawn at `scale` times page points. With the
/// Shapes tool: tap a shape to show its dragger, drag it to move it, and tap
/// anywhere else to put the dragger away. Shapes sent to the back are drawn
/// by `PageShapesArtLayer` under the drawing; here they're only touchable
/// (and drawn while a finger moves or resizes them).
struct PageShapesLayer: View {
    let shapes: [PageShape]
    @Binding var selectedID: UUID?
    /// True while the Shapes tool is selected. Otherwise touches go through.
    let isEditing: Bool
    let pageSize: CGSize
    let scale: CGFloat
    var onMove: (UUID, CGPoint) -> Void = { _, _ in }
    var onResize: (UUID, CGSize) -> Void = { _, _ in }
    var onRemove: (UUID) -> Void = { _ in }
    /// "Send to back" or "Bring to front" on a shape.
    var onChangeLayer: (UUID) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if isEditing {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { selectedID = nil }
                    .accessibilityHidden(true)
            }

            ForEach(shapes) { shape in
                EditableShape(
                    shape: shape,
                    isEditing: isEditing,
                    isSelected: isEditing && selectedID == shape.id,
                    pageSize: pageSize,
                    scale: scale,
                    onSelect: { selectedID = shape.id },
                    onMove: { onMove(shape.id, $0) },
                    onResize: { onResize(shape.id, $0) },
                    onRemove: { onRemove(shape.id) },
                    onChangeLayer: { onChangeLayer(shape.id) }
                )
            }
        }
        .frame(width: pageSize.width * scale, height: pageSize.height * scale, alignment: .topLeading)
        .allowsHitTesting(isEditing)
    }
}

private struct EditableShape: View {
    let shape: PageShape
    let isEditing: Bool
    let isSelected: Bool
    let pageSize: CGSize
    let scale: CGFloat
    let onSelect: () -> Void
    let onMove: (CGPoint) -> Void
    let onResize: (CGSize) -> Void
    let onRemove: () -> Void
    let onChangeLayer: () -> Void

    @GestureState private var moved: CGSize = .zero
    @GestureState private var growth: CGFloat = 1

    /// Room between the shape and its dashed frame, in screen points.
    private let margin: CGFloat = 10
    /// The dragger and remove button, in screen points.
    private let buttonSize: CGFloat = 40

    var body: some View {
        // Live size and center while a finger is on it.
        var live = shape
        live.size = CGSize(width: shape.size.width * growth, height: shape.size.height * growth)
        let center = CGPoint(x: shape.center.x * scale + moved.width,
                             y: shape.center.y * scale + moved.height)
        let half = CGSize(width: live.size.width * scale / 2 + margin,
                          height: live.size.height * scale / 2 + margin)

        // A shape at the back is drawn under the drawing (PageShapesArtLayer);
        // here it's only something to touch, unless a finger is moving it.
        let isMoving = moved != .zero || growth != 1
        let showsArt = !shape.behind || isMoving

        return ZStack(alignment: .topLeading) {
            Group {
                if showsArt {
                    PageShapeArt(shape: live, scale: scale)
                } else {
                    Color.clear
                        .frame(width: live.size.width * scale, height: live.size.height * scale)
                }
            }
                .contentShape(PageShapeOutline(kind: shape.kind))
                .onTapGesture(perform: onSelect)
                .gesture(moveGesture)
                .position(center)
                .accessibilityElement()
                .accessibilityLabel(shape.kind.name)
                .accessibilityHint(isEditing ? "Drag to move it." : "")

            if isSelected {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.navy900.opacity(0.55),
                                  style: StrokeStyle(lineWidth: 2, dash: [7, 6]))
                    .frame(width: half.width * 2, height: half.height * 2)
                    .position(center)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                dragger
                    .position(onPage(CGPoint(x: center.x + half.width, y: center.y + half.height)))

                removeButton
                    .position(onPage(CGPoint(x: center.x + half.width, y: center.y - half.height)))

                // Under the shape, clear of the dragger; above it when the
                // shape is near the bottom of the page.
                let below = center.y + half.height + 50
                layerButton
                    .position(onPage(CGPoint(
                        x: center.x,
                        y: below + 24 <= pageSize.height * scale ? below : center.y - half.height - 50
                    ), insetX: 95, insetY: 24))
            }
        }
    }

    /// "Send to back" while the shape covers the drawing, "Bring to front"
    /// once it's under it.
    private var layerButton: some View {
        let toBack = !shape.behind
        let pill = Capsule()

        return Button(action: onChangeLayer) {
            HStack(spacing: 8) {
                LayerIcon(shapeOnTop: !toBack)
                Text(toBack ? "Send to back" : "Bring to front")
                    .font(.roundedFixed(16, .bold))
                    .foregroundStyle(Color.navy900)
                    .fixedSize()
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(pill.fill(Color.white))
            .overlay(pill.strokeBorder(Color.navy900, lineWidth: 3))
            .background(pill.fill(Color.navy900).offset(y: 3))
            .contentShape(pill)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(toBack ? "Send \(shape.kind.name.lowercased()) to back" : "Bring \(shape.kind.name.lowercased()) to front")
        .accessibilityHint(toBack ? "Lets you draw over it." : "Puts it on top of your drawing.")
    }

    private var moveGesture: some Gesture {
        // Global space: the shape moves with the finger, so its own space would too.
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .updating($moved) { value, state, _ in
                state = value.translation
            }
            .onChanged { _ in
                if !isSelected { onSelect() }
            }
            .onEnded { value in
                onMove(CGPoint(
                    x: min(max(shape.center.x + value.translation.width / scale, 0), pageSize.width),
                    y: min(max(shape.center.y + value.translation.height / scale, 0), pageSize.height)
                ))
            }
    }

    /// The round handle at the bottom-right corner: drag it out to make the
    /// shape bigger, in to make it smaller.
    private var dragger: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(Color.navy900)
            .frame(width: buttonSize, height: buttonSize)
            .background(Circle().fill(Color.orange500))
            .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 3))
            .frame(width: 56, height: 56)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($growth) { value, state, _ in
                        state = factor(for: value.translation)
                    }
                    .onEnded { value in
                        let k = factor(for: value.translation)
                        onResize(CGSize(width: shape.size.width * k, height: shape.size.height * k))
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Shape size")
            .accessibilityHint("Swipe up or down to make it bigger or smaller.")
            .accessibilityAdjustableAction { direction in
                let k = clampedFactor(direction == .increment ? 1.2 : 1 / 1.2)
                onResize(CGSize(width: shape.size.width * k, height: shape.size.height * k))
            }
    }

    private var removeButton: some View {
        Button(action: onRemove) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(Color.navy900)
                .frame(width: buttonSize, height: buttonSize)
                .background(Circle().fill(Color.white))
                .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 3))
                .frame(width: 56, height: 56)
                .contentShape(Circle())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel("Remove \(shape.kind.name.lowercased())")
    }

    /// How much bigger the shape gets when the dragger moves by `translation`:
    /// the finger's distance along the shape's diagonal, kept to the shape's
    /// proportions.
    private func factor(for translation: CGSize) -> CGFloat {
        let corner = CGPoint(x: shape.size.width * scale / 2, y: shape.size.height * scale / 2)
        let finger = CGPoint(x: corner.x + translation.width, y: corner.y + translation.height)
        let k = (finger.x * corner.x + finger.y * corner.y) / (corner.x * corner.x + corner.y * corner.y)
        return clampedFactor(k)
    }

    private func clampedFactor(_ k: CGFloat) -> CGFloat {
        let smallest = min(shape.size.width, shape.size.height)
        let largest = max(shape.size.width, shape.size.height)
        return min(max(k, PageShape.smallestSide / smallest), PageShape.largestSide / largest)
    }

    /// Keeps a button on the paper, so it can't be cut off at the edge.
    /// Its center stays `insetX` from the sides and `insetY` from the top
    /// and bottom (about half the button, plus a little).
    private func onPage(_ point: CGPoint, insetX: CGFloat? = nil, insetY: CGFloat? = nil) -> CGPoint {
        let insetX = insetX ?? buttonSize / 2 + 4
        let insetY = insetY ?? buttonSize / 2 + 4
        return CGPoint(
            x: min(max(point.x, insetX), pageSize.width * scale - insetX),
            y: min(max(point.y, insetY), pageSize.height * scale - insetY)
        )
    }
}

/// The Send to back / Bring to front icon: a pink square and a blue crayon
/// line, with the line over the square when `shapeOnTop` is false.
private struct LayerIcon: View {
    let shapeOnTop: Bool

    var body: some View {
        ZStack {
            if shapeOnTop { line }
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(hex: 0xFF8FA3))
                .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Color.navy900, lineWidth: 2))
                .frame(width: 16, height: 14)
            if !shapeOnTop { line }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }

    private var line: some View {
        Capsule()
            .fill(Color(hex: 0x3A86FF))
            .frame(width: 24, height: 4)
            .rotationEffect(.degrees(-30))
    }
}

/// "Pick a shape": the shapes the child can add, five across.
struct ShapePicker: View {
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// iPhone: the tool the popup points at. See `Popup.pointingAt`.
    var pointingAt: CGPoint? = nil
    let onClose: () -> Void
    let onPick: (PageShape.Kind) -> Void

    private let columns = Array(repeating: GridItem(.fixed(104), spacing: 16), count: 5)

    var body: some View {
        Popup(
            width: 680,
            padding: EdgeInsets(top: 36, leading: 44, bottom: 40, trailing: 44),
            scale: scale,
            pointingAt: pointingAt,
            onTapOutside: onClose
        ) {
            VStack(spacing: 26) {
                HStack(spacing: 16) {
                    Text("Pick a shape")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(bordered: true, action: onClose)
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(PageShape.Kind.allCases) { kind in
                        ShapeTile(kind: kind) { onPick(kind) }
                    }
                }
            }
        }
    }
}

private struct ShapeTile: View {
    let kind: PageShape.Kind
    let action: () -> Void

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: 24)
        // Fit the shape's starting proportions into a 58-point box.
        let start = kind.startSize
        let k = 58 / max(start.width, start.height)

        Button(action: action) {
            VStack(spacing: 8) {
                PageShapeOutline(kind: kind, inset: 2)
                    .stroke(Color.ink, style: StrokeStyle(lineWidth: 4, lineJoin: .round))
                    .frame(width: start.width * k, height: start.height * k)
                    .frame(width: 58, height: 58)
                Text(kind.name)
                    .font(.rounded(16, .bold))
                    .foregroundStyle(Color.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .padding(.vertical, 14)
            .frame(width: 104)
            .background(tile.fill(Color.surfaceSoft))
            .contentShape(tile)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(kind.name)
    }
}

#Preview(traits: .landscapeLeft) {
    DesignScreen { scale in
        DottedBackground(fill: .deskBackground, dot: .deskDot, spacing: 30, diameter: 2, scale: scale)
    } content: { scale in
        ShapePicker(scale: scale, onClose: {}, onPick: { _ in })
    }
}
