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
    /// The first mood picked. Use `moods` to get all of them.
    var mood: Emotions
    // Optional, so stories saved before these were added still load.
    /// The second and third moods, when the child picked more than one.
    var extraMoods: [Emotions]? = nil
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

    /// The most moods a child can pick for one drawing.
    static let maxMoods = 3

    /// Every mood picked for this drawing (1 to 3), in the order picked.
    var moods: [Emotions] {
        get { [mood] + (extraMoods ?? []) }
        set {
            let picked = Array(newValue.prefix(Self.maxMoods))
            mood = picked.first ?? mood
            let rest = Array(picked.dropFirst())
            extraMoods = rest.isEmpty ? nil : rest
        }
    }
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
