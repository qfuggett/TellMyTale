//
//  dataModels.swift
//  TellMyTale
//
//  Created by noraddin on 12/1/26.
//
import SwiftUI
import Foundation

enum Emotions: String, Codable, CaseIterable {
    case happy, mad, sad, excited, calm, silly, scared, tired
}

enum StoryType: String, Codable {
    case sketch
    case school
}

struct Story: Identifiable, Codable {
    var id: UUID = UUID()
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

@Observable
class StoriesManager {
    private let storageKey = "stories.storage.v1"

    var stories: [Story] = [] {
        didSet { save() }
    }

    init() {
        load()
    }

    func add(_ story: Story) {
        stories.append(story)
    }

    func update(_ story: Story) {
        if let idx = stories.firstIndex(where: { $0.id == story.id }) {
            stories[idx] = story
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(stories)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Failed to save stories: \(error)")
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            stories = try JSONDecoder().decode([Story].self, from: data)
        } catch {
            print("Failed to load stories: \(error)")
            stories = []
        }
    }
}
