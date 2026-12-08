//
//  ProfilesManager.swift
//  TellMyTale
//
//  Child profiles: up to seven children share the iPad, each shown on the
//  Main Page as one of the seven kid characters and each with their own
//  stories. Saved on this iPad only; there are no accounts or passwords.
//

import SwiftUI

/// One child using the app.
struct ChildProfile: Identifiable, Codable, Equatable {
    var id = UUID()
    /// Empty until the child names themselves: the first profile starts
    /// without a name.
    var name: String = ""
    var character: KidCharacter
    var created: Date = .now
    /// The child's password, asked for when switching to them. Nil until
    /// they pick one (then switching doesn't ask).
    var secretShape: SecretShape? = nil

    var hasName: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    /// The name, or "Me" while there isn't one, for VoiceOver.
    var spokenName: String { hasName ? name : "Me" }

    /// Names are short so they fit the pill under the character.
    static let maxNameLength = 12
}

/// The seven kids a child can pick to stand for them. Each profile has a
/// different one.
enum KidCharacter: Int, Codable, CaseIterable, Identifiable {
    case puffs = 1, bob, flatTop, longHair, curls, hijab, glasses

    var id: Int { rawValue }

    var art: ImageResource {
        switch self {
        case .puffs: .kid1
        case .bob: .kid2
        case .flatTop: .kid3
        case .longHair: .kid4
        case .curls: .kid5
        case .hijab: .kid6
        case .glasses: .kid7
        }
    }

    /// What the kid looks like, for VoiceOver.
    var spokenDescription: String {
        switch self {
        case .puffs: "Kid with hair puffs and a yellow dress"
        case .bob: "Kid with brown hair and a blue shirt"
        case .flatTop: "Kid with short hair and an orange shirt"
        case .longHair: "Kid with long black hair and a purple shirt"
        case .curls: "Kid with curly red hair and a green shirt"
        case .hijab: "Kid with a teal headscarf and a coral dress"
        case .glasses: "Kid with glasses and a red shirt"
        }
    }
}

@Observable
final class ProfilesManager {
    static let maxProfiles = 7

    private let profilesKey = "profiles.storage.v1"
    private let currentKey = "profiles.current.v1"
    private let defaults: UserDefaults
    private let stories: StoriesManager

    /// Oldest first, the order they stand in on the Main Page.
    private(set) var profiles: [ChildProfile] = [] {
        didSet { saveProfiles() }
    }

    /// The child using the app now.
    private(set) var currentID: UUID {
        didSet {
            defaults.set(currentID.uuidString, forKey: currentKey)
            stories.profileID = currentID
        }
    }

    /// Loads the saved profiles. On first launch there's one profile, with no
    /// name yet, which also gets any stories saved before profiles existed.
    init(stories: StoriesManager, defaults: UserDefaults = .standard) {
        self.stories = stories
        self.defaults = defaults

        var loaded: [ChildProfile] = []
        if let data = defaults.data(forKey: profilesKey) {
            do {
                loaded = try JSONDecoder().decode([ChildProfile].self, from: data)
            } catch {
                print("Failed to load profiles: \(error)")
            }
        }
        if loaded.isEmpty {
            loaded = [ChildProfile(character: .puffs)]
        }

        let savedCurrent = defaults.string(forKey: currentKey).flatMap(UUID.init(uuidString:))
        let current = loaded.first { $0.id == savedCurrent } ?? loaded[0]

        profiles = loaded
        currentID = current.id
        saveProfiles()
        defaults.set(current.id.uuidString, forKey: currentKey)

        stories.adoptUnowned(by: loaded[0].id)
        stories.profileID = current.id
    }

    var current: ChildProfile {
        profiles.first { $0.id == currentID } ?? profiles[0]
    }

    var canAddProfile: Bool { profiles.count < Self.maxProfiles }

    /// Characters nobody has picked yet, plus `profile`'s own (when changing it).
    func availableCharacters(for profile: ChildProfile?) -> [KidCharacter] {
        let taken = Set(profiles.filter { $0.id != profile?.id }.map(\.character))
        return KidCharacter.allCases.filter { !taken.contains($0) }
    }

    /// Adds a child and switches to them.
    @discardableResult
    func add(name: String, character: KidCharacter, secretShape: SecretShape?) -> ChildProfile? {
        guard canAddProfile else { return nil }
        let profile = ChildProfile(name: Self.cleaned(name), character: character, secretShape: secretShape)
        profiles.append(profile)
        currentID = profile.id
        return profile
    }

    /// Changes a child's name, character or secret shape.
    func update(_ profile: ChildProfile, name: String, character: KidCharacter, secretShape: SecretShape?) {
        guard let idx = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        var changed = profiles[idx]
        changed.name = Self.cleaned(name)
        changed.character = character
        changed.secretShape = secretShape
        profiles[idx] = changed
    }

    func switchTo(_ profile: ChildProfile) {
        guard profiles.contains(where: { $0.id == profile.id }) else { return }
        currentID = profile.id
    }

    /// How many stories a child has saved.
    func storyCount(for profile: ChildProfile) -> Int {
        stories.count(for: profile.id)
    }

    /// Deletes a child and all their stories. When it was the only child, a
    /// new unnamed one takes their place, as on first launch.
    func delete(_ profile: ChildProfile) {
        guard let idx = profiles.firstIndex(where: { $0.id == profile.id }) else { return }
        stories.removeStories(for: profile.id)

        var remaining = profiles
        remaining.remove(at: idx)
        if remaining.isEmpty {
            remaining = [ChildProfile(character: .puffs)]
        }
        profiles = remaining
        if !remaining.contains(where: { $0.id == currentID }) {
            currentID = remaining[0].id
        }
    }

    /// For previews: children with these names, saved apart from the app's
    /// own profiles. The first one is current. No names gives the first-launch
    /// state: one child without a name.
    static func preview(names: [String] = [], stories: StoriesManager = StoriesManager()) -> ProfilesManager {
        let suite = "preview.profiles"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let manager = ProfilesManager(stories: stories, defaults: defaults)
        let first = manager.current
        for (index, name) in names.enumerated() {
            let shape = SecretShape.allCases[index % SecretShape.allCases.count]
            if index == 0 {
                manager.update(first, name: name, character: first.character, secretShape: shape)
            } else {
                manager.add(name: name, character: manager.availableCharacters(for: nil)[0], secretShape: shape)
            }
        }
        manager.switchTo(manager.profiles[0])
        return manager
    }

    private static func cleaned(_ name: String) -> String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(ChildProfile.maxNameLength))
    }

    private func saveProfiles() {
        do {
            defaults.set(try JSONEncoder().encode(profiles), forKey: profilesKey)
        } catch {
            print("Failed to save profiles: \(error)")
        }
    }
}
