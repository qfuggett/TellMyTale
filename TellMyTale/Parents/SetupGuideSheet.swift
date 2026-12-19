//
//  SetupGuideSheet.swift
//  TellMyTale
//
//  Step-by-step help for the two settings iPad has to do itself: an app
//  can't lock itself in place or silence other apps.
//

import SwiftUI

enum SetupGuide: String, Identifiable {
    /// Guided Access keeps the child in Tell My Tale.
    case guidedAccess
    /// Do Not Disturb silences other apps.
    case doNotDisturb

    var id: String { rawValue }

    var title: String {
        switch self {
        case .guidedAccess: "Keep your child in Tell My Tale"
        case .doNotDisturb: "Quiet other apps while your child draws"
        }
    }

    var intro: String {
        switch self {
        case .guidedAccess:
            "\(Design.deviceName)'s Guided Access locks the \(Design.deviceName) to one app. Your child can't go home or switch apps until you end it."
        case .doNotDisturb:
            "\(Design.deviceName) can turn on Do Not Disturb by itself whenever Tell My Tale opens, and turn it off again when it closes."
        }
    }

    var steps: [String] {
        switch self {
        case .guidedAccess:
            [
                "Open Settings, then Accessibility, then Guided Access, and turn it on.",
                "Tap Passcode Settings and set a Guided Access passcode.",
                Design.isPhoneDevice
                    ? "Come back to Tell My Tale. Triple-click the side button, then tap Start."
                    : "Come back to Tell My Tale. Triple-click the top button (or the Home button), then tap Start.",
            ]
        case .doNotDisturb:
            [
                "Open the Shortcuts app and tap Automation.",
                "Make a new automation: choose App, pick Tell My Tale, select Is Opened, and choose Run Immediately.",
                "Add the Set Focus action and set it to turn Do Not Disturb on.",
                "Make a second automation for Is Closed that turns Do Not Disturb off.",
            ]
        }
    }

    var footnote: String {
        switch self {
        case .guidedAccess:
            "To end Guided Access, triple-click the same button and enter your passcode."
        case .doNotDisturb:
            "For a quick break, you can also open Control Center and turn on Do Not Disturb before handing over the \(Design.deviceName)."
        }
    }
}

struct SetupGuideSheet: View {
    let guide: SetupGuide
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(guide.intro)
                        .font(.parent(.body, .medium))
                        .foregroundStyle(Color.inkSecondary)

                    ForEach(Array(guide.steps.enumerated()), id: \.offset) { number, step in
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text("\(number + 1)")
                                .font(.parent(.headline, .heavy))
                                .foregroundStyle(Color.ink)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(Color.selectedFill))
                                .overlay(Circle().strokeBorder(Color.outline, lineWidth: 2))
                                .accessibilityHidden(true)
                            Text(step)
                                .font(.parent(.body, .semibold))
                                .foregroundStyle(Color.ink)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Step \(number + 1): \(step)")
                    }

                    Text(guide.footnote)
                        .font(.parent(.callout, .medium))
                        .foregroundStyle(Color.inkSecondary)
                }
                .padding(28)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.sheetBackground)
            .navigationTitle(guide.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.parent(.body, .bold))
                }
            }
        }
    }
}

#Preview {
    SetupGuideSheet(guide: .guidedAccess)
}
