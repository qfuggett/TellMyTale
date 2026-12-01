//
//  AllStoriesView.swift
//  TellMyTale
//
//  Created by Bryce White on 12/1/26.
//

import SwiftUI

struct AllStoriesView: View {
    @Environment(StoriesManager.self) var storiesManager
    
    var body: some View {
        List(storiesManager.stories) { story in
            StoryCard(story: story)
        }
        .navigationTitle("All Stories")
    }
}
