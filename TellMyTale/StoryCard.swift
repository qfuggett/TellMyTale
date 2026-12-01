//
//  StoryCard.swift
//  TellMyTale
//
//  Created by Bryce White on 12/1/26.
//
import SwiftUI
import UIKit

struct StoryCard: View {
    var story: Story
    var body: some View {
        VStack(alignment: .leading) {
            if let data = story.artImage, let artwork = UIImage(data: data) {
                Image(uiImage: artwork)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 150)
            } else {
                Image(systemName: "paintbrush")
                    .frame(height: 150)
            }
            Text(story.title)
        }
    }
}
