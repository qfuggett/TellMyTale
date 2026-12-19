//
//  DrawingCanvas.swift
//  TellMyTale
//
//  SwiftUI wrapper around PencilKit's PKCanvasView.
//

import PencilKit
import SwiftUI

/// The canvas the child draws on. It always covers the whole page: after
/// the screen changes size (turning the device, or opening in portrait and
/// turning to landscape) PencilKit can keep the drawable area it had at the
/// old size, leaving only part of the page drawable. Every layout puts the
/// drawable area back to the full page.
final class PageCanvasView: PKCanvasView {
    /// The page, in page points (the drawing's own coordinates).
    var pageSize = CGSize(width: 992, height: 702)

    override func layoutSubviews() {
        super.layoutSubviews()
        fitToPage()
    }

    /// The drawable area is the page at the current zoom, from the top-left.
    func fitToPage() {
        let size = CGSize(width: pageSize.width * zoomScale, height: pageSize.height * zoomScale)
        if contentSize != size { contentSize = size }
        if contentOffset != .zero { contentOffset = .zero }
    }
}

/// Holds the canvas and scales it to fill the space it's given.
///
/// PencilKit draws the ink in tiles and rebuilds them whenever the canvas
/// changes size or zoom. On iPhone Duo, folding or unfolding the phone does
/// both at once, and PencilKit sometimes leaves a rebuilt tile empty: that
/// part of the drawing stays missing (though it's still in the drawing) and
/// new strokes there don't show either. So PencilKit's own size and zoom
/// stay the same when the screen changes size, and the canvas is scaled to
/// fit instead. They change only the first time the page is shown bigger
/// than before, so the ink is drawn sharp rather than scaled up.
final class PageCanvasHost: UIView {
    let canvas: PKCanvasView
    /// The page, in page points.
    var pageSize: CGSize {
        didSet { if pageSize != oldValue { setNeedsLayout() } }
    }
    /// Screen points per page point.
    var zoom: CGFloat = 0 {
        didSet { if zoom != oldValue { setNeedsLayout() } }
    }

    init(canvas: PKCanvasView, pageSize: CGSize) {
        self.canvas = canvas
        self.pageSize = pageSize
        super.init(frame: .zero)
        addSubview(canvas)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Waits for a size change to settle before PencilKit draws sharper.
    private var sharpen: Task<Void, Never>?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard zoom > 0, pageSize.width > 0, pageSize.height > 0 else { return }
        if canvas.bounds.size != pageArea(at: canvas.zoomScale) {
            drawPage(at: zoom)
        } else if zoom > canvas.zoomScale * 1.001 {
            // Not while the screen is still changing size (PencilKit loses
            // tiles that way): scale up for now, then draw sharp.
            sharpen?.cancel()
            sharpen = Task { [weak self] in
                try? await Task.sleep(for: .milliseconds(500))
                guard let self, !Task.isCancelled, self.zoom > self.canvas.zoomScale * 1.001 else { return }
                self.drawPage(at: self.zoom)
                self.setNeedsLayout()
            }
        }
        // Scale the canvas from PencilKit's zoom to this one, pinned top-left.
        let fit = zoom / canvas.zoomScale
        canvas.transform = CGAffineTransform(scaleX: fit, y: fit)
        canvas.center = CGPoint(x: pageSize.width * zoom / 2, y: pageSize.height * zoom / 2)
    }

    /// Has PencilKit draw the whole page at `zoom` canvas points per page point.
    private func drawPage(at zoom: CGFloat) {
        canvas.transform = .identity
        canvas.minimumZoomScale = zoom
        canvas.maximumZoomScale = zoom
        canvas.zoomScale = zoom
        canvas.bounds = CGRect(origin: .zero, size: pageArea(at: zoom))
        // PencilKit only takes strokes inside its content area. Left alone, that
        // area shrinks with the zoom, so below 1× (every iPhone, smaller iPads)
        // only the page's top-left corner could be drawn on. Make it the whole page.
        if let page = canvas as? PageCanvasView {
            page.pageSize = pageSize
            page.fitToPage()
        } else {
            canvas.contentSize = pageArea(at: zoom)
            canvas.contentOffset = .zero
        }
    }

    private func pageArea(at zoom: CGFloat) -> CGSize {
        CGSize(width: pageSize.width * zoom, height: pageSize.height * zoom)
    }
}

/// Follows one finger on the canvas without getting in PencilKit's way, so
/// an Eraser swipe can also clear fill color (which isn't part of the
/// PencilKit drawing).
final class TouchTrail: UIGestureRecognizer {
    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .began
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .changed
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .ended
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .cancelled
    }
}

struct DrawingCanvas: UIViewRepresentable {
    /// Owned by the screen so it can undo, redo and (later) save the drawing.
    let canvasView: PKCanvasView
    let tool: any PKTool
    /// The page in page points (992 × 702). The child can draw on all of it.
    let pageSize: CGSize
    /// Screen points per page point. The canvas zooms by this much so the
    /// drawing is always stored in page points on every iPad and iPhone.
    let zoom: CGFloat
    /// True while the Eraser is in hand: its swipes are reported to
    /// `onEraseSwipe` too, to clear fill color.
    var isErasing = false
    /// An Eraser swipe so far, in page points, and whether the finger has
    /// lifted (the swipe is finished).
    var onEraseSwipe: ([CGPoint], Bool) -> Void = { _, _ in }
    /// Called after every stroke is added, erased, undone or redone.
    var onDrawingChange: () -> Void = {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChange: onDrawingChange, onEraseSwipe: onEraseSwipe)
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate, UIGestureRecognizerDelegate {
        var onDrawingChange: () -> Void
        var onEraseSwipe: ([CGPoint], Bool) -> Void
        let trail = TouchTrail()
        private var points: [CGPoint] = []

        init(onDrawingChange: @escaping () -> Void, onEraseSwipe: @escaping ([CGPoint], Bool) -> Void) {
            self.onDrawingChange = onDrawingChange
            self.onEraseSwipe = onEraseSwipe
            super.init()
            trail.addTarget(self, action: #selector(follow(_:)))
            trail.delegate = self
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChange()
        }

        @objc private func follow(_ trail: TouchTrail) {
            guard let canvas = trail.view as? PKCanvasView, canvas.zoomScale > 0 else { return }
            // The canvas never scrolls, so its own points over its zoom are page points.
            let location = trail.location(in: canvas)
            let point = CGPoint(x: location.x / canvas.zoomScale, y: location.y / canvas.zoomScale)
            switch trail.state {
            case .began:
                points = [point]
                onEraseSwipe(points, false)
            case .changed:
                points.append(point)
                onEraseSwipe(points, false)
            case .ended:
                points.append(point)
                onEraseSwipe(points, true)
                points = []
            case .cancelled, .failed:
                onEraseSwipe([], true)
                points = []
            default:
                break
            }
        }

        // Alongside PencilKit's own drawing, never instead of it.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }

    func makeUIView(context: Context) -> PageCanvasHost {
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
        canvasView.addGestureRecognizer(context.coordinator.trail)
        context.coordinator.trail.isEnabled = isErasing
        let host = PageCanvasHost(canvas: canvasView, pageSize: pageSize)
        host.zoom = zoom
        return host
    }

    func updateUIView(_ host: PageCanvasHost, context: Context) {
        context.coordinator.onDrawingChange = onDrawingChange
        context.coordinator.onEraseSwipe = onEraseSwipe
        context.coordinator.trail.isEnabled = isErasing
        canvasView.tool = tool
        host.pageSize = pageSize
        host.zoom = zoom
    }
}
