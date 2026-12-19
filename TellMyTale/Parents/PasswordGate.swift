//
//  PasswordGate.swift
//  TellMyTale
//
//  "Grown-ups only": the parent password popup. It guards For Parents and
//  deleting a child's profile, unlocks drawing after the time limit or at
//  bedtime, and lets a child who forgot their secret shape into their
//  profile. The first time (also before the first new profile), it has the
//  grown-up make the password; it also changes and resets it.
//

import SwiftUI

struct PasswordGate: View {
    enum Purpose {
        case openSettings, timeUp, bedtime, changePassword
        /// Before adding a child, when there's no parent password yet.
        case newProfile
        case deleteProfile
        /// A child forgot their secret shape.
        case switchProfile
    }

    let purpose: Purpose
    /// The design scale, from `DesignScreen` or `DesignScaleReader`.
    let scale: CGFloat
    let onCancel: () -> Void
    let onSuccess: () -> Void

    private enum Step: Equatable {
        case enter
        case pickNew
        case confirmNew(String)
    }

    @State private var step: Step
    @State private var digits = ""
    /// Replaces the instruction after a wrong or mismatched password.
    @State private var problem: String?
    @State private var wrongTries = 0
    @State private var isLockedOut = false
    @State private var isChecking = false
    @State private var isResetting = false
    @State private var shakes: CGFloat = 0
    @FocusState private var hasKeyboardFocus: Bool
    @PhoneLayout private var isPhone

    private let biometry = ParentAuth.biometry
    private static let maxWrongTries = 5
    /// A keypad key: a little bigger on iPhone (page 5 of the iPhone design).
    private var keySize: CGFloat { isPhone ? 80 : 72 }

    init(
        purpose: Purpose,
        scale: CGFloat,
        onCancel: @escaping () -> Void,
        onSuccess: @escaping () -> Void
    ) {
        self.purpose = purpose
        self.scale = scale
        self.onCancel = onCancel
        self.onSuccess = onSuccess
        _step = State(initialValue: ParentPassword.isSet ? .enter : .pickNew)
    }

    var body: some View {
        card
            // A hardware keyboard can type the digits too.
            .focusable()
            .focused($hasKeyboardFocus)
            .focusEffectDisabled()
            .onKeyPress(characters: .decimalDigits, phases: .down) { key in
                press(String(key.characters.prefix(1)))
                return .handled
            }
            .onKeyPress(.delete, phases: .down) { _ in
                deleteLast()
                return .handled
            }
            .onKeyPress(.escape, phases: .down) { _ in
                onCancel()
                return .handled
            }
            .onAppear { hasKeyboardFocus = true }
    }

    @ViewBuilder
    private var card: some View {
        if isPhone {
            phoneCard
        } else {
            padCard
        }
    }

