//
//  ForParentsView.swift
//  TellMyTale
//
//  The grown-up settings, reached through the "Grown-ups only" password.
//  Unlike the child screens, this one follows the reader's text size: cards
//  grow taller, and the two columns stack at the largest sizes.
//

import SwiftUI

struct ForParentsView: View {
    /// Leaves settings. They lock again: the next visit asks for the password.
    var onDone: () -> Void = {}

    @Environment(ParentSettings.self) private var settings
    @Environment(StoriesManager.self) private var storiesManager
    @Environment(ProfilesManager.self) private var profiles
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 38

    @State private var guidedAccessIsOn = UIAccessibility.isGuidedAccessEnabled
    @State private var guide: SetupGuide?
    @State private var showingCustomTime = false
    @State private var changingPassword = false
    @State private var passwordChanged = false
    @State private var notificationsBlocked = false
    @State private var choosingDrawings = false

    private let biometry = ParentAuth.biometry
    private static let presetMinutes = [15, 30, 45, 60]

    private var stacksColumns: Bool { typeSize.isAccessibilitySize }

    /// Each child's name for the share picker ("Child 2" before they've named themselves).
    private var childNames: [UUID: String] {
        Dictionary(uniqueKeysWithValues: profiles.profiles.enumerated().map { index, profile in
            (profile.id, profile.hasName ? profile.name : "Child \(index + 1)")
        })
    }

