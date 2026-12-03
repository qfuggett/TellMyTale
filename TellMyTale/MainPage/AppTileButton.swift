//
//  AppTileButton.swift
//  TellMyTale
//
//  The big square button on the Main Page: an illustrated tile with a navy
//  name pill underneath. The whole stack is one button.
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
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(AppTileButtonStyle(art: art, style: style, tileSize: tileSize, pillSize: pillSize))
    }
}

private struct AppTileButtonStyle: ButtonStyle {
    let art: ImageResource
    let style: AppTileButton.Style
    let tileSize: CGSize
    let pillSize: CGSize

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
                .shadow(color: Color.navy900.opacity(0.25), radius: 12, x: 0, y: 12)

            // Name pill
            configuration.label
                .font(.tileLabel)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: pillSize.width, height: pillSize.height)
                .background(pillShape.fill(Color.navy900))
                .background(pillShape.fill(Color.navy950).offset(y: pressed ? 2 : 4))
        }
        .frame(width: 190)
        .offset(y: pressed ? 2 : 0)
        .contentShape(Rectangle())
        .animation(.easeOut(duration: 0.08), value: pressed)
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