    /// iPhone (page 5 of the iPhone design): the lock, words and dots on
    /// the left, the keypad on the right, so it fits the short screen.
    private var phoneCard: some View {
        Popup(
            width: 880,
            padding: EdgeInsets(top: 34, leading: 40, bottom: 26, trailing: 84),
            scale: scale
        ) {
            HStack(alignment: .center, spacing: 36) {
                VStack(spacing: 0) {
                    lockBadge

                    Text("Grown-ups only")
                        .font(.rounded(34, .heavy))
                        .foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center)
                        .padding(.top, 18)
                        .accessibilityAddTraits(.isHeader)

                    Text(problem ?? instruction)
                        .font(.rounded(18, .semibold))
                        .foregroundStyle(problem == nil ? Color.inkSecondary : Color.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)

                    dots
                        .modifier(Shake(amount: shakes))
                        .padding(.top, 24)

                    forgotPassword
                        .padding(.top, 10)
                }
                .frame(maxWidth: .infinity)

                keypad
            }
            .overlay(alignment: .topTrailing) {
                PopupCloseButton(bordered: true, action: onCancel)
                    .accessibilityLabel("Cancel")
                    .offset(x: 70, y: -20)
            }
        }
    }

    private var padCard: some View {
        Popup(
            width: 516,
            padding: EdgeInsets(top: 32, leading: 40, bottom: 16, trailing: 40),
            scale: scale
        ) {
            VStack(spacing: 0) {
                lockBadge

                Text("Grown-ups only")
                    .font(.rounded(34, .heavy))
                    .foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center)
                    .padding(.top, 18)
                    .accessibilityAddTraits(.isHeader)

                Text(problem ?? instruction)
                    .font(.rounded(18, .semibold))
                    .foregroundStyle(problem == nil ? Color.inkSecondary : Color.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)

                dots
                    .modifier(Shake(amount: shakes))
                    .padding(.top, 24)

                keypad
                    .padding(.top, 24)

                forgotPassword
                    .padding(.top, 6)
            }
            // Full card width, so the close button stays put when the
            // message underneath the title gets shorter.
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topTrailing) {
                // 24 pt from the card's outer edge.
                PopupCloseButton(bordered: true, action: onCancel)
                    .accessibilityLabel("Cancel")
                    .offset(x: 20, y: -12)
            }
        }
    }

    // MARK: - Text

    private var instruction: String {
        switch step {
        case .enter:
            switch purpose {
            case .openSettings: "Enter your parent password to open settings."
            case .timeUp: "Drawing time is up for today. Enter your parent password to add 15 minutes."
            case .bedtime: "It's bedtime. Enter your parent password to add 15 minutes."
            case .changePassword: "Enter your current parent password."
            case .newProfile: "Enter your parent password to add a child."
            case .deleteProfile: "Enter your parent password to delete this profile and its drawings."
            case .switchProfile: "Enter your parent password to switch to this child's profile."
            }
        case .pickNew:
            if purpose == .changePassword || isResetting {
                "Pick 6 new numbers."
            } else if purpose == .newProfile {
                "Before adding a child, a grown-up makes a parent password: pick 6 numbers only grown-ups know."
            } else {
                "Make a parent password: pick 6 numbers only grown-ups know."
            }
        case .confirmNew:
            "Type the same 6 numbers again."
        }
    }

    // MARK: - Pieces

    private var lockBadge: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 26, weight: .bold))
            .foregroundStyle(Color.navy900)
            .frame(width: 64, height: 64)
            .background(Circle().fill(Color.orange500))
            .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 4))
            .background(Circle().fill(Color.stickerShadow).offset(y: 4))
            .accessibilityHidden(true)
    }

    /// Navy ring + fill, so they read without color (sky-blue ring and pale
