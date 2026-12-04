//
//  PageFills.swift
//  TellMyTale
//
//  The Fill tool on the page: tap a closed area between a coloring page's
//  lines and it fills with color, like a coloring book. On the blank
//  Sketchpad the whole paper is one area. (Shapes are filled separately;
//  see PageShapes.swift.) Not in the designs.
//

import SwiftUI
import UIKit

/// One tap of the Fill tool on the page. Saved as the tap, not as pixels,
/// so a saved drawing can be opened and changed later.
nonisolated struct PageFill: Codable, Equatable {
    /// Where the child tapped, in page points (the paper's inner box).
    var point: CGPoint
    var color: Color.Resolved
}

/// The closed areas between a coloring page's lines, found once when the
/// page opens. Each pixel of the page (2 per point) is either part of a line
/// or numbered with the area it's in.
nonisolated final class PageRegions: Sendable {
    static let pixelsPerPoint: CGFloat = 2
    /// Pixels darker than this are line. The lines are `#1F1F1F`.
    private static let lineThreshold: UInt8 = 128

    let width: Int
    let height: Int
    /// -1 for a line pixel, otherwise its area's number, from 1.
    private let labels: [Int32]
    private let areaCount: Int

    /// Draws `page` the way it sits on the paper and finds its areas.
    @MainActor
    static func find(on page: ColoringPage, pageSize: CGSize) async -> PageRegions? {
        let art = ZStack(alignment: .topLeading) {
            Color.white
            ColoringPageArt(page: page, scale: 1)
        }
        .frame(width: pageSize.width, height: pageSize.height, alignment: .topLeading)
        .clipped()
        .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: art)
        renderer.scale = pixelsPerPoint
        guard let lineArt = renderer.cgImage else { return nil }
        return await Task.detached(priority: .userInitiated) {
            PageRegions(lineArt: lineArt)
        }.value
    }

    private init?(lineArt: CGImage) {
        let width = lineArt.width
        let height = lineArt.height
        var gray = [UInt8](repeating: 255, count: width * height)
        let drawn = gray.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.draw(lineArt, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }

        // Number the areas with a scanline flood fill from each pixel not yet
        // numbered. 0 means "not numbered yet" while this runs.
        var labels = [Int32](repeating: 0, count: width * height)
        var count: Int32 = 0
        labels.withUnsafeMutableBufferPointer { labels in
            gray.withUnsafeBufferPointer { gray in
                for i in 0..<labels.count where gray[i] < Self.lineThreshold {
                    labels[i] = -1
                }

                var seeds: [Int] = []
                for start in 0..<labels.count where labels[start] == 0 {
                    count += 1
                    seeds.append(start)
                    while let seed = seeds.popLast() {
                        guard labels[seed] == 0 else { continue }
                        let y = seed / width
                        let rowStart = y * width
                        var left = seed
                        while left > rowStart && labels[left - 1] == 0 { left -= 1 }
                        var right = seed
                        while right < rowStart + width - 1 && labels[right + 1] == 0 { right += 1 }

                        // Fill the run, and seed the runs above and below it.
                        var aboveOpen = false
                        var belowOpen = false
                        for i in left...right {
                            labels[i] = count
                            if y > 0 {
                                let up = i - width
                                if labels[up] == 0 {
                                    if !aboveOpen { seeds.append(up); aboveOpen = true }
                                } else {
                                    aboveOpen = false
                                }
                            }
                            if y < height - 1 {
                                let down = i + width
                                if labels[down] == 0 {
                                    if !belowOpen { seeds.append(down); belowOpen = true }
                                } else {
                                    belowOpen = false
                                }
                            }
                        }
                    }
                }
            }
        }

        self.width = width
        self.height = height
        self.labels = labels
        self.areaCount = Int(count)
    }

    /// The area at `point`, in page points. A tap right on a line picks the
    /// nearest area beside it.
    func area(at point: CGPoint) -> Int32? {
        let x = Int(point.x * Self.pixelsPerPoint)
        let y = Int(point.y * Self.pixelsPerPoint)
        // Rings of growing size around the tap; a line is about 7 pixels wide.
        for radius in 0...12 {
            for dy in -radius...radius {
                for dx in -radius...radius where max(abs(dx), abs(dy)) == radius {
                    let px = x + dx, py = y + dy
                    guard px >= 0, py >= 0, px < width, py < height else { continue }
                    let label = labels[py * width + px]
                    if label > 0 { return label }
                }
            }
        }
        return nil
    }

    /// The fills as a picture of the page, at 2 pixels per point, or nil when
    /// nothing is filled. Each area takes the color of the last fill in it,
    /// and the color tucks under the lines beside it so no pale edge shows.
    func picture(of fills: [PageFill]) -> UIImage? {
        var colors = [UInt32](repeating: 0, count: areaCount + 1)
        for fill in fills {
            if let area = area(at: fill.point) {
                colors[Int(area)] = Self.pixel(fill.color)
            }
        }
        guard colors.contains(where: { $0 != 0 }) else { return nil }

        let width = width
        let height = height
        var pixels = [UInt32](repeating: 0, count: width * height)
        pixels.withUnsafeMutableBufferPointer { pixels in
            labels.withUnsafeBufferPointer { labels in
                colors.withUnsafeBufferPointer { colors in
                    for i in 0..<pixels.count where labels[i] > 0 {
                        pixels[i] = colors[Int(labels[i])]
                    }
                    // Line pixels take the color of an area up to 3 pixels away.
                    for i in 0..<pixels.count where labels[i] < 0 {
                        let x = i % width, y = i / width
                        search: for distance in 1...3 {
                            for (dx, dy) in [(distance, 0), (-distance, 0), (0, distance), (0, -distance)] {
                                let nx = x + dx, ny = y + dy
                                guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                                let j = ny * width + nx
                                if labels[j] > 0 && pixels[j] != 0 {
                                    pixels[i] = pixels[j]
                                    break search
                                }
                            }
                        }
                    }
                }
            }
        }

        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(
                width: width, height: height,
                bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                space: space,
                // Native BGRA: each UInt32 is 0xAARRGGBB.
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                                         | CGBitmapInfo.byteOrder32Little.rawValue),
                provider: provider, decode: nil, shouldInterpolate: true,
                intent: .defaultIntent
              )
        else { return nil }
        return UIImage(cgImage: image, scale: Self.pixelsPerPoint, orientation: .up)
    }

    private static func pixel(_ color: Color.Resolved) -> UInt32 {
        let alpha = max(0, min(1, color.opacity))
        func channel(_ value: Float) -> UInt32 {
            UInt32((max(0, min(1, value)) * alpha * 255).rounded())
        }
        return UInt32((alpha * 255).rounded()) << 24
            | channel(color.red) << 16
            | channel(color.green) << 8
            | channel(color.blue)
    }
}

/// The fills, drawn under the child's drawing. `regions` is nil on the blank
/// Sketchpad, where the whole paper is one area.
struct PageFillLayer: View {
    let fills: [PageFill]
    let regions: PageRegions?
    let isColoringPage: Bool
    let pageSize: CGSize
    let scale: CGFloat

    @State private var picture: UIImage?

    private struct PictureKey: Equatable {
        let fills: [PageFill]
        let regions: ObjectIdentifier?
    }

    var body: some View {
        ZStack {
            if !isColoringPage {
                if let last = fills.last {
                    Color(last.color)
                }
            } else if let picture {
                Image(uiImage: picture)
                    .resizable()
            }
        }
        .frame(width: pageSize.width * scale, height: pageSize.height * scale)
        .task(id: PictureKey(fills: fills, regions: regions.map(ObjectIdentifier.init))) {
            guard isColoringPage, let regions else {
                picture = nil
                return
            }
            let fills = fills
            picture = await Task.detached(priority: .userInitiated) {
                regions.picture(of: fills)
            }.value
        }
        .accessibilityHidden(true)
    }
}
