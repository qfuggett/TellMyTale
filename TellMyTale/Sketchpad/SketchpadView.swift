//
//  SketchpadView.swift
//  TellMyTale
//
//  The drawing screen: a spiral-bound sheet of paper on a sky-blue desk,
//  with the tool rail on the right. Layout follows Screen specs → 2. Sketchpad,
//  with a Main button added above the paper (the paper is shorter to fit it).
//  The Coloring Book uses it too, with a coloring page on the paper.
//

import PencilKit
import UIKit
import SwiftUI

struct SketchpadView: View {
    /// The drawing tools in the rail. Exactly one is selected at a time.
    enum Tool {
        case text, fill, brush, pencil, eraser, shapes
    }

    /// The Coloring Book page on the paper, or nil for a blank Sketchpad page.
    var coloringPage: ColoringPage? = nil
    /// Returns to the Main Page.
    var onGoToMain: () -> Void = {}

    @State private var canvasView = PKCanvasView()
    /// Words typed on the page with the Text tool.
    @State private var textItems: [TextItem] = []
    /// The words in "Add your words": new ones, or ones already on the page.
    @State private var wordsBeingTyped: TextItem?
    @State private var showingSaved = false
    @State private var selectedTool: Tool = .brush
    @State private var brushColor: Color = .black
    @State private var showingColorWheel = false
    /// "Today I felt…" opens with the Sketchpad when Mood check-in is on.
    @State private var showingMoodPicker = false
    @State private var selectedMood: Emotions = .happy

    // Daily time limit and Bedtime lock.
    @State private var lock: DrawingTimeKeeper.Lock?
    @State private var showingTimeWarning = false
    @State private var hasWarned = false
    @State private var minutesLeft = 2

    /// The story this drawing was saved as, so saving again updates it.
    @State private var savedStoryID: UUID?

    @Environment(StoriesManager.self) private var storiesManager
    @Environment(ParentSettings.self) private var settings
    @Environment(DrawingTimeKeeper.self) private var drawingTime
    @Environment(\.scenePhase) private var scenePhase

