//
//  ProfileRow.swift
//  TellMyTale
//
//  The Main Page's second row: the children (one per profile, oldest first)
//  starting under the "S" of Sketchpad, the "New Profile" card under Coloring Book and
//  For Parents under My Stories. The first three children stand left of the
//  card; the 4th to 6th stand on its other side, between it and For
//  Parents, so the card never moves. At seven children the card goes away
//  and they stand in one row from under the "S".
//

import SwiftUI

/// Lays out the second row, bottom-aligned so the children stand on the
/// same line as the bottom of For Parents. Expects `kidCount` children, then the New Profile card when
/// `hasCard`, then For Parents. Positions are in design points across the
/// whole 1180-wide screen.
struct ProfileRowLayout: Layout {
    let kidCount: Int
    let hasCard: Bool
    /// Where the first child stands: under the "S" of Sketchpad. See
    /// `sketchpadSCenter(for:)`.
    let firstKidCenter: CGFloat
    /// The iPhone layout's row, from the Main Page's `PhoneLayout`.
    let isPhone: Bool

    /// Centers of the tiles above: Coloring Book, My Stories.
    private var cardCenter: CGFloat { isPhone ? 650 : 590 }
    private var forParentsCenter: CGFloat { isPhone ? 917 : 927 }
    /// How many children stand left of the New Profile card.
    private static let leftGroupSize = 3
    /// Room for each child, at most.
    private static let maxSlot: CGFloat = 92
    /// Space kept between the children, the card and For Parents.
    private static let gap: CGFloat = 8
    /// The most a name pill reaches past its child on either side.
    private static let maxPillHalf: CGFloat = 66

    /// Where each child stands, and how wide their name pill may be.
    private struct Placement {
        var centers: [CGFloat] = []
        var pillRooms: [CGFloat] = []
    }

    private func placement(cardWidth: CGFloat, forParentsWidth: CGFloat) -> Placement {
        let parentsLeft = forParentsCenter - forParentsWidth / 2 - Self.gap
        let cardLeft = cardCenter - cardWidth / 2 - Self.gap
        let cardRight = cardCenter + cardWidth / 2 + Self.gap
        let firstLeft = firstKidCenter - Self.maxPillHalf

        // Each child's center, group (0: left of the card, 1: right of it)
        // and the space their group may use.
        var centers: [CGFloat] = []
        var groups: [Int] = []
        var limits: [(left: CGFloat, right: CGFloat)] = []

        if hasCard {
            let leftCount = min(kidCount, Self.leftGroupSize)
            // iPhone: centered under Sketchpad, since the row is shorter.
            let leftStart = isPhone
                ? firstKidCenter - CGFloat(leftCount - 1) / 2 * Self.maxSlot
                : firstKidCenter
            for index in 0..<leftCount {
                centers.append(leftStart + CGFloat(index) * Self.maxSlot)
                groups.append(0)
                limits.append((min(firstLeft, leftStart - Self.maxPillHalf), cardLeft))
            }
            // Centered between the card and For Parents, closer together
            // as more join.
            let rightCount = kidCount - leftCount
            if rightCount > 0 {
                let width = parentsLeft - cardRight
                let slot = min(Self.maxSlot, width / CGFloat(rightCount))
                let start = cardRight + (width - slot * CGFloat(rightCount)) / 2
                for index in 0..<rightCount {
                    centers.append(start + slot * (CGFloat(index) + 0.5))
                    groups.append(1)
                    limits.append((cardRight, parentsLeft))
                }
            }
        } else {
            // Seven children: one row from under Sketchpad to For Parents
            // (on iPhone from the left edge, clear of the camera).
            let first = isPhone ? 230 : firstKidCenter
            let count = CGFloat(max(kidCount, 1))
            let slot = min(Self.maxSlot, (parentsLeft - first) / (count - 0.5))
            for index in 0..<kidCount {
                centers.append(first + CGFloat(index) * slot)
                groups.append(0)
                limits.append((first - Self.maxPillHalf, parentsLeft))
            }
        }

        // A pill may reach halfway to the next child in its group, or to
        // the edge of the group's space.
        var placement = Placement(centers: centers)
        for index in centers.indices {
            let center = centers[index]
            let sameLeft = index > 0 && groups[index - 1] == groups[index]
            let sameRight = index < centers.count - 1 && groups[index + 1] == groups[index]
            let left = sameLeft ? (centers[index - 1] + center) / 2 + 3 : limits[index].left
            let right = sameRight ? (center + centers[index + 1]) / 2 - 3 : limits[index].right
            placement.pillRooms.append(2 * min(Self.maxPillHalf, center - left, right - center))
        }
        return placement
    }

