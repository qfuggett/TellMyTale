//
//  HandDrawnShape.swift
//  TellMyTale
//
//  A rectangle whose four corners each have their own elliptical radius,
//  matching CSS `border-radius: a b c d / e f g h`. The brand guide uses it
//  for the slightly lopsided "hand-drawn" paper and tool buttons.
//

import SwiftUI

struct HandDrawnShape: InsettableShape {
    /// Horizontal radii, clockwise from top-left (CSS values before the slash).
    var horizontal: [CGFloat]
    /// Vertical radii, clockwise from top-left (CSS values after the slash).
    var vertical: [CGFloat]
    /// When true, radii are fractions of the width/height (CSS percentages).
    var isRelative: Bool
    var insetAmount: CGFloat = 0

    /// Radii in points, e.g. `.points([18, 30, 22, 34], [30, 18, 34, 22])`.
    static func points(_ h: [CGFloat], _ v: [CGFloat]) -> HandDrawnShape {
        HandDrawnShape(horizontal: h, vertical: v, isRelative: false)
    }

    /// Radii in percent, e.g. `.percent([48, 52, 46, 54], [54, 46, 52, 48])`.
    static func percent(_ h: [CGFloat], _ v: [CGFloat]) -> HandDrawnShape {
        HandDrawnShape(horizontal: h.map { $0 / 100 }, vertical: v.map { $0 / 100 }, isRelative: true)
    }

    func inset(by amount: CGFloat) -> HandDrawnShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let outer = rect
        let w = outer.width, h = outer.height
        var rx = isRelative ? horizontal.map { $0 * w } : horizontal
        var ry = isRelative ? vertical.map { $0 * h } : vertical

        // CSS rule: if neighbouring radii overlap, shrink all of them evenly.
        let f = min(
            1,
            w / max(rx[0] + rx[1], .leastNonzeroMagnitude),
            w / max(rx[3] + rx[2], .leastNonzeroMagnitude),
            h / max(ry[0] + ry[3], .leastNonzeroMagnitude),
            h / max(ry[1] + ry[2], .leastNonzeroMagnitude)
        )
        rx = rx.map { max(0, $0 * f - insetAmount) }
        ry = ry.map { max(0, $0 * f - insetAmount) }

        let r = outer.insetBy(dx: insetAmount, dy: insetAmount)
        // Control-point factor for a quarter ellipse drawn with one cubic curve.
        let k: CGFloat = 0.5523

        var p = Path()
        p.move(to: CGPoint(x: r.minX + rx[0], y: r.minY))
        // Top edge → top-right corner
        p.addLine(to: CGPoint(x: r.maxX - rx[1], y: r.minY))
        p.addCurve(
            to: CGPoint(x: r.maxX, y: r.minY + ry[1]),
            control1: CGPoint(x: r.maxX - rx[1] * (1 - k), y: r.minY),
            control2: CGPoint(x: r.maxX, y: r.minY + ry[1] * (1 - k))
        )
        // Right edge → bottom-right corner
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - ry[2]))
        p.addCurve(
            to: CGPoint(x: r.maxX - rx[2], y: r.maxY),
            control1: CGPoint(x: r.maxX, y: r.maxY - ry[2] * (1 - k)),
            control2: CGPoint(x: r.maxX - rx[2] * (1 - k), y: r.maxY)
        )
        // Bottom edge → bottom-left corner
        p.addLine(to: CGPoint(x: r.minX + rx[3], y: r.maxY))
        p.addCurve(
            to: CGPoint(x: r.minX, y: r.maxY - ry[3]),
            control1: CGPoint(x: r.minX + rx[3] * (1 - k), y: r.maxY),
            control2: CGPoint(x: r.minX, y: r.maxY - ry[3] * (1 - k))
        )
        // Left edge → top-left corner
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + ry[0]))
        p.addCurve(
            to: CGPoint(x: r.minX + rx[0], y: r.minY),
            control1: CGPoint(x: r.minX, y: r.minY + ry[0] * (1 - k)),
            control2: CGPoint(x: r.minX + rx[0] * (1 - k), y: r.minY)
        )
        p.closeSubpath()
        return p
    }
}