/// fill in Dark Mode).
    private var dots: some View {
        HStack(spacing: 12) {
            ForEach(0..<ParentPassword.length, id: \.self) { index in
                Circle()
                    .fill(index < digits.count ? Color.ink : Color.surface)
                    .overlay(Circle().strokeBorder(Color.outline, lineWidth: 2.5))
                    .frame(width: 16, height: 16)
            }
        }
        // Never speak the digits.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Password")
        .accessibilityValue("\(digits.count) of \(ParentPassword.length) digits entered")
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var keypad: some View {
        Grid(horizontalSpacing: 22, verticalSpacing: 12) {
            ForEach([["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"]], id: \.self) { row in
                GridRow {
                    ForEach(row, id: \.self) { digit in
                        digitKey(digit)
                    }
                }
            }
            GridRow {
                biometryKey
                digitKey("0")
                iconKey("delete.left", size: 30, label: "Delete", action: deleteLast)
            }
        }
        .disabled(isLockedOut || isChecking)
        .opacity(isLockedOut ? 0.4 : 1)
    }

    private func digitKey(_ digit: String) -> some View {
        Button(digit) { press(digit) }
            .buttonStyle(KeypadKeyStyle(keySize: keySize))
            .accessibilityAddTraits(.isKeyboardKey)
    }

    @ViewBuilder
    private var biometryKey: some View {
        if step == .enter, let biometry {
            iconKey(biometry.symbol, size: 34, label: "Use \(biometry.name)") {
                Task {
                    if await ParentAuth.unlockWithBiometrics() { passed() }
                }
            }
        } else {
            Color.clear
                .frame(width: keySize, height: keySize)
                .accessibilityHidden(true)
        }
    }

    private func iconKey(
        _ symbol: String,
        size: CGFloat,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(Color.ink)
                .frame(width: keySize, height: keySize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private var forgotPassword: some View {
        if step == .enter {
            Button("Forgot password?", action: resetWithDevicePasscode)
                .font(.rounded(16, .bold))
                .underline()
                .foregroundStyle(Color.ink)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .buttonStyle(.plain)
                .accessibilityRemoveTraits(.isButton)
                .accessibilityAddTraits(.isLink)
        } else {
            // Keeps the card the same height on every step.
            Color.clear.frame(height: 44)
        }
    }

    // MARK: - Actions

    private func press(_ digit: String) {
        guard !digit.isEmpty, digits.count < ParentPassword.length, !isLockedOut, !isChecking else { return }
        problem = nil
        digits += digit
        if digits.count == ParentPassword.length { submit() }
    }

    private func deleteLast() {
        guard !digits.isEmpty, !isChecking else { return }
        digits.removeLast()
    }

    private func submit() {
        let entered = digits
        isChecking = true
        Task {
            // Let the last dot fill in before moving on.
            try? await Task.sleep(for: .milliseconds(250))
            isChecking = false

            switch step {
            case .enter:
                if ParentPassword.matches(entered) {
                    wrongTries = 0
                    passed()
                } else {
                    wrongTries += 1
                    if wrongTries >= Self.maxWrongTries {
                        lockOut()
                    } else {
                        fail("That's not it. Try again.")
                    }
                }
            case .pickNew:
                digits = ""
                step = .confirmNew(entered)
            case .confirmNew(let first):
                if entered != first {
                    step = .pickNew
                    fail("Those didn't match. Pick 6 numbers again.")
                } else if ParentPassword.set(entered) {
                    onSuccess()
                } else {
                    step = .pickNew
                    fail("The password couldn't be saved. Try again.")
                }
            }
        }
    }

    /// The right password (or Face ID) was given.
    private func passed() {
        if purpose == .changePassword {
            digits = ""
            step = .pickNew
        } else {
            onSuccess()
        }
    }

    private func fail(_ message: String) {
        digits = ""
        problem = message
        withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        AccessibilityNotification.Announcement(message).post()
    }

    private func lockOut() {
        let message = "Too many tries. Wait 30 seconds."
        digits = ""
        isLockedOut = true
        problem = message
        withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        AccessibilityNotification.Announcement(message).post()
        Task {
            try? await Task.sleep(for: .seconds(30))
            isLockedOut = false
            wrongTries = 0
            problem = nil
        }
    }

    private func resetWithDevicePasscode() {
        Task {
            switch await ParentAuth.confirmDeviceOwner() {
            case .confirmed:
                isResetting = true
                isLockedOut = false
                wrongTries = 0
                digits = ""
                problem = nil
                step = .pickNew
            case .noPasscode:
                problem = "To reset it, this \(Design.deviceName) needs a passcode. Add one in Settings first."
            case .cancelled:
                break
            }
        }
    }
}

/// A 72 pt round number key: sky-050 with a 3 pt navy edge (dark surface
/// with a sky-blue edge in Dark Mode).
private struct KeypadKeyStyle: ButtonStyle {
    /// From `PasswordGate`: bigger on iPhone.
    let keySize: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            // Grows with the text size, but stays inside the 72 pt key.
            .font(.rounded(30, .bold, maxScale: 1.5))
            .foregroundStyle(Color.ink)
            .frame(width: keySize, height: keySize)
            .background(Circle().fill(configuration.isPressed ? Color.selectedFill : Color.surfaceSoft))
            .overlay(Circle().strokeBorder(Color.outline, lineWidth: 3))
            .contentShape(Circle())
    }
}

/// Shakes side to side once for each whole step of `amount`.
struct Shake: GeometryEffect {
    var amount: CGFloat

    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(amount * .pi * 6), y: 0))
    }
}

#Preview(traits: .landscapeLeft) {
    DesignScaleReader { scale in
        PasswordGate(purpose: .openSettings, scale: scale, onCancel: {}, onSuccess: {})
    }
    .background(Color.screenBackground)
}
