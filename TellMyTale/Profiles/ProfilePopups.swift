//
//  ProfilePopups.swift
//  TellMyTale
//
//  The Main Page popups for child profiles: name and character, Switch or
//  Delete, and "Delete this profile?". Not in the designs; built in the
//  popups' style.
//

import SwiftUI

/// "Who are you?" / "New Profile": the child types their name, picks the kid
/// that stands for them and picks a secret shape, their password for
/// switching to their profile. It sits near the top of the screen so the
/// keyboard doesn't cover the name.
struct ProfileEditorPopup: View {
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    /// The profile being changed, or nil for a new one.
    let profile: ChildProfile?
    /// Kids nobody else has picked (plus this profile's own).
    let characters: [KidCharacter]
    let onClose: () -> Void
    let onSave: (String, KidCharacter, SecretShape) -> Void

    @State private var name: String
    @State private var character: KidCharacter
    @State private var secretShape: SecretShape?
    @FocusState private var isTyping: Bool

    init(
        profile: ChildProfile?,
        characters: [KidCharacter],
        scale: CGFloat,
        onClose: @escaping () -> Void,
        onSave: @escaping (String, KidCharacter, SecretShape) -> Void
    ) {
        self.profile = profile
        self.characters = characters
        self.scale = scale
        self.onClose = onClose
        self.onSave = onSave
        _name = State(initialValue: profile?.name ?? "")
        _character = State(initialValue: profile?.character ?? characters.first ?? .puffs)
        _secretShape = State(initialValue: profile?.secretShape)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSave: Bool { !trimmedName.isEmpty && secretShape != nil }

    private var missing: String {
        switch (trimmedName.isEmpty, secretShape == nil) {
        case (true, true): "Type your name and pick a secret shape first."
        case (true, false): "Type your name first."
        case (false, true): "Pick a secret shape first."
        case (false, false): ""
        }
    }

    var body: some View {
        let field = RoundedRectangle(cornerRadius: 20)

        Popup(
            width: 900,
            padding: EdgeInsets(top: 26, leading: 36, bottom: 32, trailing: 36),
            scale: scale,
            top: 30
        ) {
            VStack(spacing: 20) {
                HStack(spacing: 16) {
                    Text(profile == nil ? "New Profile" : "Who are you?")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)

                    PopupCloseButton(bordered: true, action: onClose)
                }

                HStack(spacing: 14) {
                    // White like the other typing boxes, in Dark Mode too. The
                    // placeholder is ink-muted, 7:1 on white.
                    TextField("Name", text: $name,
                              prompt: Text("Type your name").foregroundStyle(Color.inkMuted))
                        .font(.rounded(30, .bold, maxScale: 1.6))
                        .foregroundStyle(Color.navy900)
                        .tint(Color.navy900)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .focused($isTyping)
                        .submitLabel(.done)
                        .onSubmit { isTyping = false }
                        .onChange(of: name) { _, newName in
                            if newName.count > ChildProfile.maxNameLength {
                                name = String(newName.prefix(ChildProfile.maxNameLength))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .frame(minHeight: 72)
                        .background(field.fill(Color.white))
                        .overlay(field.strokeBorder(Color.navy900, lineWidth: 4))
                        .accessibilityLabel("Your name")

                    PrimaryButton(title: "Save", sidePadding: 40) {
                        if let secretShape { onSave(trimmedName, character, secretShape) }
                    }
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : 0.45)
                    .accessibilityHint(missing)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(characters.count == 1 ? "Your kid" : "Pick your kid")
                        .font(.tileLabel)
                        .foregroundStyle(Color.inkSecondary)
                        .accessibilityAddTraits(.isHeader)

                    HStack(spacing: 12) {
                        ForEach(characters) { option in
                            CharacterButton(character: option, isSelected: option == character) {
                                character = option
                                isTyping = false
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("Pick your secret shape")
                            .font(.tileLabel)
                            .foregroundStyle(Color.inkSecondary)
                            .accessibilityAddTraits(.isHeader)
                        Text("You'll tap it to come back to your profile.")
                            .font(.rounded(17, .semibold))
                            .foregroundStyle(Color.inkSecondary)
                    }

                    HStack(spacing: 10) {
                        ForEach(SecretShape.allCases) { shape in
                            SecretShapeButton(shape: shape, isSelected: shape == secretShape) {
                                secretShape = shape
                                isTyping = false
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

/// One kid to pick. The picked one has an orange edge on a soft orange card.
private struct CharacterButton: View {
    let character: KidCharacter
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22)

        Button(action: action) {
            Image(character.art)
                .resizable()
                .scaledToFit()
                .frame(width: 70, height: 126)
                .frame(width: 100, height: 140)
                .background(shape.fill(isSelected ? Color.selectedFill : Color.surfaceSoft))
                .overlay(shape.strokeBorder(isSelected ? Color.orange500 : Color.outline,
                                            lineWidth: isSelected ? 5 : 3))
                .contentShape(shape)
                .animation(.easeOut(duration: 0.12), value: isSelected)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(character.spokenDescription)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Tapping a child: "Switch to Profile" or "Delete Profile". For the child
/// already using the app, "Edit Profile" takes the place of Switch.
struct ProfileActionsPopup: View {
    let profile: ChildProfile
    let isCurrent: Bool
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    let onClose: () -> Void
    let onSwitch: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        if isPhone {
            phoneBody
        } else {
            padBody
        }
    }

    /// iPhone (page 9 of the iPhone design): the child on the left, their
    /// name and the buttons on the right.
    private var phoneBody: some View {
        Popup(
            width: 660,
            padding: EdgeInsets(top: 28, leading: 40, bottom: 32, trailing: 28),
            scale: scale
        ) {
            HStack(alignment: .center, spacing: 36) {
                Image(profile.character.art)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 130, height: 234)
                    .accessibilityHidden(true)

                VStack(spacing: 18) {
                    Text(profile.hasName ? profile.name : "No name yet")
                        .font(.dialogTitle)
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                        .accessibilityAddTraits(.isHeader)
                    if isCurrent {
                        PrimaryButton(title: "Edit Profile", action: onEdit)
                    } else {
                        PrimaryButton(title: "Switch to Profile", action: onSwitch)
                    }
                    DeleteButton(title: "Delete Profile", action: onDelete)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 20)
            .overlay(alignment: .topTrailing) {
                PopupCloseButton(bordered: true, action: onClose)
                    .offset(x: 4, y: -12)
            }
        }
    }

    private var padBody: some View {
        Popup(
            width: 520,
            padding: EdgeInsets(top: 24, leading: 36, bottom: 36, trailing: 24),
            scale: scale
        ) {
            VStack(spacing: 18) {
                HStack(alignment: .top) {
                    Spacer().frame(width: 52)
                    Image(profile.character.art)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 84, height: 151)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                    PopupCloseButton(bordered: true, action: onClose)
                }

                Text(profile.hasName ? profile.name : "No name yet")
                    .font(.dialogTitle)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.trailing, 12)

                VStack(spacing: 18) {
                    if isCurrent {
                        PrimaryButton(title: "Edit Profile", action: onEdit)
                    } else {
                        PrimaryButton(title: "Switch to Profile", action: onSwitch)
                    }
                    DeleteButton(title: "Delete Profile", action: onDelete)
                }
                .padding(.trailing, 12)
            }
        }
    }
}

/// "Delete this profile?": says how many drawings go with it, since they
/// can't be brought back. Keeping it is the orange button.
struct DeleteProfilePopup: View {
    let profile: ChildProfile
    let storyCount: Int
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    let onKeep: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Popup(
            width: 600,
            padding: EdgeInsets(top: 36, leading: 44, bottom: 40, trailing: 44),
            scale: scale
        ) {
            VStack(spacing: 22) {
                Image(systemName: "trash")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(Color.danger)
                    .frame(width: 84, height: 84)
                    .background(Circle().fill(Color.surfaceSoft))
                    .accessibilityHidden(true)

                Text("Delete \(profile.hasName ? profile.name : "this profile")?")
                    .font(.dialogTitle)
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                Text(message)
                    .font(.rounded(22, .semibold))
                    .foregroundStyle(Color.inkSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 20) {
                    DeleteButton(title: "Delete", action: onDelete)
                    PrimaryButton(title: "Keep It", action: onKeep)
                }
            }
        }
    }

    private var message: String {
        switch storyCount {
        case 0: "This profile will be gone for good."
        case 1: "Their 1 drawing will be deleted too. It can't be brought back."
        default: "Their \(storyCount) drawings will be deleted too. They can't be brought back."
        }
    }
}

/// A white pill with a red trash can and red words (navy pill with coral
/// words in Dark Mode), for deleting.
private struct DeleteButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "trash")
                    .font(.system(size: 20, weight: .bold))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.buttonMedium)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(Color.danger)
        }
        .buttonStyle(DeleteButtonStyle())
    }
}

private struct DeleteButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = Capsule()

        configuration.label
            .padding(.horizontal, 26)
            .padding(.vertical, 8)
            .frame(minHeight: 56)
            .background(shape.fill(Color.surface))
            .overlay(shape.strokeBorder(Color.danger, lineWidth: 3))
            .offset(y: pressed ? 3 : 0)
            .background(shape.fill(Color.stickerShadow).offset(y: 4))
            .contentShape(shape)
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

#Preview("Editor", traits: .landscapeLeft) {
    DesignScaleReader { scale in
        ProfileEditorPopup(profile: nil, characters: KidCharacter.allCases, scale: scale,
                           onClose: {}, onSave: { _, _, _ in })
    }
    .background(Color.screenBackground)
}

#Preview("Switch or Delete", traits: .landscapeLeft) {
    DesignScaleReader { scale in
        ProfileActionsPopup(profile: ChildProfile(name: "Maya", character: .curls), isCurrent: false,
                            scale: scale, onClose: {}, onSwitch: {}, onEdit: {}, onDelete: {})
    }
    .background(Color.screenBackground)
}

#Preview("Delete", traits: .landscapeLeft) {
    DesignScaleReader { scale in
        DeleteProfilePopup(profile: ChildProfile(name: "Maya", character: .curls), storyCount: 4,
                           scale: scale, onKeep: {}, onDelete: {})
    }
    .background(Color.screenBackground)
}
