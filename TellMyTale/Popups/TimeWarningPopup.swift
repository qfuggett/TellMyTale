//
//  TimeWarningPopup.swift
//  TellMyTale
//
//  The friendly heads-up shortly before drawing locks for the Daily time
//  limit or bedtime. Not in the designs; built in the popups' style.
//

import SwiftUI

struct TimeWarningPopup: View {
    let minutesLeft: Int
    /// The design scale, from `DesignScreen`.
    let scale: CGFloat
    let onDismiss: () -> Void

    var body: some View {
        Popup(
            width: 560,
            padding: EdgeInsets(top: 36, leading: 44, bottom: 40, trailing: 44),
            scale: scale,
            onTapOutside: onDismiss
        ) {
            VStack(spacing: 22) {
                Image(systemName: "timer")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 84, height: 84)
                    .background(Circle().fill(Color.surfaceSoft))
                    .accessibilityHidden(true)

                Text(minutesLeft == 1 ? "1 more minute!" : "\(minutesLeft) more minutes!")
                    .font(.dialogTitle)
                    .foregroundStyle(Color.ink)
                    .accessibilityAddTraits(.isHeader)

                Text("Time to finish your drawing.")
                    .font(.rounded(22, .semibold))
                    .foregroundStyle(Color.inkSecondary)

                PrimaryButton(title: "Okay!", action: onDismiss)
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    DesignScaleReader { scale in
        TimeWarningPopup(minutesLeft: 2, scale: scale, onDismiss: {})
    }
    .background(Color.deskBackground)
}
