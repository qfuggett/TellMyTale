import SwiftUI

@main struct MyApp: App {
    @State var storyManagerVM = StoriesManager()
    @State var parentSettings = ParentSettings()
    @State var drawingTime = DrawingTimeKeeper()

    init() {
        ParentPassword.forgetIfReinstalled()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(storyManagerVM)
                .environment(parentSettings)
                .environment(drawingTime)
        }
    }
}