    var body: some View {
        GeometryReader { proxy in
            // iPhone: laid out as on iPad, then shrunk to fit (page 6 of the
            // iPhone design). 1 on iPad.
            let zoom = Design.phoneZoom(for: proxy.size.width)
            ScrollView {
                // Fill the screen when everything fits; scroll when it doesn't.
                FillHeight(height: proxy.size.height / zoom) {
                    VStack(spacing: 22) {
                        header
                        columns
                    }
                    .padding(.horizontal, 30)
                    .padding(.top, 20)
                    .padding(.bottom, 26)
                }
                .zoomedOut(zoom)
            }
        }
        .background {
            DottedBackground(fill: .screenBackground, dot: .screenDot, spacing: 28, diameter: 1.6, scale: 1)
                .ignoresSafeArea()
        }
        .statusBarHidden()
        .overlay {
            if changingPassword {
                DesignScaleReader { scale in
                    PasswordGate(purpose: .changePassword, scale: scale) {
                        setChangingPassword(false)
                    } onSuccess: {
                        setChangingPassword(false)
                        passwordChanged = true
                    }
                }
                .transition(.opacity)
            }
        }
        .sheet(item: $guide) { SetupGuideSheet(guide: $0) }
        .alert("Parent password changed", isPresented: $passwordChanged) {
            Button("OK") {}
        }
        .alert("Notifications are off for Tell My Tale", isPresented: $notificationsBlocked) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("To get the daily drawing reminder, allow notifications for Tell My Tale in Settings.")
        }
        .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.guidedAccessStatusDidChangeNotification)) { _ in
            guidedAccessIsOn = UIAccessibility.isGuidedAccessEnabled
        }
        .onChange(of: settings.childCanLeaveApp) { _, canLeave in
            if !canLeave && !guidedAccessIsOn { guide = .guidedAccess }
        }
        .onChange(of: settings.silenceOtherNotifications) { _, silence in
            if silence { guide = .doNotDisturb }
        }
        .onChange(of: settings.drawingReminderOn) { _, isOn in
            updateReminder(isOn)
        }
        .sheet(isPresented: $choosingDrawings) {
            ShareDrawingsSheet(stories: storiesManager.allStories, childNames: childNames)
                .presentationSizing(.page)
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        if typeSize >= .xxLarge {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    doneButton
                    Spacer(minLength: 12)
                    lockReminder
                }
                title
            }
        } else {
            ZStack {
                title
                HStack {
                    doneButton
                    Spacer()
                    lockReminder
                }
            }
        }
    }

    private var doneButton: some View {
        PillButton(title: "Done", systemImage: "chevron.left", action: onDone)
            .accessibilityHint("Locks settings.")
    }

    private var title: some View {
        HStack(spacing: 12) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: titleSize * 0.84, weight: .semibold))
                .foregroundStyle(Color.gear)
                .accessibilityHidden(true)
            Text("For Parents")
                .font(.roundedFixed(titleSize, .heavy))  // titleSize is already a @ScaledMetric
                .foregroundStyle(Color.ink)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Information, not a control.
    private var lockReminder: some View {
        Label("Locks again when you tap Done", systemImage: "lock.fill")
            .font(.parent(.subheadline, .bold))
            .foregroundStyle(Color.inkSecondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Capsule().fill(Color.surface))
            .overlay(Capsule().strokeBorder(Color.divider, lineWidth: 2))
    }

    // MARK: - Columns

    private var columns: some View {
        let layout = stacksColumns
            ? AnyLayout(VStackLayout(spacing: 22))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 26))

        return layout {
            VStack(spacing: 22) {
                leaveAppCard
                timeLimitCard
                notificationsCard
            }
            moreSettingsCard
                .frame(width: stacksColumns ? nil : 420)
        }
        .frame(maxHeight: stacksColumns ? nil : .infinity, alignment: .top)
    }

    private var leaveAppCard: some View {
        @Bindable var settings = settings
        let status = if settings.childCanLeaveApp {
            "Status: On · can leave the app"
        } else if guidedAccessIsOn {
            "Status: Off · stays in the app"
        } else {
            "Status: Off · needs Guided Access to work"
        }

        return SettingsCard(fillsHeight: !stacksColumns) {
            HStack(alignment: .top, spacing: 16) {
                SettingIcon(art: .accented("rectangle.portrait.and.arrow.right"))
                VStack(alignment: .leading, spacing: 6) {
                    SwitchArea(
                        title: "Let my child leave the app",
                        hint: "When off, \(Design.deviceName)'s Guided Access keeps your child in Tell My Tale.",
                        isOn: $settings.childCanLeaveApp
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            cardTitle("Let my child leave the app", isOn: settings.childCanLeaveApp)
                            cardText("Off: your child stays in Tell My Tale. \(Design.deviceName)'s Guided Access blocks going home and switching apps until you unlock it.")
                            statusText(status)
                        }
                    }
                    SetupLink(title: "How to set up Guided Access") { guide = .guidedAccess }
                }
            }
        }
    }

    private var timeLimitCard: some View {
        @Bindable var settings = settings
        let isCustom = !Self.presetMinutes.contains(settings.timeLimitMinutes)

        return SettingsCard(fillsHeight: !stacksColumns) {
            HStack(alignment: .top, spacing: 16) {
                SettingIcon(art: .accented("timer"))
                VStack(alignment: .leading, spacing: 14) {
                    SwitchArea(
                        title: "Daily time limit",
                        hint: "Limits drawing to \(Self.spokenMinutes(settings.timeLimitMinutes)) a day.",
                        isOn: $settings.timeLimitOn
                    ) {
                        cardTitle("Daily time limit", isOn: settings.timeLimitOn)
                    }

                    FlowLayout(spacing: 10) {
                        ForEach(Self.presetMinutes, id: \.self) { minutes in
                            TimeChip(
                                title: minutes == 60 ? "1 hour" : "\(minutes) min",
                                accessibilityName: Self.spokenMinutes(minutes),
                                isSelected: settings.timeLimitMinutes == minutes
                            ) {
                                settings.timeLimitMinutes = minutes
                            }
                        }
                        TimeChip(
                            title: isCustom ? Self.shortMinutes(settings.timeLimitMinutes) : "Custom",
                            accessibilityName: isCustom
                                ? "Custom, \(Self.spokenMinutes(settings.timeLimitMinutes))"
                                : "Custom",
                            isSelected: isCustom
                        ) {
                            showingCustomTime = true
                        }
                        .popover(isPresented: $showingCustomTime) {
                            CustomTimePicker(minutes: $settings.timeLimitMinutes)
                        }
                    }
                    .disabled(!settings.timeLimitOn)
                    .opacity(settings.timeLimitOn ? 1 : 0.45)

                    cardText("A friendly 2-minute warning appears first. When time is up, the drawing saves itself and the app asks for your password.")
                }
            }
        }
    }

    private var notificationsCard: some View {
        @Bindable var settings = settings
        let status = settings.silenceOtherNotifications
            ? "Status: On · uses Do Not Disturb"
            : "Status: Off · other apps can interrupt"

        return SettingsCard(fillsHeight: !stacksColumns) {
            HStack(alignment: .top, spacing: 16) {
                SettingIcon(art: .accented("bell.slash"))
                VStack(alignment: .leading, spacing: 6) {
                    SwitchArea(
                        title: "Turn off other notifications",
                        hint: "Uses \(Design.deviceName)'s Do Not Disturb while your child draws.",
                        isOn: $settings.silenceOtherNotifications
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            cardTitle("Turn off other notifications", isOn: settings.silenceOtherNotifications)
                            cardText("Hides banners, sounds and badges from other apps while your child is drawing, so nothing breaks their train of thought. Uses \(Design.deviceName)'s Do Not Disturb.")
                            statusText(status)
                        }
                    }
                    SetupLink(title: "How to set up Do Not Disturb") { guide = .doNotDisturb }
                }
            }
        }
    }

    private var moreSettingsCard: some View {
        @Bindable var settings = settings

        return SettingsCard(fillsHeight: !stacksColumns) {
            VStack(alignment: .leading, spacing: 0) {
                Text("More settings")
                    .font(.parent(.title2, .heavy))
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 6)

                SwitchRow(
                    icon: .symbol("moon.fill"),
                    title: "Bedtime lock",
                    subtitle: "Locks after \(ParentSettings.clockTime(settings.bedtimeMinutes))",
                    isOn: $settings.bedtimeLockOn
                )
                RowDivider()
                SwitchRow(
                    icon: .image(.moodHappy),
                    title: "Mood check-in",
                    subtitle: "Ask how they feel before drawing",
                    isOn: $settings.moodCheckInOn
                )
                RowDivider()
                SwitchRow(
                    icon: .accented("bell.badge"),
                    title: "Drawing reminder",
                    subtitle: "Daily at \(ParentSettings.clockTime(settings.reminderMinutes))",
                    isOn: $settings.drawingReminderOn
                )
                RowDivider()
                shareRow
                RowDivider()
                Button {
                    setChangingPassword(true)
                } label: {
                    ChevronRowLabel(
                        icon: .symbol("key.horizontal"),
                        title: "Change parent password",
                        subtitle: biometry.map { "Or unlock with \($0.name)" } ?? "6 numbers only grown-ups know"
                    )
                }
                .buttonStyle(PressFadeStyle())
            }
        }
    }

    /// Opens a picker of the saved drawings; the parent shares only the
    /// ones they choose.
    @ViewBuilder
    private var shareRow: some View {
        if !storiesManager.allStories.contains(where: { $0.artImage != nil }) {
            ChevronRowLabel(
                icon: .symbol("square.and.arrow.up"),
                title: "Share the storybook",
                subtitle: "No saved drawings yet"
            )
            .opacity(0.5)
            .accessibilityElement(children: .combine)
        } else {
            Button {
                choosingDrawings = true
            } label: {
                ChevronRowLabel(
                    icon: .symbol("square.and.arrow.up"),
                    title: "Share the storybook",
                    subtitle: "Pick drawings to save to Photos or send to family"
                )
            }
            .buttonStyle(PressFadeStyle())
        }
    }

    // MARK: - Text styles

    private func cardTitle(_ text: String, isOn: Bool) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(text)
                .font(.parent(.title2, .heavy))
                .foregroundStyle(Color.ink)
            Spacer(minLength: 0)
            BrandSwitch(isOn: isOn)
        }
    }

    private func cardText(_ text: String) -> some View {
        Text(text)
            .font(.parent(.callout, .medium))
            .foregroundStyle(Color.inkSecondary)
    }

    private func statusText(_ text: String) -> some View {
        Text(text)
            .font(.parent(.subheadline, .bold))
            .foregroundStyle(Color.ink)
    }

    // MARK: - Actions

    private func setChangingPassword(_ shown: Bool) {
        withAnimation(.easeOut(duration: 0.2)) { changingPassword = shown }
    }

    private func updateReminder(_ isOn: Bool) {
        guard isOn else {
            DrawingReminder.cancel()
            return
        }
        Task {
            if !(await DrawingReminder.schedule(atMinutes: settings.reminderMinutes)) {
                settings.drawingReminderOn = false
                notificationsBlocked = true
            }
        }
    }

    /// "30 minutes", "1 hour", "1 hour 15 minutes". Spelled out for VoiceOver.
    static func spokenMinutes(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .wide))
    }

    /// "20 min", "1 hr 15 min".
    static func shortMinutes(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

/// Picks a custom daily time limit, in 5-minute steps up to 3 hours.
private struct CustomTimePicker: View {
    @Binding var minutes: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 8) {
            Text("Daily time limit")
                .font(.parent(.headline, .bold))
                .foregroundStyle(Color.ink)
            Picker("Daily time limit", selection: $minutes) {
                ForEach(Array(stride(from: 5, through: 180, by: 5)), id: \.self) { value in
                    Text(ForParentsView.spokenMinutes(value)).tag(value)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: 260)
            Button("Done") { dismiss() }
                .font(.parent(.body, .bold))
                .frame(minHeight: 44)
        }
        .padding(20)
        .presentationCompactAdaptation(.popover)
    }
}

#Preview(traits: .landscapeLeft) {
    ForParentsView()
        .environment(ParentSettings())
        .environment(StoriesManager())
        .environment(ProfilesManager.preview(names: ["Maya", "Leo"]))
}

#Preview("Dark Mode", traits: .landscapeLeft) {
    ForParentsView()
        .environment(ParentSettings())
        .environment(StoriesManager())
        .environment(ProfilesManager.preview(names: ["Maya", "Leo"]))
        .preferredColorScheme(.dark)
}
