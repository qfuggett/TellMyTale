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
    /// The child who made it. Nil only for stories saved before profiles
    /// were added; those go to the first profile when the app starts.
    var profileID: UUID? = nil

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

/// Every child's stories, saved on this iPad. `stories` is the current
/// child's; `allStories` is everyone's (For Parents).
@Observable
class StoriesManager {
    private let storageKey = "stories.storage.v1"

    /// Every child's stories.
    private(set) var allStories: [Story] = [] {
        didSet { save() }
    }

    /// The child whose stories `stories` shows, and who new stories belong
    /// to. Set by `ProfilesManager`; nil in previews.
    var profileID: UUID?

    /// The current child's stories. Setting it replaces only theirs.
    var stories: [Story] {
        get { allStories.filter { $0.profileID == profileID } }
        set {
            let owner = profileID
            let mine = newValue.map { story in
                var story = story
                story.profileID = owner
                return story
            }
            allStories = allStories.filter { $0.profileID != owner } + mine
        }
    }

    init() {
        load()
    }

    /// Saves a new story for the current child.
    func add(_ story: Story) {
        var story = story
        story.profileID = profileID
        allStories.append(story)
    }

    /// Saves changes to a story, keeping who made it.
    func update(_ story: Story) {
        if let idx = allStories.firstIndex(where: { $0.id == story.id }) {
            var story = story
            story.profileID = allStories[idx].profileID
            allStories[idx] = story
        }
    }

    /// How many stories a child has.
    func count(for profileID: UUID) -> Int {
        allStories.filter { $0.profileID == profileID }.count
    }

    /// Deletes every story a child made (when their profile is deleted).
    func removeStories(for profileID: UUID) {
        allStories.removeAll { $0.profileID == profileID }
    }

    /// Gives stories saved before profiles were added to `profileID`.
    func adoptUnowned(by profileID: UUID) {
        guard allStories.contains(where: { $0.profileID == nil }) else { return }
        allStories = allStories.map { story in
            var story = story
            if story.profileID == nil { story.profileID = profileID }
            return story
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(allStories)
            UserDefaults.standard.set(data, forKey: storageKey)
        } catch {
            print("Failed to save stories: \(error)")
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return }
        do {
            allStories = try JSONDecoder().decode([Story].self, from: data)
        } catch {
            print("Failed to load stories: \(error)")
            allStories = []
        }
    }
}