    /// The center of the "S" in the Sketchpad label, in design points. The
    /// label is centered under the tile (at x 253) and grows with the
    /// reader's text size, so the "S" moves left as the text gets bigger.
    static func sketchpadSCenter(for typeSize: DynamicTypeSize) -> CGFloat {
        let size = BrandFont.tileLabel.scaledSize(for: typeSize)
        var font = UIFont.systemFont(ofSize: size, weight: .semibold)
        if let rounded = font.fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: rounded, size: size)
        }
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        let word = ("Sketchpad" as NSString).size(withAttributes: attributes).width
        let letter = ("S" as NSString).size(withAttributes: attributes).width
        // The label shrinks to fit its 184-wide pill (6 pt each side).
        let fit = min(1, 172 / word)
        return 253 - word * fit / 2 + letter * fit / 2
    }

    private func sizes(_ subviews: Subviews) -> (kids: [CGSize], card: CGSize?, forParents: CGSize, placement: Placement) {
        let cardIndex = hasCard ? kidCount : nil
        let forParentsIndex = kidCount + (hasCard ? 1 : 0)
        let card = cardIndex.map { subviews[$0].sizeThatFits(.unspecified) }
        let forParents = subviews[forParentsIndex].sizeThatFits(.unspecified)
        let placement = placement(cardWidth: card?.width ?? 0, forParentsWidth: forParents.width)
        let kids = (0..<kidCount).map { index in
            subviews[index].sizeThatFits(ProposedViewSize(width: placement.pillRooms[index], height: nil))
        }
        return (kids, card, forParents, placement)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let measured = sizes(subviews)
        let heights = measured.kids.map(\.height) + [measured.card?.height ?? 0, measured.forParents.height]
        return CGSize(width: Design.screenSize(isPhone: isPhone).width, height: heights.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let measured = sizes(subviews)

        func place(_ index: Int, centerX: CGFloat, size: CGSize) {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + centerX, y: bounds.maxY),
                anchor: .bottom,
                proposal: ProposedViewSize(size)
            )
        }

        for index in 0..<kidCount {
            place(index, centerX: measured.placement.centers[index], size: measured.kids[index])
        }
        if let card = measured.card {
            place(kidCount, centerX: cardCenter, size: card)
        }
        place(kidCount + (hasCard ? 1 : 0), centerX: forParentsCenter, size: measured.forParents)
    }
}

/// One child: just their character. Their name isn't shown under them; it
/// shows in the popup when they're tapped. Until the child picks a name, a
/// "Tap me!" pill asks them to. The current child has an orange star over
/// their head.
struct KidButton: View {
    let profile: ChildProfile
    let isCurrent: Bool
    let action: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        Button(action: action) {
            VStack(spacing: isPhone ? 4 : 8) {
                Image(profile.character.art)
                    .resizable()
                    .scaledToFit()
                    // Smaller on iPhone, where the row is shorter.
                    .frame(width: isPhone ? 56 : 78, height: isPhone ? 100 : 140)
                    // Over the head, outside the layout, so the row stays
                    // as tall as For Parents.
                    .overlay(alignment: .top) {
                        if isCurrent {
                            CurrentStar().offset(y: isPhone ? -26 : -32)
                        }
                    }

                if !profile.hasName {
                    NamePill(title: "Tap me!", isCurrent: isCurrent)
                }
            }
        }
        .buttonStyle(SinkStyle())
        .accessibilityLabel(profile.hasName ? profile.name : "Me, no name yet")
        .accessibilityValue(isCurrent ? "Current profile" : "")
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityHint(hint)
    }

    private var hint: String {
        if !isCurrent { return "Shows Switch to Profile and Delete Profile." }
        return profile.hasName ? "Shows Edit Profile and Delete Profile." : "Add your name and pick your kid."
    }
}

/// "+ New Profile": a tile like For Parents, sky blue, with a plus.
struct NewProfileCard: View {
    let action: () -> Void

    @PhoneLayout private var isPhone

    var body: some View {
        AppTileButton(
            title: "New Profile",
            art: .tileNewProfile,
            tileSize: isPhone ? CGSize(width: 92, height: 92) : CGSize(width: 119, height: 115),
            pillSize: isPhone ? CGSize(width: 194, height: 41) : CGSize(width: 137, height: 35),
            width: isPhone ? 194 : 137,
            action: action
        )
        .accessibilityLabel("Create a New Profile")
    }
}

/// An orange star badge over the current child's head.
private struct CurrentStar: View {
    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: 15, weight: .heavy))
            .foregroundStyle(Color.navy900)
            .frame(width: 32, height: 32)
            .background(Circle().fill(Color.orange500))
            .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 3))
            .accessibilityHidden(true)
    }
}

/// The "Tap me!" pill under a child without a name: navy with white words
/// (sky-300 with navy words in Dark Mode), or orange with navy words for
/// the current child. Up to the room the row gives each child; it shrinks
/// a little to stay on one line.
private struct NamePill: View {
    let title: String
    let isCurrent: Bool

    var body: some View {
        let shape = Capsule()

        Text(title)
            .font(.rounded(17, .bold, maxScale: 1.4))
            .foregroundStyle(isCurrent ? Color.navy900 : Color.namePillText)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(minHeight: 32)
            .fixedSize(horizontal: false, vertical: true)
            .background(shape.fill(isCurrent ? Color.orange500 : Color.namePill))
            .background(shape.fill(isCurrent ? Color.orange700 : Color.navy950).offset(y: 3))
    }
}

/// Sinks 2 pt while pressed, like the app tiles.
private struct SinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 2 : 0)
            .contentShape(Rectangle())
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
