import SwiftUI

@main struct MyApp: App {
    @State var storyManagerVM = StoriesManager()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(storyManagerVM)
        }
    }
}
