//
//  SettingsControls.swift
//  TellMyTale
//
//  Building blocks for the For Parents screen: cards, switch rows, the
//  brand switch, time chips and a wrapping layout for them.
//

import SwiftUI

/// A white card with a 4 pt navy edge and a hard navy shadow (navy with a
/// sky-blue edge in Dark Mode).
struct SettingsCard<Content: View>: View {
    /// Stretch to the height offered, as on the two-column layout.
    var fillsHeight = false
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 30, style: .continuous)

        content
            // Text never truncates; the card grows (and the page scrolls) instead.
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
            .frame(maxWidth: .infinity, maxHeight: fillsHeight ? .infinity : nil, alignment: .topLeading)
            .background(shape.fill(Color.surface))
            .overlay(shape.strokeBorder(Color.outline, lineWidth: 4))
            .background(shape.fill(Color.stickerShadow).offset(y: 5))
    }
}

/// The icon in a pale circle at the start of a card or row.
struct SettingIcon: View {
    enum Art {
        /// A navy SF Symbol.
        case symbol(String)
        /// A two-layer SF Symbol: navy, with its accent layer (an arrow, a
        /// slash, a badge) in orange.
        case accented(String)
        case image(ImageResource)
    }

    let art: Art
    var size: CGFloat = 48

    /// Grows with the text size, but not so far that it crowds the text.
    @ScaledMetric(relativeTo: .headline) private var textScale: CGFloat = 1

    var body: some View {
        let side = size * min(textScale, 1.6)

        Group {
            switch art {
            case .symbol(let name):
                Image(systemName: name)
                    .font(.system(size: side * 0.44, weight: .semibold))
                    .foregroundStyle(Color.ink)
            case .accented(let name):
                // In these symbols the accent is the primary layer.
                Image(systemName: name)
                    .font(.system(size: side * 0.44, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Color.orange500, Color.ink)
            case .image(let resource):
                Image(resource)
                    .resizable()
                    .frame(width: side * 0.55, height: side * 0.55)
            }
        }
        .frame(width: side, height: side)
        .background(Circle().fill(Color.surfaceSoft))
        .accessibilityHidden(true)
    }
}

/// The brand's on/off switch: 68 × 40, navy edge (sky blue in Dark Mode), white knob. The state shows
/// in the knob's position, not just the color.
struct BrandSwitch: View {
    let isOn: Bool

    var body: some View {
        Capsule()
            .fill(isOn ? Color.orange500 : Color.switchOff)
            .overlay(Capsule().strokeBorder(Color.outline, lineWidth: 3))
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(Color.white)
                    .overlay(Circle().strokeBorder(Color.outline, lineWidth: 3))
                    .frame(width: 30, height: 30)
                    .padding(.horizontal, 5)
            }
            .frame(width: 68, height: 40)
            .animation(.snappy(duration: 0.2), value: isOn)
            .accessibilityHidden(true)
    }
}

/// A whole area that flips `isOn` when tapped, so the target is far bigger
/// than the switch art. VoiceOver reads it as a switch.
struct SwitchArea<Label: View>: View {
    let title: String
    var hint: String?
    @Binding var isOn: Bool
    @ViewBuilder let label: Label

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            label.contentShape(Rectangle())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityRepresentation {
            Toggle(title, isOn: $isOn)
                .accessibilityHint(hint ?? "")
        }
    }
}

/// A row in the "More settings" card: icon, title, subtitle, switch.
struct SwitchRow: View {
    let icon: SettingIcon.Art
    let title: String
    let subtitle: String
    @Binding var isOn: Bool

    var body: some View {
        SwitchArea(title: title, hint: subtitle, isOn: $isOn) {
            HStack(spacing: 14) {
                SettingIcon(art: icon, size: 44)
                RowText(title: title, subtitle: subtitle)
                Spacer(minLength: 8)
                BrandSwitch(isOn: isOn)
            }
            .padding(.vertical, 12)
        }
    }
}

/// A "More settings" row that opens something: icon, title, subtitle, chevron.
struct ChevronRowLabel: View {
    let icon: SettingIcon.Art
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            SettingIcon(art: icon, size: 44)
            RowText(title: title, subtitle: subtitle)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.parent(.body, .bold))
                .foregroundStyle(Color.ink)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct RowText: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.parent(.headline, .bold))
                .foregroundStyle(Color.ink)
            Text(subtitle)
                .font(.parent(.subheadline, .semibold))
                .foregroundStyle(Color.inkSecondary)
        }
    }
}

/// The thin line between "More settings" rows.
struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.divider)
            .frame(height: 2)
    }
}

/// A choice chip for the daily time limit. Selected chips keep the navy edge
/// and add a checkmark, so selection never depends on color.
struct TimeChip: View {
    let title: String
    let accessibilityName: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.parent(.subheadline, .heavy))
                }
                Text(title)
            }
            .font(.parent(.headline, .bold))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .frame(minHeight: 44)
            .background(Capsule().fill(isSelected ? Color.selectedFill : Color.surfaceSoft))
            .overlay(Capsule().strokeBorder(Color.outline, lineWidth: 3))
            .contentShape(Capsule())
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(accessibilityName)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// An underlined text link that's at least 44 pt tall.
struct SetupLink: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "questionmark.circle.fill")
                    .accessibilityHidden(true)
                Text(title).underline()
            }
            .font(.parent(.subheadline, .bold))
            .foregroundStyle(Color.ink)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressFadeStyle())
    }
}

/// Dims slightly while pressed.
struct PressFadeStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Offers its content `height`, so stretchy cards fill the screen, but takes
/// the content's own height when that's taller, so a scroll view can scroll.
/// (A frame's `idealHeight` would pin the content to `height` and cut it off.)
struct FillHeight: Layout {
    let height: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        let size = content.sizeThatFits(ProposedViewSize(width: proposal.width, height: height))
        return CGSize(width: proposal.width ?? size.width, height: max(height, size.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// Lays views out left to right, wrapping onto new lines as needed, like
/// words in a paragraph. Used for the time chips at large text sizes.
struct FlowLayout: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let widthWithView = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if !row.indices.isEmpty && widthWithView > maxWidth {
                rows.append(row)
                row = Row()
            }
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
        }
        if !row.indices.isEmpty { rows.append(row) }
        return rows
    }
}
