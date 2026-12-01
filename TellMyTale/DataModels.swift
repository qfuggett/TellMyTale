//
//  dataModels.swift
//  TellMyTale
//
//  Created by noraddin on 12/1/26.
//
import SwiftUI
import Foundation

enum Emotions {
    case happy
    case mad
    case sad
    case excited
    case calm
    case silly
    case scared
    case tired
}

enum StoryType {
    case sketch
    case school
}
struct Story: Identifiable {
    let id = UUID()
    var story_id: String
    var type: StoryType
    var artImage: Data? = nil
    var title: String
    var mood: Emotions
}

struct User {
    var name: String
    var avatar_image: String
    var time_limit: Double
}

let StoryList: [Story] = []

@Observable
class StoriesManager {
    var stories: [Story] = []
}
