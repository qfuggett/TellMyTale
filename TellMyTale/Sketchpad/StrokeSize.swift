//
//  StrokeSize.swift
//  TellMyTale
//
//  How thick the Brush, Pencil and Eraser draw, and the "Size" picker that
//  sits above the paper while one of them is in hand. Not in the designs;
//  built in the header pills' style.
//

import SwiftUI

/// Three sizes, so the choice stays easy for a child.
enum StrokeSize: CaseIterable {
    case small, medium, big

    var name: String {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .big: "Big"
        }
    }

    /// The line width, in page points, for each tool.
    func width(for tool: SketchpadView.Tool) -> CGFloat {
        switch (tool, self) {
        case (.pencil, .small): 3
        case (.pencil, .medium): 7
        case (.pencil, .big): 16
        case (.eraser, .small): 12
        case (.eraser, .medium): 30
        case (.eraser, .big): 64
        case (_, .small): 4
        case (_, .medium): 10
        case (_, .big): 22
        }
    }

    /// The dot drawn in the picker: bigger dot, bigger line.
    fileprivate var dotSize: CGFloat {
        switch self {
        case .small: 12
        case .medium: 22
        case .big: 34
        }
    }
}

/// A white pill with "Size" and three dots, small to big. The tool's color
/// fills the dots; the eraser's dots are white with a navy edge. In Dark Mode
/// the pill is navy and the edges sky blue.
struct StrokeSizePicker: View {
    static let width: CGFloat = 270

    @Binding var size: StrokeSize
    /// The tool's color, or nil for the eraser.
    let color: Color?
    /// "Brush", "Pencil" or "Eraser", for VoiceOver.
    let toolName: String

    var body: some View {
        let shape = Capsule()

        HStack(spacing: 6) {
            Text("Size")
                .font(.buttonMedium)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.trailing, 4)
                .accessibilityHidden(true)

            ForEach(StrokeSize.allCases, id: \.self) { option in
                SizeDot(
                    option: option,
                    color: color,
                    isSelected: option == size
                ) {
                    size = option
                }
            }
        }
        .padding(.horizontal, 18)
        // Lined up with the paper's right edge at this width; grows taller with the text size.
        .padding(.vertical, 6)
        .frame(width: Self.width)
        .frame(minHeight: 62)
        .background(shape.fill(Color.surface))
        .overlay(shape.strokeBorder(Color.outline, lineWidth: 4))
        .background(shape.fill(Color.stickerShadow).offset(y: 4))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(toolName) size")
    }
}

/// iPhone: "Size" over the three dots, small to big, stacked down the left
/// tool rail (page 3 of the iPhone design).
struct StrokeSizeColumn: View {
    @Binding var size: StrokeSize
    /// The tool's color, or nil for the eraser.
    let color: Color?
    /// "Brush", "Pencil" or "Eraser", for VoiceOver.
    let toolName: String

    var body: some View {
        VStack(spacing: 14) {
            Text("Size")
                .font(.toolLabel)
                .foregroundStyle(Color.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityHidden(true)

            ForEach(StrokeSize.allCases, id: \.self) { option in
                SizeDot(option: option, color: color, isSelected: option == size) {
                    size = option
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(toolName) size")
    }
}

private struct SizeDot: View {
    let option: StrokeSize
    let color: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color ?? .white)
                .overlay(Circle().strokeBorder(Color.outline, lineWidth: color == nil ? 2.5 : 2))
                .frame(width: option.dotSize, height: option.dotSize)
                .frame(width: 50, height: 50)
                .background {
                    if isSelected {
                        Circle().fill(Color.selectedFill)
                    }
                }
                .overlay {
                    if isSelected {
                        Circle().strokeBorder(Color.orange500, lineWidth: 4)
                    }
                }
                .contentShape(Circle())
                .animation(.spring(duration: 0.2), value: isSelected)
        }
        .buttonStyle(PressFadeStyle())
        .accessibilityLabel(option.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The Pencil tool's icon: a navy pencil (pale sky in Dark Mode) with a dot
/// of the color it draws.
struct PencilToolIcon: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "pencil")
                .resizable()
                .frame(width: size * 0.8, height: size * 0.8)
                .foregroundStyle(Color.ink)
                .frame(width: size, height: size)
            Circle()
                .fill(color)
                .overlay(Circle().strokeBorder(Color.ink, lineWidth: 2))
                .frame(width: size * 0.36, height: size * 0.36)
                .offset(x: size * 0.04, y: size * 0.04)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var size = StrokeSize.medium
    VStack(spacing: 30) {
        StrokeSizePicker(size: $size, color: Color(hex: 0x3A86FF), toolName: "Brush")
        StrokeSizePicker(size: $size, color: nil, toolName: "Eraser")
        PencilToolIcon(color: .red, size: 60)
    }
    .padding(40)
    .background(Color.deskBackground)
}