    // Layout, in design points. The Main button sits above the paper's
    // top-left corner; the paper fills the rest of the height.
    private static let mainButtonOrigin = CGPoint(x: 22, y: 16)
    private static let paperFrame = CGRect(x: 22, y: 88, width: 1000, height: 710)
    private static let paperShape = HandDrawnShape.points([18, 30, 22, 34], [30, 18, 34, 22])
    private static let paperBorder: CGFloat = 4

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .skyDesk, dot: .skyDeskDot, spacing: 30, diameter: 2, scale: scale)
        } content: { scale in
            ZStack {
                ZStack(alignment: .topLeading) {
                    // 1. Paper, drawn at design size and scaled.
                    ZStack(alignment: .topLeading) {
                        paper.place(x: Self.paperFrame.minX, y: Self.paperFrame.minY)
                    }
                    .designScaled(scale)

                    // 2. The coloring page's white shapes and lines, under the coloring.
                    if let coloringPage {
                        onPage(scale: scale) {
                            ColoringPageArt(page: coloringPage, scale: scale)
                        }
                        .allowsHitTesting(false)
                    }

                    // 3. The drawing canvas sits on the paper's inner box. It isn't
                    //    scaled like the rest so strokes stay sharp; it zooms instead.
                    drawingCanvas(scale: scale)

                    // 4. The coloring page's lines again, so paint never hides
                    //    them, then the child's words.
                    if let coloringPage {
                        onPage(scale: scale) {
                            ColoringPageInk(page: coloringPage, scale: scale)
                        }
                        .allowsHitTesting(false)
                    }

                    onPage(scale: scale) {
                        PageWordsLayer(
                            items: $textItems,
                            isEditing: selectedTool == .text,
                            pageSize: Self.pageSize,
                            scale: scale
                        ) { point in
                            setTextEntry(TextItem(text: "", center: point, color: brushColor.resolve(in: EnvironmentValues())))
                        } onEdit: { words in
                            setTextEntry(words)
                        }
                    }

                    // 5. Spiral, tape and the controls sit on top of the drawing.
                    ZStack(alignment: .topLeading) {
                        decorations

                        PillButton(title: "Main", icon: .home, action: onGoToMain)
                            .accessibilityLabel("Main page")
                            .place(x: Self.mainButtonOrigin.x, y: Self.mainButtonOrigin.y)

                        if showingSaved {
                            SavedBadge()
                                .place(x: Self.paperFrame.midX - SavedBadge.width / 2, y: Self.mainButtonOrigin.y)
                                .transition(.opacity)
                        }

                        toolRail
                            .frame(width: 120, height: Design.screenSize.height)
                            .place(x: 1040, y: 0)
                    }
                    .designScaled(scale)
                }

                // 6. Popups cover the whole display, not just the design area.
                if let words = wordsBeingTyped {
                    TextEntryPopup(
                        text: words.text,
                        canRemove: textItems.contains { $0.id == words.id },
                        scale: scale
                    ) {
                        setTextEntry(nil)
                    } onDone: { text in
                        finishTyping(words, text: text)
                    }
                    .transition(.opacity)
                }

                if showingMoodPicker {
                    MoodPicker(mood: selectedMood, scale: scale) {
                        setMoodPicker(shown: false)
                    } onConfirm: { mood in
                        selectedMood = mood
                        setMoodPicker(shown: false)
                    }
                    .transition(.opacity)
                }

                if showingTimeWarning {
                    TimeWarningPopup(minutesLeft: minutesLeft, scale: scale) {
                        withAnimation(.easeOut(duration: 0.2)) { showingTimeWarning = false }
                    }
                    .transition(.opacity)
                }

                // Time's up or bedtime: a grown-up unlocks 15 more minutes.
                if let lock {
                    PasswordGate(purpose: lock == .bedtime ? .bedtime : .timeUp, scale: scale) {
                        onGoToMain()
                    } onSuccess: {
                        unlockDrawing()
                    }
                    .transition(.opacity)
                }
            }
            .sheet(isPresented: $showingColorWheel) {
                BrushColorWheel(color: $brushColor, onDone: { showingColorWheel = false })
                    .presentationDetents([.medium])
            }
        }
        .onAppear(perform: startDrawing)
        .task(id: scenePhase) {
            await countDrawingTime()
        }
    }

    // MARK: - Drawing time

    private func startDrawing() {
        if let reason = drawingTime.lock(settings) {
            lock = reason
        } else if settings.moodCheckInOn {
            showingMoodPicker = true
        }
    }

    /// Counts drawing time once a second while the app is in front.
    private func countDrawingTime() async {
        guard scenePhase == .active else { return }
        var last = Date.now
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            let now = Date.now
            // Capped, so time spent asleep or in the background isn't counted.
            tick(seconds: min(now.timeIntervalSince(last), 2), now: now)
            last = now
        }
    }

    private func tick(seconds: TimeInterval, now: Date) {
        guard lock == nil else { return }
        drawingTime.addDrawingTime(seconds, now: now)

        if let reason = drawingTime.lock(settings, now: now) {
            saveDrawing()
            withAnimation(.easeOut(duration: 0.2)) {
                showingTimeWarning = false
                showingMoodPicker = false
                wordsBeingTyped = nil
                lock = reason
            }
        } else if !hasWarned, !showingMoodPicker,
                  let left = drawingTime.secondsLeft(settings, now: now),
                  left <= DrawingTimeKeeper.warningLead {
            hasWarned = true
            minutesLeft = max(1, Int((left / 60).rounded(.up)))
            withAnimation(.easeOut(duration: 0.2)) { showingTimeWarning = true }
        }
    }

    private func unlockDrawing() {
        drawingTime.grantExtraTime()
        hasWarned = false
        withAnimation(.easeOut(duration: 0.2)) {
            lock = nil
            // Locked before anything was drawn: start with the mood check-in.
            if isPageEmpty && settings.moodCheckInOn {
                showingMoodPicker = true
            }
        }
    }

    // MARK: - Saving

    /// Nothing drawn or typed yet.
    private var isPageEmpty: Bool {
        canvasView.drawing.strokes.isEmpty && textItems.isEmpty
    }

    /// Saves the drawing as a story, or updates the story it was saved as.
    /// Returns false when there's nothing to save.
    @discardableResult
    private func saveDrawing() -> Bool {
        guard !isPageEmpty else { return false }
        let png = captureDrawingImageData()
        let drawing = canvasView.drawing.dataRepresentation()

        if let savedStoryID,
           var story = storiesManager.stories.first(where: { $0.id == savedStoryID }) {
            story.artImage = png
            story.mood = selectedMood
            story.drawing = drawing
            story.textItems = textItems
            storiesManager.update(story)
        } else {
            var story = Story(
                story_id: UUID().uuidString,
                type: coloringPage?.storyType ?? .sketch,
                artImage: png,
                title: coloringPage?.storyTitle ?? "My Sketch",
                mood: selectedMood
            )
            story.drawing = drawing
            story.textItems = textItems
            story.date = .now
            storiesManager.add(story)
            savedStoryID = story.id
        }
        return true
    }

    /// The Save button: saves, then says so for a moment.
    private func saveAndConfirm() {
        guard saveDrawing() else { return }
        AccessibilityNotification.Announcement("Saved to My Stories").post()
        withAnimation(.easeOut(duration: 0.2)) { showingSaved = true }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.easeOut(duration: 0.3)) { showingSaved = false }
        }
    }

    // MARK: - Words

    private func setTextEntry(_ words: TextItem?) {
        withAnimation(.easeOut(duration: 0.2)) {
            wordsBeingTyped = words
        }
    }

    /// Adds, changes or (when empty) removes the words that were being typed.
    private func finishTyping(_ words: TextItem, text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = textItems.firstIndex(where: { $0.id == words.id }) {
            if text.isEmpty {
                textItems.remove(at: index)
            } else {
                textItems[index].text = text
            }
        } else if !text.isEmpty {
            var added = words
            added.text = text
            textItems.append(added)
        }
        setTextEntry(nil)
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

    /// The paper's inner box, where the drawing goes. The drawing, words and
    /// coloring page are all measured in its points.
    private static var pageSize: CGSize {
        paperFrame.insetBy(dx: paperBorder, dy: paperBorder).size
    }

    private func drawingCanvas(scale: CGFloat) -> some View {
        onPage(scale: scale) {
            DrawingCanvas(canvasView: canvasView, tool: pencilKitTool, zoom: scale)
        }
        .accessibilityLabel("Drawing paper")
    }

    /// Puts `content` on the paper's inner box, clipped to its corners. It
    /// isn't scaled like the rest so it stays sharp; it's drawn at `scale`.
    private func onPage(scale: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        // The paper's inner box: its corner radii shrink by the border width.
        let inner = Self.paperFrame.insetBy(dx: Self.paperBorder, dy: Self.paperBorder)
        let innerShape = HandDrawnShape.points(
            [14, 26, 18, 30].map { $0 * scale },
            [26, 14, 30, 18].map { $0 * scale }
        )

        return content()
            .frame(width: inner.width * scale, height: inner.height * scale, alignment: .topLeading)
            .clipShape(innerShape)
            .offset(x: inner.minX * scale, y: inner.minY * scale)
    }

    private var pencilKitTool: any PKTool {
        switch selectedTool {
        case .eraser:
            PKEraserTool(.bitmap, width: 30)
        case .pencil:
            PKInkingTool(.pencil, color: .black, width: 4)
        case .brush, .text, .fill, .shapes:
            PKInkingTool(.pen, color: UIColor(brushColor), width: 8)
        }
    }

    // MARK: - Decorations

    private var decorations: some View {
        let paper = Self.paperFrame

        return ZStack(alignment: .topLeading) {
            // The spiral art has 14 coils for a 776-tall page; 13 fit this one.
            // Nudged down 10 pt so the 14th is fully clipped and the rest sit
            // roughly centered on the paper's edge.
            Image(.spiralBinding)
                .resizable()
                .frame(width: 70, height: 776)
                .offset(y: 10)
                .frame(width: 70, height: paper.height, alignment: .top)
                .clipped()
                .place(x: 4, y: paper.minY)

            // Washi tape: orange over the top edge, sky blue over the right edge.
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.orange500.opacity(0.6))
                .frame(width: 120, height: 32)
                .rotationEffect(.degrees(6))
                .place(x: paper.maxX - 70 - 120, y: paper.minY - 16)

            RoundedRectangle(cornerRadius: 3)
                .fill(Color.sky300.opacity(0.75))
                .frame(width: 100, height: 30)
                .rotationEffect(.degrees(-58))
                .place(x: paper.maxX + 22 - 100, y: paper.maxY - 60 - 30)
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
                // Fill and Shapes are built in their own stories; until then
                // they don't take the selection away from the brush.
                ToolButton(
                    title: "Text",
                    shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: -3,
                    look: look(for: .text)
                ) {
                    TextToolIcon(size: 38)
                } action: {
                    selectedTool = .text
                }

                ToolButton(
                    title: "Fill",
                    shape: .percent([52, 48, 54, 46], [46, 54, 48, 52]), tilt: 3,
                    look: look(for: .fill)
                ) {
                    icon(.toolFill, size: 38)
                } action: {}

                ToolButton(
                    title: "Brush",
                    shape: .percent([46, 54, 50, 50], [52, 48, 54, 46]), tilt: -2,
                    look: look(for: .brush)
                ) {
                    icon(.toolBrush, size: 38)
                } action: {
                    selectedTool = .brush
                    showingColorWheel = true
                }

                ToolButton(
                    title: "Pencil",
                    shape: .percent([50, 46, 54, 50], [48, 54, 46, 52]), tilt: 2,
                    look: look(for: .pencil)
                ) {
                    Image(systemName: "pencil")
                        .resizable()
                        .frame(width: 34, height: 34)
                        .foregroundStyle(Color.navy900)
                } action: {
                    selectedTool = .pencil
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
            }

            ToolButton(
                title: "Moods", size: 70,
                shape: .percent([50, 46, 52, 48], [46, 52, 48, 54]), tilt: -3,
                look: .moods
            ) {
                icon(.moodsButtonFace, size: 50)
            } action: {
                setMoodPicker(shown: true)
            }

            // Saves to My Stories. Saving again updates the same story.
            ToolButton(
                title: "Save",
                shape: .percent([48, 52, 52, 48], [54, 48, 52, 46]), tilt: 3,
                look: .action
            ) {
                icon(.toolSave, size: 38)
            } action: {
                saveAndConfirm()
            }
        }
    }

    private func setMoodPicker(shown: Bool) {
        withAnimation(.easeOut(duration: 0.2)) {
            showingMoodPicker = shown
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
    
    /// The whole page as a PNG for My Stories: paper, coloring page, drawing
    /// and words.
    private func captureDrawingImageData(scale: CGFloat = 2.0) -> Data? {
        let size = Self.pageSize
        var drawing = UIImage()
        // Light mode, so PencilKit doesn't flip dark ink to light.
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            drawing = canvasView.drawing.image(from: CGRect(origin: .zero, size: size), scale: scale)
        }

        let picture = ZStack(alignment: .topLeading) {
            Color.paper
            if let coloringPage {
                ColoringPageArt(page: coloringPage, scale: 1)
            }
            Image(uiImage: drawing)
                .resizable()
                .frame(width: size.width, height: size.height)
            if let coloringPage {
                ColoringPageInk(page: coloringPage, scale: 1)
            }
            PageWordsLayer(items: .constant(textItems), isEditing: false, pageSize: size, scale: 1)
        }
        // Top-left, like the page on screen: the coloring page is taller
        // than the paper and would otherwise be centered.
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: picture)
        renderer.scale = scale
        return renderer.uiImage?.pngData()
    }
}

