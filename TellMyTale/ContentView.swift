import SwiftUI

struct ContentView: View {
//    @Environment(StoriesManager.self) var storyManagerVM
    var body: some View {
        NavigationStack {
            AllStoriesView()
        }
    }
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
    
    ContentView()
        .environment(manager)
}
