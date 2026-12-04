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
    // Optional, so stories saved before these were added still load.
    /// The editable PencilKit drawing (`PKDrawing.dataRepresentation()`),
    /// so the drawing can be changed later. `artImage` is its picture.
    var drawing: Data? = nil
    /// Words typed on the page with the Text tool.
    var textItems: [TextItem]? = nil
    /// When the story was first saved.
    var date: Date? = nil
    /// Fill tool taps on the page (coloring page areas, or the blank paper).
    var fills: [PageFill]? = nil
    /// Shapes added with the Shapes tool.
    var shapes: [PageShape]? = nil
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