/// "Saved!" for a moment after the Save button, above the paper.
private struct SavedBadge: View {
    static let width: CGFloat = 270

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Color.orange500)
            Text("Saved to My Stories")
                .font(.buttonMedium)
                .foregroundStyle(Color.navy900)
        }
        .frame(width: Self.width, height: 54)
        .background(Capsule().fill(Color.white))
        .overlay(Capsule().strokeBorder(Color.navy900, lineWidth: 4))
        .background(Capsule().fill(Color.navy900).offset(y: 4))
        .accessibilityHidden(true)
        .allowsHitTesting(false)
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

private struct BrushColorWheel: View {
    @Binding var color: Color
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("Brush Color")
                .font(.appTitle)
                .foregroundStyle(Color.navy900)

            // Embedded system color picker (supports Grid/Spectrum/Sliders tabs)
            EmbeddedColorPicker(color: $color)
                .frame(height: 360)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.navy900, lineWidth: 2)
                )

            Button("Done", action: onDone)
                .font(.buttonMedium)
                .foregroundStyle(.white)
                .frame(width: 140, height: 44)
                .background(Capsule().fill(Color.orange500))
                .overlay(Capsule().stroke(Color.navy900, lineWidth: 3))
                .hardShadow(.orange700, y: 3)
        }
        .padding(20)
        .frame(maxWidth: 620)
    }
}

private struct EmbeddedColorPicker: UIViewControllerRepresentable {
    @Binding var color: Color

    func makeUIViewController(context: Context) -> UIColorPickerViewController {
        let vc = UIColorPickerViewController()
        vc.supportsAlpha = true
        vc.selectedColor = UIColor(color)
        vc.delegate = context.coordinator
        return vc
    }

    func updateUIViewController(_ uiViewController: UIColorPickerViewController, context: Context) {
        let uiColor = UIColor(color)
        if uiViewController.selectedColor != uiColor {
            uiViewController.selectedColor = uiColor
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    class Coordinator: NSObject, UIColorPickerViewControllerDelegate {
        var parent: EmbeddedColorPicker

        init(parent: EmbeddedColorPicker) {
            self.parent = parent
        }

        func colorPickerViewControllerDidSelectColor(_ viewController: UIColorPickerViewController) {
            parent.color = Color(viewController.selectedColor)
        }

        func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
            parent.color = Color(viewController.selectedColor)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    SketchpadView()
        .environment(StoriesManager())
        .environment(ParentSettings())
        .environment(DrawingTimeKeeper())
}
