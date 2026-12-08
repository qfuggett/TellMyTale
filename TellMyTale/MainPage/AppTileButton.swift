//
//  AppTileButton.swift
//  TellMyTale
//
//  The big square button on the Main Page: an illustrated tile with a navy
//  name pill underneath (sky blue with navy words in Dark Mode). The whole
//  stack is one button.
//

import SwiftUI

struct AppTileButton: View {
    enum Style {
        /// Sky-blue tile (Sketchpad, Coloring Book, My Stories).
        case standard
        /// Gray "settings" tile (For Parents).
        case settings
    }

    let title: String
    let art: ImageResource
    var style: Style = .standard
    var tileSize = CGSize(width: 160, height: 160)
    var pillSize = CGSize(width: 184, height: 48)
    /// An orange lock badge on the tile, for sections behind the parent password.
    var isLocked = false
    /// The width of the whole button (its touch area), in design points.
    var width: CGFloat = 190
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(
            AppTileButtonStyle(art: art, style: style, tileSize: tileSize, pillSize: pillSize,
                               isLocked: isLocked, width: width)
        )
        .accessibilityHint(isLocked ? "Asks for the parent password." : "")
    }
}

private struct AppTileButtonStyle: ButtonStyle {
    let art: ImageResource
    let style: AppTileButton.Style
    let tileSize: CGSize
    let pillSize: CGSize
    let isLocked: Bool
    let width: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let tileShape = RoundedRectangle(cornerRadius: 36, style: .continuous)
        let pillShape = Capsule()
        let gradient = switch style {
        case .standard: [Color.sky200, Color.sky400]
        case .settings: [Color.tileGrayTop, Color.tileGrayBottom]
        }

        VStack(spacing: 18) {
            // Tile
            Image(art)
                .resizable()
                .scaledToFit()
                .frame(width: tileSize.width, height: tileSize.height)
                .background(LinearGradient(colors: gradient, startPoint: .top, endPoint: .bottom))
                .clipShape(tileShape)
                .overlay(TopHighlight(shape: tileShape))
                .overlay(alignment: .bottomTrailing) {
                    if isLocked {
                        LockBadge(size: tileSize.width * 0.27)
                            .padding(tileSize.width * 0.07)
                    }
                }
                .shadow(color: Color.tileShadow, radius: 12, x: 0, y: 12)

            // Name pill
            configuration.label
                .font(.tileLabel)
                .foregroundStyle(Color.namePillText)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 6)
                .padding(.vertical, 6)
                .frame(width: pillSize.width)
                .frame(minHeight: pillSize.height)
                .fixedSize(horizontal: false, vertical: true)
                .background(pillShape.fill(Color.namePill))
                .background(pillShape.fill(Color.navy950).offset(y: pressed ? 2 : 4))
        }
        .frame(width: width)
        .offset(y: pressed ? 2 : 0)
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

/// An orange circle with a navy padlock.
private struct LockBadge: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: size * 0.46, weight: .bold))
            .foregroundStyle(Color.navy900)
            .frame(width: size, height: size)
            .background(Circle().fill(Color.orange500))
            .overlay(Circle().strokeBorder(Color.navy900, lineWidth: 2.5))
            .accessibilityHidden(true)
    }
}

/// The tile's `inset 0 2px 0 rgba(255,255,255,0.6)` highlight along its top edge.
private struct TopHighlight<S: Shape>: View {
    let shape: S

    var body: some View {
        shape
            .fill(Color.white.opacity(0.6))
            .mask {
                shape.subtracting(shape.offset(y: 2))
            }
            .allowsHitTesting(false)
    }
}
