//
//  SchoolBackgroundView.swift
//  TellMyTale
//
//  The Coloring Book's classroom page. The design makes it identical to the
//  Sketchpad plus the coloring page, so it is the Sketchpad with the classroom
//  art on the paper: the same tools (brush and colors, pencil, text, eraser),
//  mood popup, time limits and Save. It saves as a "school" story.
//  See Screen specs → 4. Coloring Book – Classroom.
//

import SwiftUI

struct SchoolBackgroundView: View {
    /// Returns to the Main Page.
    var onGoToMain: () -> Void = {}

    var body: some View {
        SketchpadView(coloringPage: .classroom, onGoToMain: onGoToMain)
    }
}

#Preview(traits: .landscapeLeft) {
    SchoolBackgroundView()
        .environment(StoriesManager())
        .environment(ParentSettings())
        .environment(DrawingTimeKeeper())
}
