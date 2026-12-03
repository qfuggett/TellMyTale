//
//  SketchpadView.swift
//  TellMyTale
//
//  The drawing screen: a spiral-bound sheet of paper on a sky-blue desk,
//  with the tool rail on the right. Layout follows Screen specs → 2. Sketchpad.
//

import PencilKit
import SwiftUI

struct SketchpadView: View {
    /// The drawing tools in the rail. Exactly one is selected at a time.
    enum Tool {
        case text, colors, brush, eraser, shapes
    }

    @State private var canvasView = PKCanvasView()
    @State private var selectedTool: Tool = .brush

    // Paper sheet, in design points.
    private static let paperFrame = CGRect(x: 22, y: 22, width: 1000, height: 776)
    private static let paperShape = HandDrawnShape.points([18, 30, 22, 34], [30, 18, 34, 22])
    private static let paperBorder: CGFloat = 4

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .skyDesk, dot: .skyDeskDot, spacing: 30, diameter: 2, scale: scale)
        } content: { scale in
            ZStack(alignment: .topLeading) {
                // 1. Paper, drawn at design size and scaled.
                ZStack(alignment: .topLeading) {
                    paper.place(x: Self.paperFrame.minX, y: Self.paperFrame.minY)
                }
                .designScaled(scale)

                // 2. The drawing canvas sits on the paper's inner box. It isn't
                //    scaled like the rest so strokes stay sharp; it zooms instead.
                drawingCanvas(scale: scale)

                // 3. Spiral, tape and the tool rail sit on top of the drawing.
                ZStack(alignment: .topLeading) {
                    decorations
                    toolRail
                        .frame(width: 120, height: Design.screenSize.height)
                        .place(x: 1040, y: 0)
                }
                .designScaled(scale)
            }
        }
    }

    // MARK: - Paper

    private var paper: some View {
        let shape = Self.paperShape
        return shape
            .fill(Color.paper)
            .overlay(shape.strokeBorder(Color.navy900, lineWidth: Self.paperBorder))
            .frame(width: Self.paperFrame.width, height: Self.paperFrame.height)
            .background(shape.fill(Color.navy900.opacity(0.22)).offset(x: 8, y: 10))
            .accessibilityHidden(true)
    }

    private func drawingCanvas(scale: CGFloat) -> some View {
        // The paper's inner 992 × 768 box: its corner radii shrink by the border width.
        let inner = Self.paperFrame.insetBy(dx: Self.paperBorder, dy: Self.paperBorder)
        let innerShape = HandDrawnShape.points(
            [14, 26, 18, 30].map { $0 * scale },
            [26, 14, 30, 18].map { $0 * scale }
        )

        return DrawingCanvas(canvasView: canvasView, tool: pencilKitTool, zoom: scale)
            .frame(width: inner.width * scale, height: inner.height * scale)
            .clipShape(innerShape)
            .offset(x: inner.minX * scale, y: inner.minY * scale)
            .accessibilityLabel("Drawing paper")
    }

    private var pencilKitTool: any PKTool {
        switch selectedTool {
        case .eraser:
            PKEraserTool(.bitmap, width: 30)
        case .brush, .text, .colors, .shapes:
            PKInkingTool(.pen, color: .black, width: 8)
        }
    }

    // MARK: - Decorations

    private var decorations: some View {
        ZStack(alignment: .topLeading) {
            Image(.spiralBinding)
                .resizable()
                .frame(width: 70, height: 776)
                .place(x: 4, y: 22)

            // Washi tape: orange at the top right, sky blue on the right edge.
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.orange500.opacity(0.6))
                .frame(width: 120, height: 32)
                .rotationEffect(.degrees(6))
                .place(x: 832, y: 6)

            RoundedRectangle(cornerRadius: 3)
                .fill(Color.sky300.opacity(0.75))
                .frame(width: 100, height: 30)
                .rotationEffect(.degrees(-58))
                .place(x: 944, y: 708)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: - Tool rail

    private var toolRail: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                ToolButton(
                    title: "Undo", showsTitle: false, size: 54,
                    shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: -4
                ) {
                    icon(.undo, size: 30)
                } action: {
                    canvasView.undoManager?.undo()
                }

                ToolButton(
                    title: "Redo", showsTitle: false, size: 54,
                    shape: .percent([52, 48, 54, 46], [46, 54, 48, 52]), tilt: 4
                ) {
                    icon(.redo, size: 30)
                } action: {
                    canvasView.undoManager?.redo()
                }
            }

            VStack(spacing: 7) {
                // Text, Colors and Shapes are built in their own stories; until
                // then they don't take the selection away from the brush.
                ToolButton(
                    title: "Text",
                    shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: -3,
                    look: look(for: .text)
                ) {
                    TextToolIcon(size: 38)
                } action: {}

                ToolButton(
                    title: "Colors",
                    shape: .percent([52, 48, 54, 46], [46, 54, 48, 52]), tilt: 3,
                    look: look(for: .colors)
                ) {
                    icon(.toolColors, size: 40)
                } action: {}

                ToolButton(
                    title: "Brush",
                    shape: .percent([46, 54, 50, 50], [52, 48, 54, 46]), tilt: -2,
                    look: look(for: .brush)
                ) {
                    icon(.toolBrush, size: 38)
                } action: {
                    selectedTool = .brush
                }

                ToolButton(
                    title: "Eraser",
                    shape: .percent([50, 46, 54, 50], [48, 54, 46, 52]), tilt: 4,
                    look: look(for: .eraser)
                ) {
                    icon(.toolEraser, size: 38)
                } action: {
                    selectedTool = .eraser
                }

                ToolButton(
                    title: "Shapes",
                    shape: .percent([54, 46, 48, 52], [50, 52, 48, 50]), tilt: -4,
                    look: look(for: .shapes)
                ) {
                    icon(.toolShapes, size: 38)
                } action: {}

                // Saving is its own story.
                ToolButton(
                    title: "Save",
                    shape: .percent([48, 52, 52, 48], [54, 48, 52, 46]), tilt: 3,
                    look: .action
                ) {
                    icon(.toolSave, size: 38)
                } action: {}
            }

            // Reopening the "Today I felt…" popup is its own story.
            ToolButton(
                title: "Moods", size: 70,
                shape: .percent([50, 46, 52, 48], [46, 52, 48, 54]), tilt: -3,
                look: .moods
            ) {
                icon(.moodsButtonFace, size: 50)
            } action: {}
        }
    }

    private func look(for tool: Tool) -> ToolButtonLook {
        selectedTool == tool ? .selected : .plain
    }

    private func icon(_ art: ImageResource, size: CGFloat) -> some View {
        Image(art)
            .resizable()
            .frame(width: size, height: size)
    }
}

/// The Text tool's speech bubble with "Aa" inside. The brand SVG draws "Aa" as
/// SVG text, which asset catalogs can't render, so the letters are drawn here.
private struct TextToolIcon: View {
    let size: CGFloat

    var body: some View {
        // The SVG is drawn on a 40 × 40 grid; "Aa" is 12 pt bold, centered at x 20,
        // baseline y 23.
        let k = size / 40
        ZStack {
            Image(.toolTextBubble)
                .resizable()
            Text("Aa")
                .font(.rounded(12 * k, .bold))
                .foregroundStyle(Color.navy900)
                .offset(y: -1.5 * k)
        }
        .frame(width: size, height: size)
    }
}

#Preview(traits: .landscapeLeft) {
    SketchpadView()
}
