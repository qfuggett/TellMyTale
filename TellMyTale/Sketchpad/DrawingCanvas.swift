//
//  DrawingCanvas.swift
//  TellMyTale
//
//  SwiftUI wrapper around PencilKit's PKCanvasView.
//

import PencilKit
import SwiftUI

struct DrawingCanvas: UIViewRepresentable {
    /// Owned by the screen so it can undo, redo and (later) save the drawing.
    let canvasView: PKCanvasView
    let tool: any PKTool
    /// Design scale of the screen. The canvas zooms by this much so the drawing
    /// is always stored in page points (992 × 768) on every iPad size.
    let zoom: CGFloat
    /// Called after every stroke is added, erased, undone or redone.
    var onDrawingChange: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChange: onDrawingChange)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onDrawingChange: () -> Void

        init(onDrawingChange: @escaping () -> Void) {
            self.onDrawingChange = onDrawingChange
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChange()
        }
    }

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput   // kids draw with a finger, not just Apple Pencil
        canvasView.backgroundColor = .clear    // the paper underneath shows through
        canvasView.isOpaque = false
        // PencilKit flips dark ink to light in Dark Mode. The paper stays
        // light in both modes, so the ink must stay the color it was drawn in.
        canvasView.overrideUserInterfaceStyle = .light
        canvasView.isScrollEnabled = false
        canvasView.bouncesZoom = false
        canvasView.showsVerticalScrollIndicator = false
        canvasView.showsHorizontalScrollIndicator = false
        canvasView.contentInsetAdjustmentBehavior = .never
        canvasView.tool = tool
        canvasView.delegate = context.coordinator
        applyZoom(to: canvasView)
        return canvasView
    }

    func updateUIView(_ canvasView: PKCanvasView, context: Context) {
        context.coordinator.onDrawingChange = onDrawingChange
        canvasView.tool = tool
        applyZoom(to: canvasView)
    }

    private func applyZoom(to canvasView: PKCanvasView) {
        guard zoom > 0, canvasView.zoomScale != zoom else { return }
        canvasView.minimumZoomScale = zoom
        canvasView.maximumZoomScale = zoom
        canvasView.zoomScale = zoom
    }
}
