//
//  PaintToolIcons.swift
//  TellMyTale
//
//  The Fill and Brush tool icons, drawn in code from `tool-fill.svg` and
//  `tool-brush.svg` so their paint shows the color the child picked.
//  Their outlines are navy, or pale sky in Dark Mode (`Color.ink`).
//

import SwiftUI

/// The paint bucket, tipped over: its paint and the drop take `color`.
struct FillToolIcon: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            // The SVG's 40 × 40 grid, then its own `translate(3.4 -0.7) scale(0.9)`.
            context.scaleBy(x: canvasSize.width / 40, y: canvasSize.height / 40)
            context.translateBy(x: 3.4, y: -0.7)
            context.scaleBy(x: 0.9, y: 0.9)

            let navy = GraphicsContext.Shading.color(.ink)
            let paint = GraphicsContext.Shading.color(color)

            // The drop.
            var drop = Path()
            drop.move(to: CGPoint(x: 31, y: 22.5))
            drop.addCurve(to: CGPoint(x: 35.5, y: 31.3),
                          control1: CGPoint(x: 31, y: 22.5), control2: CGPoint(x: 35.5, y: 28.6))
            drop.addArc(center: CGPoint(x: 31, y: 31.3), radius: 4.5,
                        startAngle: .zero, endAngle: .degrees(180), clockwise: false)
            drop.addCurve(to: CGPoint(x: 31, y: 22.5),
                          control1: CGPoint(x: 26.5, y: 28.6), control2: CGPoint(x: 31, y: 22.5))
            drop.closeSubpath()
            context.fill(drop, with: paint)
            context.stroke(drop, with: navy, style: StrokeStyle(lineWidth: 2.8, lineJoin: .round))

            // The bucket, turned 55° about (16, 21).
            var bucket = context
            bucket.translateBy(x: 16, y: 21)
            bucket.rotate(by: .degrees(55))
            bucket.translateBy(x: -16, y: -21)

            var handle = Path()
            handle.move(to: CGPoint(x: 8.5, y: 16))
            handle.addCurve(to: CGPoint(x: 23.5, y: 16),
                            control1: CGPoint(x: 8.5, y: 6.5), control2: CGPoint(x: 23.5, y: 6.5))
            bucket.stroke(handle, with: navy, style: StrokeStyle(lineWidth: 3.3, lineCap: .round))

            // Sides taper from 6…26 at the rim to 8.8…23.2 at the base, round corners 3.
            var body = Path()
            body.move(to: CGPoint(x: 6, y: 16))
            body.addLine(to: CGPoint(x: 26, y: 16))
            body.addArc(tangent1End: CGPoint(x: 23.2, y: 35), tangent2End: CGPoint(x: 8.8, y: 35), radius: 3)
            body.addArc(tangent1End: CGPoint(x: 8.8, y: 35), tangent2End: CGPoint(x: 6, y: 16), radius: 3)
            body.closeSubpath()
            bucket.fill(body, with: .color(.iconFill))
            bucket.stroke(body, with: navy, style: StrokeStyle(lineWidth: 3.3, lineJoin: .round))

            let rim = Path(ellipseIn: CGRect(x: 6, y: 12.8, width: 20, height: 6.4))
            bucket.fill(rim, with: paint)
            bucket.stroke(rim, with: navy, lineWidth: 2.8)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The paintbrush: its blob of paint takes `color`.
struct BrushToolIcon: View {
    let color: Color
    let size: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            context.scaleBy(x: canvasSize.width / 40, y: canvasSize.height / 40)

            var handle = Path()
            handle.move(to: CGPoint(x: 33, y: 5))
            handle.addLine(to: CGPoint(x: 19, y: 21))
            context.stroke(handle, with: .color(Color(hex: 0x8A5A3B)),
                           style: StrokeStyle(lineWidth: 5, lineCap: .round))

            var ferrule = Path()
            ferrule.move(to: CGPoint(x: 22, y: 17))
            ferrule.addLine(to: CGPoint(x: 25, y: 20))
            context.stroke(ferrule, with: .color(Color(hex: 0xC9CDD6)),
                           style: StrokeStyle(lineWidth: 6, lineCap: .round))

            var blob = Path()
            blob.move(to: CGPoint(x: 19, y: 20))
            blob.addCurve(to: CGPoint(x: 9, y: 28), control1: CGPoint(x: 13, y: 19), control2: CGPoint(x: 10, y: 24))
            blob.addCurve(to: CGPoint(x: 4, y: 35), control1: CGPoint(x: 8, y: 32), control2: CGPoint(x: 6, y: 34))
            blob.addCurve(to: CGPoint(x: 21, y: 30), control1: CGPoint(x: 11, y: 37), control2: CGPoint(x: 18, y: 35))
            blob.addCurve(to: CGPoint(x: 19, y: 20), control1: CGPoint(x: 23, y: 27), control2: CGPoint(x: 23, y: 23))
            blob.closeSubpath()
            context.fill(blob, with: .color(color))
            context.stroke(blob, with: .color(.ink), style: StrokeStyle(lineWidth: 2.4, lineJoin: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 20) {
        FillToolIcon(color: Color(hex: 0x3A86FF), size: 80)
        FillToolIcon(color: .red, size: 80)
        BrushToolIcon(color: Color(hex: 0x3A86FF), size: 80)
        BrushToolIcon(color: .green, size: 80)
    }
    .padding()
}
