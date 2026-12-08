//
//  MainPageView.swift
//  TellMyTale
//
//  The home screen: title banner, the app tiles in two rows (the children's
//  profiles share the second row with For Parents) and decorative doodles.
//  Layout follows Screen specs → 1. Main Page (positions in design points).
//

import SwiftUI

struct MainPageView: View {
    var onOpenSketchpad: () -> Void = {}
    var onOpenColoringBook: () -> Void = {}
    var onOpenMyStories: () -> Void = {}
    var onOpenForParents: () -> Void = {}

    @Environment(ProfilesManager.self) private var profiles
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var popup: ProfilePopup?

    /// The profile popups, one at a time.
    private enum ProfilePopup {
        case create
        case edit(ChildProfile)
        case actions(ChildProfile)
        /// Switching to a child asks for their secret shape.
        case secretShape(ChildProfile)
        /// The parent password, before deleting, for a forgotten secret
        /// shape, or made before the first new profile.
        case parentPassword(ParentStep)
        case confirmDelete(ChildProfile)
    }

    /// What the parent password unlocks.
    private enum ParentStep {
        case newProfile
        case delete(ChildProfile)
        case switchTo(ChildProfile)
    }

    var body: some View {
        DesignScreen { scale in
            DottedBackground(fill: .screenBackground, dot: .screenDot, spacing: 28, diameter: 1.6, scale: scale)
        } content: { scale in
            ZStack(alignment: .topLeading) {
                doodles

                // Centered on the screen (x 370 at the default text size),
                // so it stays centered when larger text makes it wider.
                TitleBanner()
                    .frame(width: Design.screenSize.width)
                    .place(x: 0, y: 42)

                // Two rows, so the second moves down when larger text makes
                // a label above taller. At the default text size the second
                // row's tiles sit at y 496, as designed.
                VStack(alignment: .leading, spacing: 86) {
                    // Sketchpad at x 158, Coloring Book at 495, My Stories at 832.
                    HStack(alignment: .top, spacing: 147) {
                        AppTileButton(title: "Sketchpad", art: .tileSketchpad, action: onOpenSketchpad)
                        AppTileButton(title: "Coloring Book", art: .tileColoringBook, action: onOpenColoringBook)
                        AppTileButton(title: "My Stories", art: .tileMyStories, action: onOpenMyStories)
                    }
                    .padding(.leading, 158)

                    // The children from under the "S" of Sketchpad, New
                    // Profile under Coloring Book, For Parents under My Stories.
                    ProfileRowLayout(
                        kidCount: profiles.profiles.count,
                        hasCard: profiles.canAddProfile,
                        firstKidCenter: ProfileRowLayout.sketchpadSCenter(for: typeSize)
                    ) {
                        ForEach(profiles.profiles) { profile in
                            KidButton(profile: profile, isCurrent: profile.id == profiles.currentID) {
                                tapped(profile)
                            }
                        }

                        if profiles.canAddProfile {
                            NewProfileCard(action: addProfileTapped)
                        }

                        AppTileButton(
                            title: "For Parents",
                            art: .tileForParents,
                            style: .settings,
                            tileSize: CGSize(width: 119, height: 115),
                            pillSize: CGSize(width: 137, height: 35),
                            isLocked: true,
                            width: 137,
                            action: onOpenForParents
                        )
                    }
                }
                .place(x: 0, y: 180)
            }
            .designScaled(scale)
            .accessibilityHidden(popup != nil)

            // Popups cover the whole display, not just the design area.
            if let popup {
                profilePopup(popup, scale: scale)
                    .transition(.opacity)
            }
        }
    }

    // MARK: Profiles

    /// The current child without a name goes straight to naming; any other
    /// child offers Switch (or Edit) and Delete.
    private func tapped(_ profile: ChildProfile) {
        if profile.id == profiles.currentID && !profile.hasName {
            show(.edit(profile))
        } else {
            show(.actions(profile))
        }
    }

    /// A grown-up makes the parent password first, if there isn't one yet.
    private func addProfileTapped() {
        show(ParentPassword.isSet ? .create : .parentPassword(.newProfile))
    }

    /// Switches right away for a child without a secret shape yet.
    private func switchTapped(_ profile: ChildProfile) {
        if profile.secretShape == nil {
            switchTo(profile)
        } else {
            show(.secretShape(profile))
        }
    }

    private func switchTo(_ profile: ChildProfile) {
        profiles.switchTo(profile)
        show(nil)
    }

    private func show(_ next: ProfilePopup?) {
        withAnimation(.easeOut(duration: 0.15)) {
            popup = next
        }
    }

