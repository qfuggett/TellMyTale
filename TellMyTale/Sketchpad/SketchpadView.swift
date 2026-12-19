//
//  SketchpadView.swift
//  TellMyTale
//
//  The drawing screen: a spiral-bound sheet of paper on a sky-blue desk,
//  with the tool rail on the right. In Dark Mode the desk turns navy and the
//  tools change with it; the paper and coloring page stay as they are.
//  Layout follows Screen specs → 2. Sketchpad,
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
    /// A saved story to keep working on, or nil for a new drawing. Saving
    /// updates this story instead of adding another.
    var editing: Story? = nil
    /// Returns to the Main Page (or, when editing, to the story).
    var onGoToMain: () -> Void = {}

    @State private var canvasView: PKCanvasView = PageCanvasView()
    /// Words typed on the page with the Text tool.
    @State private var textItems: [TextItem] = []
    /// The words in "Add your words": new ones, or ones already on the page.
    @State private var wordsBeingTyped: TextItem?
    /// The color and size picked for the last words, used for the next ones.
    @State private var wordsColor = Color.navy900.resolve(in: EnvironmentValues())
    @State private var wordsSize: TextSize = .medium
    @State private var showingSaved = false
    @State private var selectedTool: Tool = .brush
    @State private var brushColor: Color = .black
    @State private var pencilColor: Color = .black
    /// How thick each drawing tool draws. Each tool keeps its own size.
    @State private var brushSize: StrokeSize = .medium
    @State private var pencilSize: StrokeSize = .medium
    @State private var eraserSize: StrokeSize = .medium
    /// The Fill tool's color, shown in its icon.
    @State private var fillColor = Color(hex: 0x3A86FF)
    /// The color popup, open for `.brush`, `.pencil` or `.fill`.
    @State private var colorPopupTool: Tool?
    @State private var showingShapePicker = false
    /// Fill tool taps on the page, and the shapes on it.
    @State private var fills: [PageFill] = []
    /// The Eraser swipe under the child's finger, clearing fill color as it
    /// goes (page points). Saved into `fills` when the finger lifts.
    @State private var liveErase: [CGPoint] = []
    @State private var shapes: [PageShape] = []
    /// The shape showing its dragger.
    @State private var selectedShapeID: UUID?
    /// The coloring page's closed areas, for the Fill tool. Found when it opens.
    @State private var regions: PageRegions?
    /// The coloring page's lines as a picture, drawn once, for finding areas.
    @State private var coloringLineArt: CGImage?
    /// Goes up with every stroke change; `regionsVersion` says which one
    /// `regions` was found for.
    @State private var drawingVersion = 0
    @State private var regionsVersion = -1
    /// "Today I felt…" opens with the Sketchpad when Mood check-in is on.
    @State private var showingMoodPicker = false
    @State private var selectedMoods: [Emotions] = [.happy]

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
    @PhoneLayout private var isPhone
    /// The screen's size and safe area, for the cover layout. See `isCoverLayout`.
    @State private var screen = ScreenSpace()

    /// The iPhone Duo closed: an iPhone layout on a much squarer screen than
    /// any iPhone's. The paper fills the height, with a rail standing beside
    /// it on each side. (The open Duo uses the iPad layout.)
    private var isCoverLayout: Bool {
        let whole = screen.wholeSize
        return isPhone && whole.width < whole.height * Self.coverMaxAspect
    }

    // Layout, in design points. iPad: the Main button sits above the paper's
    // top-left corner; the paper fills the rest of the height. iPhone (page 3
    // of the iPhone design): a tool rail on each side and the paper between.
    // iPhone Duo closed: the same, with the paper as tall as the screen.
    private static let mainButtonOrigin = CGPoint(x: 22, y: 16)
    private var paperFrame: CGRect {
        if isCoverLayout { return coverLayout.paper }
        return isPhone
            ? CGRect(x: 239, y: 20, width: 784, height: 557)
            : CGRect(x: 22, y: 88, width: 1000, height: 710)
    }
    private static let paperShape = HandDrawnShape.points([18, 30, 22, 34], [30, 18, 34, 22])
    private static let paperBorder: CGFloat = 4

    var body: some View {
        DesignScreen(designSize: isCoverLayout ? Self.coverScreenSize : nil) { scale in
            DottedBackground(fill: .deskBackground, dot: .deskDot, spacing: 30, diameter: 2, scale: scale)
        } content: { scale in
            // Screen points per page point, for everything drawn on the page.
            let zoom = scale * pageFactor
            ZStack {
                ZStack(alignment: .topLeading) {
                    // 1. Paper, drawn at design size and scaled.
                    ZStack(alignment: .topLeading) {
                        paper.place(x: paperFrame.minX, y: paperFrame.minY)
                    }
                    .designScaled(scale)

                    // 2. The coloring page's white shapes and lines, under the coloring.
                    if let coloringPage {
                        onPage(scale: scale) {
                            ColoringPageArt(page: coloringPage, scale: zoom)
                        }
                        .allowsHitTesting(false)
                    }

                    // 2b. Fill tool color, under the drawing so crayon stays on top.
                    onPage(scale: scale) {
                        PageFillLayer(
                            fills: fills,
                            regions: regions,
                            pageSize: Self.pageSize,
                            scale: zoom,
                            liveErase: liveErase,
                            liveEraseWidth: eraserSize.width(for: .eraser)
                        )
                    }
                    .allowsHitTesting(false)

                    // 2c. Shapes sent to the back, under the drawing so the child
                    //     can draw over them.
                    onPage(scale: scale) {
                        PageShapesArtLayer(shapes: shapes.filter(\.behind), pageSize: Self.pageSize, scale: zoom)
                    }
                    .allowsHitTesting(false)

                    // 3. The drawing canvas sits on the paper's inner box. It isn't
                    //    scaled like the rest so strokes stay sharp; it zooms instead.
                    drawingCanvas(scale: scale)

                    // 4. The coloring page's lines again, so paint never hides
                    //    them, then shapes and the child's words.
                    if let coloringPage {
                        onPage(scale: scale) {
                            ColoringPageInk(page: coloringPage, scale: zoom)
                        }
                        .allowsHitTesting(false)
                    }

                    onPage(scale: scale) {
                        PageShapesLayer(
                            shapes: shapes,
                            selectedID: $selectedShapeID,
                            isEditing: selectedTool == .shapes,
                            pageSize: Self.pageSize,
                            scale: zoom,
                            onMove: { id, center in changeShape(id) { $0.center = center } },
                            onResize: { id, size in changeShape(id) { $0.size = size } },
                            onRemove: { id in
                                changePage { shapes.removeAll { $0.id == id } }
                            },
                            onChangeLayer: { id in
                                changeShape(id) { $0.isBehind = !$0.behind }
                            }
                        )
                    }

                    onPage(scale: scale) {
                        PageWordsLayer(
                            items: $textItems,
                            isEditing: selectedTool == .text,
                            pageSize: Self.pageSize,
                            scale: zoom
                        ) { point in
                            startNewWords(at: point)
                        } onEdit: { words in
                            setTextEntry(words)
                        }
                    }

                    // With the Fill tool, a tap fills the shape or area under it.
                    if selectedTool == .fill {
                        onPage(scale: scale) {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture { location in
                                    fill(at: CGPoint(x: location.x / zoom, y: location.y / zoom))
                                }
                                .accessibilityElement()
                                .accessibilityLabel("Drawing paper")
                                .accessibilityHint("Double-tap to fill with color.")
                                .accessibilityAddTraits(.isButton)
                        }
                    }

                    // 5. Spiral, tape and the controls sit on top of the drawing.
                    ZStack(alignment: .topLeading) {
                        decorations

                        if isCoverLayout {
                            coverControls
                        } else if isPhone {
                            phoneControls
                        } else {
                            padControls
                        }
                    }
                    .designScaled(scale)
                }

                // 6. Popups cover the whole display, not just the design area.
                popups(scale: scale)
            }
        }
        .onGeometryChange(for: ScreenSpace.self) { proxy in
            ScreenSpace(size: proxy.size, insets: proxy.safeAreaInsets)
        } action: { space in
            screen = space
        }
        .onAppear(perform: startDrawing)
        .task(id: drawingVersion) {
            // Find the areas again once the child pauses, so a shape they just
            // closed is ready to fill. Fill taps also catch up if needed.
            if drawingVersion > 0 {
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
            }
            _ = await upToDateRegions()
        }
        .onChange(of: selectedTool) { _, tool in
            // Another tool: the shape's dragger goes away.
            if tool != .shapes { selectedShapeID = nil }
        }
        .task(id: scenePhase) {
            await countDrawingTime()
        }
    }

    // MARK: - Controls

    /// iPad: Main (or My Stories) above the paper, the size picker and
    /// "Saved" beside it, the tool rail on the right.
    private var padControls: some View {
        ZStack(alignment: .topLeading) {
            Group {
                if editing != nil {
                    PillButton(title: "My Stories", icon: .chevronLeft, action: saveAndLeave)
                        .accessibilityLabel("Back to My Stories")
                } else {
                    PillButton(title: "Main", icon: .home, action: saveAndLeave)
                        .accessibilityLabel("Main page")
                }
            }
            .place(x: Self.mainButtonOrigin.x, y: Self.mainButtonOrigin.y)

            if let size = strokeSizeBinding {
                StrokeSizePicker(size: size, color: strokeSizeColor, toolName: strokeToolName)
                    .place(x: paperFrame.maxX - StrokeSizePicker.width, y: Self.mainButtonOrigin.y)
                    .transition(.opacity)
            }

            if showingSaved {
                SavedBadge()
                    .place(x: paperFrame.midX - SavedBadge.width / 2, y: Self.mainButtonOrigin.y)
                    .transition(.opacity)
            }

            toolRail
                .frame(width: 120, height: Design.screenSize(isPhone: isPhone).height)
                .place(x: 1040, y: 0)
        }
    }

    /// The dots' color in the size picker: the tool's color, none for the eraser.
    private var strokeSizeColor: Color? {
        selectedTool == .eraser ? nil : (selectedTool == .pencil ? pencilColor : brushColor)
    }

    private var strokeToolName: String {
        selectedTool == .eraser ? "Eraser" : (selectedTool == .pencil ? "Pencil" : "Brush")
    }

    // MARK: - Popups

    @ViewBuilder
    private func popups(scale: CGFloat) -> some View {
        if let tool = colorPopupTool {
            BrushColorWheel(
                title: tool == .fill ? "Fill color" : (tool == .pencil ? "Pencil color" : "Brush color"),
                color: tool == .fill ? fillColor : (tool == .pencil ? pencilColor : brushColor),
                scale: scale,
                pointingAt: phoneToolCenter(tool)
            ) {
                setColorPopup(nil)
            } onPick: { color in
                switch tool {
                case .fill: fillColor = color
                case .pencil: pencilColor = color
                default: brushColor = color
                }
                setColorPopup(nil)
            }
            .transition(.opacity)
        }

        if showingShapePicker {
            ShapePicker(scale: scale, pointingAt: phoneToolCenter(.shapes)) {
                setShapePicker(shown: false)
            } onPick: { kind in
                addShape(kind)
                setShapePicker(shown: false)
            }
            .transition(.opacity)
        }

        if let words = wordsBeingTyped {
            TextEntryPopup(
                words: words,
                canRemove: textItems.contains { $0.id == words.id },
                scale: scale,
                pointingAt: phoneToolCenter(.text)
            ) {
                setTextEntry(nil)
            } onDone: { text, color, size in
                finishTyping(words, text: text, color: color, size: size)
            }
            .transition(.opacity)
        }

        if showingMoodPicker {
            MoodPicker(moods: selectedMoods, scale: scale) {
                setMoodPicker(shown: false)
            } onConfirm: { moods in
                selectedMoods = moods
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

    // MARK: - Drawing time

    private func startDrawing() {
        if let editing { load(editing) }
        if let reason = drawingTime.lock(settings) {
            lock = reason
        } else if settings.moodCheckInOn && editing == nil {
            // A story being edited already has its moods; "Moods" changes them.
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

    /// Puts a saved story back on the page, so saving updates it.
    private func load(_ story: Story) {
        guard savedStoryID == nil else { return }
        savedStoryID = story.id
        selectedMoods = story.moods
        textItems = story.textItems ?? []
        fills = story.fills ?? []
        shapes = story.shapes ?? []
        if let data = story.drawing, let drawing = try? PKDrawing(data: data) {
            canvasView.drawing = drawing
        }
        // Undo starts from the saved story, not an empty page.
        canvasView.undoManager?.removeAllActions()
        drawingVersion += 1
    }

    /// Nothing drawn or typed yet.
    private var isPageEmpty: Bool {
        canvasView.drawing.strokes.isEmpty && textItems.isEmpty && fills.isEmpty && shapes.isEmpty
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
            story.moods = selectedMoods
            story.drawing = drawing
            story.textItems = textItems
            story.fills = fills
            story.shapes = shapes
            storiesManager.update(story)
        } else {
            var story = Story(
                story_id: UUID().uuidString,
                type: coloringPage?.storyType ?? .sketch,
                artImage: png,
                title: coloringPage?.storyTitle ?? "My Sketch",
                mood: selectedMoods.first ?? .happy
            )
            story.moods = selectedMoods
            story.drawing = drawing
            story.textItems = textItems
            story.fills = fills
            story.shapes = shapes
            story.date = .now
            storiesManager.add(story)
            savedStoryID = story.id
        }
        return true
    }

    /// Main (or Back to My Stories): saves first, so a drawing isn't lost if
    /// the button is tapped by accident. An empty page isn't saved.
    private func saveAndLeave() {
        saveDrawing()
        onGoToMain()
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

    /// Opens "Add your words" for new words at `point` (page points), or in
    /// the middle of the page. There's no limit on how many the child adds.
    private func startNewWords(at point: CGPoint? = nil) {
        // Each new one lands a little lower than the last, so they don't stack.
        let nudge = CGFloat(textItems.count % 6) * 60
        let center = point ?? CGPoint(x: Self.pageSize.width / 2,
                                      y: min(Self.pageSize.height * 0.3 + nudge, Self.pageSize.height - 60))
        setTextEntry(TextItem(text: "", center: center, color: wordsColor, size: wordsSize))
    }

    /// Adds, changes or (when empty) removes the words that were being typed.
    private func finishTyping(_ words: TextItem, text: String, color: Color.Resolved, size: TextSize) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        wordsColor = color
        wordsSize = size
        if let index = textItems.firstIndex(where: { $0.id == words.id }) {
            if text.isEmpty {
                textItems.remove(at: index)
            } else {
                textItems[index].text = text
                textItems[index].color = color
                textItems[index].size = size
            }
        } else if !text.isEmpty {
            var added = words
            added.text = text
            added.color = color
            added.size = size
            textItems.append(added)
        }
        setTextEntry(nil)
    }

    // MARK: - Fills and shapes

    /// Fills the shape under `point` (page points), or else the closed area
    /// there: inside a shape the child drew, between a coloring page's lines,
    /// or the open paper around everything.
    private func fill(at point: CGPoint) {
        let color = fillColor.resolve(in: EnvironmentValues())
        if let index = shapes.lastIndex(where: { $0.contains(point) }) {
            changePage { shapes[index].fillColor = color }
            return
        }
        Task {
            guard let regions = await upToDateRegions(),
                  let area = regions.area(at: point) else { return }
            // The area as it is right now is saved with the fill, so erasing
            // a line later can't make the color spread. Earlier fills the
            // new one covers completely are dropped, to keep stories small.
            let earlier = fills
            let (mask, covered) = await Task.detached(priority: .userInitiated) {
                // Colors already on the page (with their saved areas). Tapping
                // one recolors just its area; the others are never painted
                // over, even where an erased line lets this area reach them.
                let painted = earlier.filter { !$0.isErase && $0.areaMask != nil }
                let tapped = painted.last { PageRegions.mask($0.areaMask!, contains: point) }
                let others = painted.filter { fill in
                    fill != tapped && !PageRegions.mask(fill.areaMask!, contains: point)
                }
                guard let mask = regions.areaMask(at: point, within: tapped?.areaMask,
                                                  excluding: others.compactMap(\.areaMask))
                else { return (Data?.none, [PageFill]()) }
                let covered = earlier.filter { old in
                    guard !old.isErase, regions.area(at: old.point) == area else { return false }
                    return old.areaMask.map { PageRegions.mask($0, isInside: mask) } ?? true
                }
                return (Optional(mask), covered)
            }.value
            guard let mask else { return }
            changePage {
                fills.removeAll { covered.contains($0) }
                fills.append(PageFill(point: point, color: color, areaMask: mask))
            }
        }
    }

    /// An Eraser swipe over fill color: shown as it goes, and saved (so Undo
    /// can bring the color back) when the finger lifts. Swipes where nothing
    /// is filled aren't saved.
    private func eraseFill(_ path: [CGPoint], finished: Bool) {
        guard finished else {
            liveErase = path
            return
        }
        liveErase = []
        guard !path.isEmpty, fills.contains(where: { !$0.isErase }) else { return }
        let width = eraserSize.width(for: .eraser)
        changePage { fills.append(.erase(path, width: width)) }
    }

    /// The areas for the drawing as it is now, finding them again if a
    /// stroke has changed since.
    private func upToDateRegions() async -> PageRegions? {
        if regionsVersion == drawingVersion, let regions { return regions }
        let version = drawingVersion
        if let coloringPage, coloringLineArt == nil {
            coloringLineArt = PageRegions.lineArt(of: coloringPage, pageSize: Self.pageSize)
        }
        let found = await PageRegions.find(
            lineArt: coloringLineArt,
            strokes: strokesPicture(),
            pageSize: Self.pageSize
        )
        // A newer stroke came in meanwhile: keep these, but they'll be redone.
        regions = found
        regionsVersion = version
        return found
    }

    /// The child's strokes on a clear background, at the areas' resolution.
    private func strokesPicture() -> CGImage? {
        let strokes = canvasView.drawing
        guard !strokes.strokes.isEmpty else { return nil }
        var picture: UIImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            picture = strokes.image(from: CGRect(origin: .zero, size: Self.pageSize),
                                    scale: PageRegions.pixelsPerPoint)
        }
        return picture?.cgImage
    }

    /// Adds a shape in the middle of the page with its dragger showing. Each
    /// new one lands a little lower and to the right, so they don't stack.
    /// It starts under the drawing, so brush and pencil strokes go on top of
    /// it; "Bring to front" puts it over the drawing instead.
    private func addShape(_ kind: PageShape.Kind) {
        let nudge = CGFloat(shapes.count % 5) * 24
        let shape = PageShape(
            kind: kind,
            center: CGPoint(x: Self.pageSize.width / 2 + nudge, y: Self.pageSize.height / 2 + nudge),
            size: kind.startSize,
            isBehind: true
        )
        changePage { shapes.append(shape) }
        selectedTool = .shapes
        selectedShapeID = shape.id
    }

    private func changeShape(_ id: UUID, _ change: (inout PageShape) -> Void) {
        guard let index = shapes.firstIndex(where: { $0.id == id }) else { return }
        changePage { change(&shapes[index]) }
    }

    /// Fills and shapes, for undo.
    private struct PageAdditions {
        var fills: [PageFill]
        var shapes: [PageShape]
    }

    /// Makes a change to the fills or shapes that the Undo button can take back.
    /// It shares PencilKit's undo history, so Undo goes back through strokes,
    /// fills and shapes in the order they were made.
    private func changePage(_ change: () -> Void) {
        let before = PageAdditions(fills: fills, shapes: shapes)
        change()
        registerUndo(restoring: before)
    }

    private func registerUndo(restoring state: PageAdditions) {
        canvasView.undoManager?.registerUndo(withTarget: canvasView) { _ in
            let current = PageAdditions(fills: fills, shapes: shapes)
            fills = state.fills
            shapes = state.shapes
            if let selectedShapeID, !shapes.contains(where: { $0.id == selectedShapeID }) {
                self.selectedShapeID = nil
            }
            // Registered while undoing, so it becomes the redo.
            registerUndo(restoring: current)
        }
    }

    // MARK: - Paper

    private var paper: some View {
        let shape = Self.paperShape
        return shape
            .fill(Color.paper)
            .overlay(shape.strokeBorder(Color.navy900, lineWidth: Self.paperBorder))
            .frame(width: paperFrame.width, height: paperFrame.height)
            .background(shape.fill(Color.paperShadow).offset(x: 8, y: 10))
            .accessibilityHidden(true)
    }

    /// The paper's inner box, where the drawing goes, in page points. The
    /// drawing, words and coloring page are all measured in these, on every
    /// device, so a story looks the same wherever it's opened.
    private static let pageSize = CGSize(width: 992, height: 702)

    /// Design points per page point: 1 on iPad, where the paper's inner box
    /// is the page; less on iPhone, where the paper is smaller.
    private var pageFactor: CGFloat {
        (paperFrame.width - Self.paperBorder * 2) / Self.pageSize.width
    }

    private func drawingCanvas(scale: CGFloat) -> some View {
        onPage(scale: scale) {
            DrawingCanvas(
                canvasView: canvasView, tool: pencilKitTool, pageSize: Self.pageSize,
                zoom: scale * pageFactor,
                isErasing: selectedTool == .eraser,
                onEraseSwipe: eraseFill
            ) {
                drawingVersion += 1
            }
        }
        .accessibilityLabel("Drawing paper")
    }

    /// Puts `content` on the paper's inner box, clipped to its corners. It
    /// isn't scaled like the rest so it stays sharp; it's drawn at `scale`.
    private func onPage(scale: CGFloat, @ViewBuilder _ content: () -> some View) -> some View {
        // The paper's inner box: its corner radii shrink by the border width.
        let inner = paperFrame.insetBy(dx: Self.paperBorder, dy: Self.paperBorder)
        let innerShape = HandDrawnShape.points(
            [14, 26, 18, 30].map { $0 * scale },
            [26, 14, 30, 18].map { $0 * scale }
        )

        return content()
            .frame(width: inner.width * scale, height: inner.height * scale, alignment: .topLeading)
            .clipShape(innerShape)
            .offset(x: inner.minX * scale, y: inner.minY * scale)
            // The page looks the same in Light and Dark Mode.
            .environment(\.colorScheme, .light)
    }

    private var pencilKitTool: any PKTool {
        switch selectedTool {
        case .eraser:
            PKEraserTool(.bitmap, width: eraserSize.width(for: .eraser))
        case .pencil:
            PKInkingTool(.pencil, color: UIColor(pencilColor), width: pencilSize.width(for: .pencil))
        case .brush, .text, .fill, .shapes:
            PKInkingTool(.pen, color: UIColor(brushColor), width: brushSize.width(for: .brush))
        }
    }

    /// The size of the tool in hand, when it's one that draws or erases.
    private var strokeSizeBinding: Binding<StrokeSize>? {
        switch selectedTool {
        case .brush: $brushSize
        case .pencil: $pencilSize
        case .eraser: $eraserSize
        case .text, .fill, .shapes: nil
        }
    }

    // MARK: - Decorations

    private var decorations: some View {
        let paper = paperFrame

        return ZStack(alignment: .topLeading) {
            // Navy coils, or silver in Dark Mode so they show on the navy desk.
            // The spiral art has 14 coils for a 776-tall page; 13 fit this one.
            // Nudged down 10 pt so the 14th is fully clipped and the rest sit
            // roughly centered on the paper's edge.
            // Smaller on iPhone, with the paper.
            let k = pageFactor
            Image(.spiralBinding)
                .resizable()
                .frame(width: 70 * k, height: 776 * k)
                .offset(y: 10 * k)
                .frame(width: 70 * k, height: paper.height, alignment: .top)
                .clipped()
                .place(x: paper.minX - 18 * k, y: paper.minY)

            // Washi tape: orange over the top edge, sky blue over the right edge.
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.orange500.opacity(0.6))
                .frame(width: 120 * k, height: 32 * k)
                .rotationEffect(.degrees(6))
                .place(x: paper.maxX - (70 + 120) * k, y: paper.minY - 16 * k)

            RoundedRectangle(cornerRadius: 3)
                .fill(Color.sky300.opacity(0.75))
                .frame(width: 100 * k, height: 30 * k)
                .rotationEffect(.degrees(-58))
                .place(x: paper.maxX + (22 - 100) * k, y: paper.maxY - (60 + 30) * k)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: - Tool rail

    /// iPad: undo and redo, the six tools, Moods and Save, down the right.
    private var toolRail: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                undoButton(size: 54)
                redoButton(size: 54)
            }

            VStack(spacing: 7) {
                ForEach(Self.toolOrder, id: \.self) { tool in
                    toolButton(tool)
                }
            }

            moodsButton(size: 70)
            saveButton(size: 64)
        }
    }

    /// The tools in the rail, top to bottom (in pairs on iPhone).
    private static let toolOrder: [Tool] = [.text, .fill, .brush, .pencil, .eraser, .shapes]

    // MARK: - iPhone rails (page 3 of the iPhone design)

    private static let phoneRailTop: CGFloat = 21
    private static let phoneRailHeight: CGFloat = 550
    private static let phoneLeftRail = CGRect(x: 97, y: phoneRailTop, width: 78, height: phoneRailHeight)
    private static let phoneRightRail = CGRect(x: 1040, y: phoneRailTop, width: 170, height: phoneRailHeight)
    /// The two columns of tools in the right rail, and its three rows.
    private static let phoneToolColumns: [CGFloat] = [1089, 1161]
    private static let phoneToolRows: [CGFloat] = [72, 178, 282]

    /// iPhone: where a tool's popup points, in design points (just left of
    /// the right rail, level with the tool). Nil on iPad.
    private func phoneToolCenter(_ tool: Tool) -> CGPoint? {
        guard isPhone, let index = Self.toolOrder.firstIndex(of: tool) else { return nil }
        if isCoverLayout {
            let rail = coverLayout.rightRail
            return CGPoint(x: rail.minX - 2,
                           y: rail.minY + Self.coverRailPadding + CGFloat(index) * Self.coverToolSlot + 30)
        }
        return CGPoint(x: Self.phoneRightRail.minX - 2, y: Self.phoneToolRows[index / 2])
    }

    /// iPhone: Main, undo, redo and the size dots on the left; the tools,
    /// Moods and Save on the right; "Draw your day, any way!" on an empty page.
    private var phoneControls: some View {
        ZStack(alignment: .topLeading) {
            emptyPageHint

            phoneLeftRail
                .frame(width: Self.phoneLeftRail.width, height: Self.phoneLeftRail.height)
                .background(PhoneRailPanel())
                .place(x: Self.phoneLeftRail.minX, y: Self.phoneLeftRail.minY)

            phoneRightRail
                .frame(width: Self.phoneRightRail.width, height: Self.phoneRightRail.height)
                .background(PhoneRailPanel())
                .place(x: Self.phoneRightRail.minX, y: Self.phoneRightRail.minY)

            if showingSaved {
                SavedBadge()
                    .place(x: paperFrame.midX - SavedBadge.width / 2, y: paperFrame.minY + 20)
                    .transition(.opacity)
            }
        }
    }

    /// iPhone: "Draw your day, any way!" on an empty page.
    @ViewBuilder
    private var emptyPageHint: some View {
        if coloringPage == nil && drawingVersion >= 0 && isPageEmpty {
            Text("Draw your day, any way!")
                .font(.rounded(26, .bold))
                .foregroundStyle(Color.inkMuted)
                .frame(width: paperFrame.width)
                .place(x: paperFrame.minX, y: paperFrame.midY - 50)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    /// iPhone: Main, or Back to My Stories.
    private var phoneMainButton: some View {
        ToolButton(
            title: editing != nil ? "Back" : "Main", size: 60,
            shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: 0
        ) {
            icon(editing != nil ? .chevronLeft : .home, size: 28)
        } action: {
            saveAndLeave()
        }
        .accessibilityLabel(editing != nil ? "Back to My Stories" : "Main page")
    }

    private var phoneLeftRail: some View {
        VStack(spacing: 14) {
            phoneMainButton

            PhoneRailDivider()
            undoButton(size: 60)
            redoButton(size: 60)
            PhoneRailDivider()

            if let size = strokeSizeBinding {
                StrokeSizeColumn(size: size, color: strokeSizeColor, toolName: strokeToolName)
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 18)
    }

    private var phoneRightRail: some View {
        VStack(spacing: 0) {
            Grid(horizontalSpacing: 6, verticalSpacing: 12) {
                ForEach(0..<3, id: \.self) { row in
                    GridRow {
                        toolButton(Self.toolOrder[row * 2], size: 60)
                        toolButton(Self.toolOrder[row * 2 + 1], size: 60)
                    }
                }
            }
            .padding(.top, 18)

            PhoneRailDivider(width: 120)
                .padding(.top, 22)

            Spacer(minLength: 0)

            HStack(spacing: 6) {
                moodsButton(size: 60)
                saveButton(size: 60)
            }
            .padding(.bottom, 14)
        }
    }

    // MARK: - iPhone Duo closed

    /// Screens squarer than this (width ÷ height) get the cover layout: the
    /// iPhone Duo's cover screen is about 1.45; iPhones are 1.78 to 2.2.
    private static let coverMaxAspect: CGFloat = 1.6
    /// The iPhone design's width, at the iPhone Duo cover screen's shape.
    private static let coverScreenSize = CGSize(width: 1300, height: 894)
    private static let coverLeftRailWidth: CGFloat = 78
    private static let coverRightRailWidth: CGFloat = 90
    /// Each tool's place in the right rail, top to bottom.
    private static let coverToolSlot: CGFloat = 92
    private static let coverRailPadding: CGFloat = 14

    private struct CoverLayout {
        var paper: CGRect
        /// The left rail's top-left corner; it is only as tall as its buttons.
        var leftRail: CGPoint
        var rightRail: CGRect
    }

    /// The paper as big as fits between the two rails, and the rails right
    /// beside it, in design points. The rails stay inside the safe area,
    /// clear of the camera on either side.
    private var coverLayout: CoverLayout {
        let size = Self.coverScreenSize
        let margin: CGFloat = 12
        let coils: CGFloat = 26   // The spiral sticks out left of the paper.
        let shadow: CGFloat = 18  // The paper's shadow, and a gap, on its right.
        let edges = coverSafeEdges()
        let left = edges.left + margin + Self.coverLeftRailWidth + coils
        let right = edges.right - margin - Self.coverRightRailWidth - shadow
        let railHeight = size.height - margin * 2

        // The inner box keeps the page's shape; the border goes round it.
        let border = Self.paperBorder * 2
        let pageShape = Self.pageSize.width / Self.pageSize.height
        let inner = min(right - left - border, (railHeight - 10 - border) * pageShape)
        let paper = CGRect(
            x: (left + right - inner - border) / 2,
            y: (size.height - inner / pageShape - border - 10) / 2,
            width: inner + border,
            height: inner / pageShape + border
        )
        return CoverLayout(
            paper: paper,
            leftRail: CGPoint(x: paper.minX - coils - Self.coverLeftRailWidth, y: margin),
            rightRail: CGRect(x: paper.maxX + shadow, y: margin,
                              width: Self.coverRightRailWidth, height: railHeight)
        )
    }

    /// The safe area's left and right edges, in the cover layout's design points.
    private func coverSafeEdges() -> (left: CGFloat, right: CGFloat) {
        let size = Self.coverScreenSize
        let whole = screen.wholeSize
        guard whole.width > 0, whole.height > 0 else { return (0, size.width) }
        // As `DesignScreen` scales it: centered on the whole screen. The
        // safe area starts `insets.leading` in from the screen's left edge.
        let scale = min(whole.width / size.width, whole.height / size.height)
        let originX = (whole.width - size.width * scale) / 2
        let left = (screen.insets.leading - originX) / scale
        let right = (screen.insets.leading + screen.size.width - originX) / scale
        return (max(left, 0), min(right, size.width))
    }

    /// Main, undo, redo and the size dots in a rail by the coils; the tools,
    /// Moods and Save in one column on the paper's other side.
    private var coverControls: some View {
        let layout = coverLayout

        return ZStack(alignment: .topLeading) {
            emptyPageHint

            coverLeftRail
                .frame(width: Self.coverLeftRailWidth)
                .fixedSize(horizontal: false, vertical: true)
                .background(PhoneRailPanel())
                .place(x: layout.leftRail.x, y: layout.leftRail.y)

            coverRightRail
                .frame(width: layout.rightRail.width, height: layout.rightRail.height)
                .background(PhoneRailPanel())
                .place(x: layout.rightRail.minX, y: layout.rightRail.minY)

            if showingSaved {
                SavedBadge()
                    .place(x: paperFrame.midX - SavedBadge.width / 2, y: paperFrame.minY + 20)
                    .transition(.opacity)
            }
        }
    }

    /// Only as tall as its buttons: shorter while a tool without sizes
    /// (Text, Fill, Shapes) is in hand.
    private var coverLeftRail: some View {
        VStack(spacing: 14) {
            phoneMainButton

            PhoneRailDivider()
            undoButton(size: 60)
            redoButton(size: 60)

            if let size = strokeSizeBinding {
                Group {
                    PhoneRailDivider()
                    StrokeSizeColumn(size: size, color: strokeSizeColor, toolName: strokeToolName)
                }
                .transition(.opacity)
            }
        }
        .padding(.vertical, 18)
    }

    private var coverRightRail: some View {
        VStack(spacing: 0) {
            ForEach(Self.toolOrder, id: \.self) { tool in
                toolButton(tool, size: 60)
                    .frame(height: Self.coverToolSlot, alignment: .top)
            }

            PhoneRailDivider()
            Spacer(minLength: 10)

            VStack(spacing: 10) {
                moodsButton(size: 60)
                saveButton(size: 60)
            }
        }
        .padding(.vertical, Self.coverRailPadding)
    }

    // MARK: - Buttons

    private func undoButton(size: CGFloat) -> some View {
        ToolButton(
            title: "Undo", showsTitle: false, size: size,
            shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: -4
        ) {
            icon(.undo, size: 30 * size / 54)
        } action: {
            canvasView.undoManager?.undo()
        }
    }

    private func redoButton(size: CGFloat) -> some View {
        ToolButton(
            title: "Redo", showsTitle: false, size: size,
            shape: .percent([52, 48, 54, 46], [46, 54, 48, 52]), tilt: 4
        ) {
            icon(.redo, size: 30 * size / 54)
        } action: {
            canvasView.undoManager?.redo()
        }
    }

    /// One of the six drawing tools. Tapping it picks it, and opens its
    /// popup where it has one.
    @ViewBuilder
    private func toolButton(_ tool: Tool, size: CGFloat = 64) -> some View {
        let art = 38 * size / 64
        switch tool {
        case .text:
            ToolButton(
                title: "Text", size: size,
                shape: .percent([48, 52, 46, 54], [54, 46, 52, 48]), tilt: -3,
                look: look(for: .text)
            ) {
                TextToolIcon(size: art)
            } action: {
                // Every tap adds new words; tap words on the page to change them.
                selectedTool = .text
                startNewWords()
            }
        case .fill:
            ToolButton(
                title: "Fill", size: size,
                shape: .percent([52, 48, 54, 46], [46, 54, 48, 52]), tilt: 3,
                look: look(for: .fill)
            ) {
                FillToolIcon(color: fillColor, size: art)
            } action: {
                selectedTool = .fill
                setColorPopup(.fill)
            }
        case .brush:
            ToolButton(
                title: "Brush", size: size,
                shape: .percent([46, 54, 50, 50], [52, 48, 54, 46]), tilt: -2,
                look: look(for: .brush)
            ) {
                BrushToolIcon(color: brushColor, size: art)
            } action: {
                selectedTool = .brush
                setColorPopup(.brush)
            }
        case .pencil:
            ToolButton(
                title: "Pencil", size: size,
                shape: .percent([50, 46, 54, 50], [48, 54, 46, 52]), tilt: 2,
                look: look(for: .pencil)
            ) {
                PencilToolIcon(color: pencilColor, size: art)
            } action: {
                selectedTool = .pencil
                setColorPopup(.pencil)
            }
        case .eraser:
            ToolButton(
                title: "Eraser", size: size,
                shape: .percent([50, 46, 54, 50], [48, 54, 46, 52]), tilt: 4,
                look: look(for: .eraser)
            ) {
                icon(.toolEraser, size: art)
            } action: {
                selectedTool = .eraser
            }
        case .shapes:
            ToolButton(
                title: "Shapes", size: size,
                shape: .percent([54, 46, 48, 52], [50, 52, 48, 50]), tilt: -4,
                look: look(for: .shapes)
            ) {
                icon(.toolShapes, size: art)
            } action: {
                selectedTool = .shapes
                setShapePicker(shown: true)
            }
        }
    }

    private func moodsButton(size: CGFloat) -> some View {
        ToolButton(
            title: "Moods", size: size,
            shape: .percent([50, 46, 52, 48], [46, 52, 48, 54]), tilt: -3,
            look: .moods
        ) {
            icon(.moodsButtonFace, size: 50 * size / 70)
        } action: {
            setMoodPicker(shown: true)
        }
    }

    /// Saves to My Stories. Saving again updates the same story.
    private func saveButton(size: CGFloat) -> some View {
        ToolButton(
            title: "Save", size: size,
            shape: .percent([48, 52, 52, 48], [54, 48, 52, 46]), tilt: 3,
            look: .action
        ) {
            icon(.toolSave, size: 38 * size / 64)
        } action: {
            saveAndConfirm()
        }
    }

    private func setMoodPicker(shown: Bool) {
        withAnimation(.easeOut(duration: 0.2)) {
            showingMoodPicker = shown
        }
    }

    private func setColorPopup(_ tool: Tool?) {
        withAnimation(.easeOut(duration: 0.2)) {
            colorPopupTool = tool
        }
    }

    private func setShapePicker(shown: Bool) {
        withAnimation(.easeOut(duration: 0.2)) {
            showingShapePicker = shown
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
    
    /// The whole page as a PNG for My Stories: paper, coloring page, fills,
    /// drawing, shapes and words.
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
            if let regions, let paint = regions.picture(of: fills) {
                Image(uiImage: paint)
                    .resizable()
                    .frame(width: size.width, height: size.height)
            }
            PageShapesArtLayer(shapes: shapes.filter(\.behind), pageSize: size, scale: 1)
            Image(uiImage: drawing)
                .resizable()
                .frame(width: size.width, height: size.height)
            if let coloringPage {
                ColoringPageInk(page: coloringPage, scale: 1)
            }
            PageShapesArtLayer(shapes: shapes.filter { !$0.behind }, pageSize: size, scale: 1)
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

/// iPhone: the rounded panel behind each tool rail: a soft card with a
/// sky-blue edge (page 3 of the iPhone design).
private struct PhoneRailPanel: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 39, style: .continuous)
        shape
            .fill(Color.surfaceSoft)
            .overlay(shape.strokeBorder(Color.sky300, lineWidth: 3))
            .accessibilityHidden(true)
    }
}

/// The screen's safe area and the insets around it (the camera, the home
/// indicator), in screen points.
private nonisolated struct ScreenSpace: Equatable, Sendable {
    var size: CGSize = .zero
    var insets = EdgeInsets()

    /// The whole screen, insets included.
    var wholeSize: CGSize {
        CGSize(width: size.width + insets.leading + insets.trailing,
               height: size.height + insets.top + insets.bottom)
    }
}

/// iPhone: a short line between groups in a tool rail.
private struct PhoneRailDivider: View {
    var width: CGFloat = 44

    var body: some View {
        Capsule()
            .fill(Color.divider)
            .frame(width: width, height: 3)
            .accessibilityHidden(true)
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
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
        }
        // Centered above the paper at this width, so it grows taller, not wider.
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(width: Self.width)
        .frame(minHeight: 54)
        .background(Capsule().fill(Color.surface))
        .overlay(Capsule().strokeBorder(Color.outline, lineWidth: 4))
        .background(Capsule().fill(Color.stickerShadow).offset(y: 4))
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
            // Part of the icon's artwork, so it stays at the icon's size.
            Text("Aa")
                .font(.roundedFixed(12 * k, .bold))
                .foregroundStyle(Color.ink)
                .offset(y: -1.5 * k)
        }
        .frame(width: size, height: size)
    }
}

/// The color popup for the Brush and Fill tools: a grid of round crayons.
/// Tapping one picks it and closes the popup.
struct BrushColorWheel: View {
    /// "Brush color" or "Fill color".
    let title: String
    let color: Color
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// iPhone: the tool the popup points at. See `Popup.pointingAt`.
    var pointingAt: CGPoint? = nil
    let onClose: () -> Void
    let onPick: (Color) -> Void

    struct Crayon: Identifiable {
        let name: String
        let color: Color
        var id: String { name }
    }

    static let crayons: [Crayon] = [
        Crayon(name: "Red", color: Color(hex: 0xE63946)),
        Crayon(name: "Orange", color: Color(hex: 0xF5891F)),
        Crayon(name: "Yellow", color: Color(hex: 0xFFD23F)),
        Crayon(name: "Light green", color: Color(hex: 0x8BD450)),
        Crayon(name: "Green", color: Color(hex: 0x2A9D4B)),
        Crayon(name: "Teal", color: Color(hex: 0x2EC4B6)),
        Crayon(name: "Sky blue", color: Color(hex: 0x7CCBF2)),
        Crayon(name: "Blue", color: Color(hex: 0x3A86FF)),
        Crayon(name: "Navy", color: Color(hex: 0x1F3A68)),
        Crayon(name: "Purple", color: Color(hex: 0x8E5CD9)),
        Crayon(name: "Pink", color: Color(hex: 0xFF8FA3)),
        Crayon(name: "Magenta", color: Color(hex: 0xD63384)),
        Crayon(name: "Brown", color: Color(hex: 0x8A5A3B)),
        Crayon(name: "Tan", color: Color(hex: 0xD9A066)),
        Crayon(name: "Peach", color: Color(hex: 0xF7C9A4)),
        Crayon(name: "Gray", color: Color(hex: 0x9AA1AC)),
        Crayon(name: "Black", color: .black),
        Crayon(name: "White", color: .white),
    ]

    @PhoneLayout private var isPhone

    /// A little tighter on iPhone (pages 13–15 of the iPhone design).
    private var cell: CGFloat { isPhone ? 66 : 72 }
    private var gap: CGFloat { isPhone ? 14 : 20 }
    private var columns: [GridItem] { Array(repeating: GridItem(.fixed(cell), spacing: gap), count: 6) }

    var body: some View {
        Popup(
            width: isPhone ? 570 : 640,
            padding: isPhone
                ? EdgeInsets(top: 26, leading: 36, bottom: 32, trailing: 36)
                : EdgeInsets(top: 36, leading: 44, bottom: 40, trailing: 44),
            scale: scale,
            pointingAt: pointingAt,
            onTapOutside: onClose
        ) {
            VStack(spacing: isPhone ? 20 : 26) {
                HStack(spacing: 16) {
                    Text(title)
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(bordered: true, action: onClose)
                }

                LazyVGrid(columns: columns, spacing: gap) {
                    ForEach(Self.crayons) { crayon in
                        CrayonButton(crayon: crayon, isSelected: crayon.color == color) {
                            onPick(crayon.color)
                        }
                    }
                }
            }
        }
    }
}

/// One round color in the popup. The current color has an orange ring. The
/// edge is navy (sky blue in Dark Mode), so white and navy both show.
private struct CrayonButton: View {
    let crayon: BrushColorWheel.Crayon
    let isSelected: Bool
    let action: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(crayon.color)
                .overlay(Circle().strokeBorder(Color.outline, lineWidth: 3))
                .frame(width: isPhone ? 54 : 60, height: isPhone ? 54 : 60)
                .frame(width: isPhone ? 66 : 72, height: isPhone ? 66 : 72)
                .overlay {
                    if isSelected {
                        Circle().strokeBorder(Color.orange500, lineWidth: 5)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(crayon.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview(traits: .landscapeLeft) {
    SketchpadView()
        .environment(StoriesManager())
        .environment(ParentSettings())
        .environment(DrawingTimeKeeper())
}

#Preview("Dark Mode", traits: .landscapeLeft) {
    SketchpadView()
        .environment(StoriesManager())
        .environment(ParentSettings())
        .environment(DrawingTimeKeeper())
        .preferredColorScheme(.dark)
}
