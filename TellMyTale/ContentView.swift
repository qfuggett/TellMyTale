import SwiftUI

/// The app's full-screen pages. The designs have no navigation bar, so the
/// app switches pages itself instead of using a NavigationStack (whose
/// swipe-back gestures would also fight with drawing on the canvas).
enum AppScreen: Hashable {
    case main
    case sketchpad
    case myStories
}

struct ContentView: View {
    @State private var screen: AppScreen = .main

    var body: some View {
        switch screen {
        case .main:
            MainPageView(
                onOpenSketchpad: { screen = .sketchpad },
                onOpenMyStories: { screen = .myStories }
            )
        case .sketchpad:
            SketchpadView(onGoToMain: { screen = .main })
        case .myStories:
            NavigationStack {
                AllStoriesView()
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    ContentView()
        .environment(StoriesManager())
}

#Preview("Sample stories") {
    let manager: StoriesManager = {
        let manager = StoriesManager()
        manager.stories = [
            Story(story_id: "preview-1", type: .school,
                  title: "My School Day", mood: .happy),
            Story(story_id: "preview-2", type: .sketch,
                  title: "My Favorite Recess", mood: .excited)
        ]
        return manager
    }()

    NavigationStack {
        AllStoriesView()
    }
    .environment(manager)
}
