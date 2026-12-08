import SwiftUI

@main struct MyApp: App {
    @State var storyManagerVM: StoriesManager
    @State var profiles: ProfilesManager
    @State var parentSettings = ParentSettings()
    @State var drawingTime = DrawingTimeKeeper()

    init() {
        ParentPassword.forgetIfReinstalled()
        // Profiles choose whose stories the stories manager shows.
        let stories = StoriesManager()
        _storyManagerVM = State(initialValue: stories)
        _profiles = State(initialValue: ProfilesManager(stories: stories))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(storyManagerVM)
                .environment(profiles)
                .environment(parentSettings)
                .environment(drawingTime)
        }
    }
}
