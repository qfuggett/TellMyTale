import SwiftUI

/// The app's full-screen pages. The designs have no navigation bar, so the
/// app switches pages itself instead of using a NavigationStack (whose
/// swipe-back gestures would also fight with drawing on the canvas).
enum AppScreen: Hashable {
    case main
    case sketchpad
    case coloringBook
    case myStories
    case forParents
}

struct ContentView: View {
    @State private var screen: AppScreen = .main
    @State private var showingParentGate = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch screen {
            case .main:
                MainPageView(
                    onOpenSketchpad: { screen = .sketchpad },
                    onOpenColoringBook: { screen = .coloringBook },
                    onOpenMyStories: { screen = .myStories },
                    onOpenForParents: { setParentGate(shown: true) }
                )
            case .sketchpad:
                SketchpadView(onGoToMain: { screen = .main })
            case .coloringBook:
                SchoolBackgroundView(onGoToMain: { screen = .main })
            case .myStories:
                AllStoriesView(onGoToMain: { screen = .main })
            case .forParents:
                ForParentsView(onDone: { screen = .main })
            }

            // "Grown-ups only", over the Main Page.
            if showingParentGate {
                DesignScaleReader { scale in
                    PasswordGate(purpose: .openSettings, scale: scale) {
                        setParentGate(shown: false)
                    } onSuccess: {
                        showingParentGate = false
                        screen = .forParents
                    }
                }
                .transition(.opacity)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // Settings lock again whenever the app goes to the background.
            if phase == .background && screen == .forParents {
                screen = .main
            }
        }
    }

    private func setParentGate(shown: Bool) {
        withAnimation(.easeOut(duration: 0.2)) {
            showingParentGate = shown
        }
    }
}

#Preview(traits: .landscapeLeft) {
    let stories = StoriesManager()
    ContentView()
        .environment(stories)
        .environment(ProfilesManager.preview(stories: stories))
        .environment(ParentSettings())
        .environment(DrawingTimeKeeper())
}

#Preview("Sample stories", traits: .landscapeLeft) {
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

    AllStoriesView(onGoToMain: {})
        .environment(manager)
}
