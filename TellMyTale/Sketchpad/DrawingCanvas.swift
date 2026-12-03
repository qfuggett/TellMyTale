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

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput   // kids draw with a finger, not just Apple Pencil
        canvasView.backgroundColor = .clear    // the paper underneath shows through
        canvasView.isOpaque = false
        canvasView.isScrollEnabled = false
        canvasView.bouncesZoom = false
        canvasView.showsVerticalScrollIndicator = false
        canvasView.showsHorizontalScrollIndicator = false
        canvasView.contentInsetAdjustmentBehavior = .never
        canvasView.tool = tool
        applyZoom(to: canvasView)
        return canvasView
    }

    func updateUIView(_ canvasView: PKCanvasView, context: Context) {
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