    @ViewBuilder
    private func profilePopup(_ popup: ProfilePopup, scale: CGFloat) -> some View {
        switch popup {
        case .create:
            ProfileEditorPopup(
                profile: nil,
                characters: profiles.availableCharacters(for: nil),
                scale: scale,
                onClose: { show(nil) },
                onSave: { name, character, shape in
                    profiles.add(name: name, character: character, secretShape: shape)
                    show(nil)
                }
            )
        case .edit(let profile):
            ProfileEditorPopup(
                profile: profile,
                characters: profiles.availableCharacters(for: profile),
                scale: scale,
                onClose: { show(nil) },
                onSave: { name, character, shape in
                    profiles.update(profile, name: name, character: character, secretShape: shape)
                    show(nil)
                }
            )
        case .actions(let profile):
            ProfileActionsPopup(
                profile: profile,
                isCurrent: profile.id == profiles.currentID,
                scale: scale,
                onClose: { show(nil) },
                onSwitch: { switchTapped(profile) },
                onEdit: { show(.edit(profile)) },
                onDelete: { show(.parentPassword(.delete(profile))) }
            )
        case .secretShape(let profile):
            ShapeLockPopup(
                profile: profile,
                scale: scale,
                onClose: { show(nil) },
                onUnlock: { switchTo(profile) },
                onAskGrownUp: { show(.parentPassword(.switchTo(profile))) }
            )
        case .parentPassword(let step):
            parentPassword(step, scale: scale)
        case .confirmDelete(let profile):
            DeleteProfilePopup(
                profile: profile,
                storyCount: profiles.storyCount(for: profile),
                scale: scale,
                onKeep: { show(nil) },
                onDelete: {
                    profiles.delete(profile)
                    show(nil)
                }
            )
        }
    }

    private func parentPassword(_ step: ParentStep, scale: CGFloat) -> some View {
        let purpose: PasswordGate.Purpose = switch step {
        case .newProfile: .newProfile
        case .delete: .deleteProfile
        case .switchTo: .switchProfile
        }

        return PasswordGate(purpose: purpose, scale: scale) {
            show(nil)
        } onSuccess: {
            switch step {
            case .newProfile: show(.create)
            case .delete(let profile): show(.confirmDelete(profile))
            case .switchTo(let profile): switchTo(profile)
            }
        }
    }

    /// Decorative doodles, hidden from VoiceOver.
    private var doodles: some View {
        ZStack(alignment: .topLeading) {
            doodle(.doodleStar, width: 70, height: 70).place(x: 70, y: 54)
            doodle(.doodleSquiggle, width: 120, height: 50).place(x: 990, y: 70)
            // Centered where the dashed circle was (88, 730), about as big.
            doodle(.doodleRainbow, width: 96, height: 51).place(x: 40, y: 705)
            doodle(.doodleSparkle, width: 56, height: 56).place(x: 1060, y: 710)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func doodle(_ art: ImageResource, width: CGFloat, height: CGFloat) -> some View {
        Image(art)
            .resizable()
            .frame(width: width, height: height)
    }
}

/// "✦ Tell My Tale ✦" on an orange banner with a hard navy shadow. In Dark
/// Mode the banner stays orange and its shadow turns light blue.
private struct TitleBanner: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)

        HStack(spacing: 16) {
            star
            Text("Tell My Tale")
                .font(.appTitle)
                .tracking(0.5)
                .foregroundStyle(Color.navy900)
            star
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 8)
        .frame(minWidth: 440, minHeight: 96)
        .background(shape.fill(Color.orange500))
        .overlay(shape.strokeBorder(Color.navy900, lineWidth: 4))
        .background(shape.fill(Color.logoShadow).offset(y: 7))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tell My Tale")
        .accessibilityAddTraits(.isHeader)
    }

    private var star: some View {
        Image(.bannerStar)
            .resizable()
            .frame(width: 26, height: 26)
    }
}

#Preview(traits: .landscapeLeft) {
    MainPageView()
        .environment(ProfilesManager.preview(names: ["Maya"]))
}

#Preview("Seven profiles", traits: .landscapeLeft) {
    MainPageView()
        .environment(ProfilesManager.preview(names: ["Maya", "Leo", "Sam", "Ava", "Finn", "Noor", "Eli"]))
}

#Preview("Dark Mode", traits: .landscapeLeft) {
    MainPageView()
        .environment(ProfilesManager.preview(names: ["Maya", "Leo", "Sam"]))
        .preferredColorScheme(.dark)
}
