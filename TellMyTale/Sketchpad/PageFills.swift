//
//  PageFills.swift
//  TellMyTale
//
//  The Fill tool on the page: tap a closed area and it fills with color,
//  like a paint bucket. Areas are closed off by a coloring page's lines and
//  by the child's own strokes, so a circle they draw fills on its own and a
//  tap outside it fills the paper around it. (Shapes from the Shapes tool are
//  filled separately; see PageShapes.swift.) Not in the designs.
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

/// The closed areas between the lines on the page: a coloring page's lines
/// and the child's strokes. Found again whenever the drawing changes. Each
/// pixel of the page (2 per point) is either part of a line or numbered with
/// the area it's in.
nonisolated final class PageRegions: Sendable {
    static let pixelsPerPoint: CGFloat = 2
    /// Coloring page pixels darker than this are line. The lines are `#1F1F1F`.
    private static let lineThreshold: UInt8 = 128
    /// Drawing pixels more opaque than this are line. Low, so the Pencil's
    /// grainy strokes still close off an area.
    private static let strokeAlphaThreshold: UInt8 = 40
    /// Strokes are thickened this many pixels each way, so a gap of up to
    /// twice this (about 4 points) still closes an area.
    private static let gapPixels = 4

    /// `mask` grown by `radius` pixels in every direction (a square), in two
    /// passes: across each row, then down each column.
    private static func thicken(_ mask: [Bool], width: Int, height: Int, by radius: Int) -> [Bool] {
        var across = [Bool](repeating: false, count: mask.count)
        for y in 0..<height {
            let row = y * width
            var lastOn = Int.min / 2
            for x in 0..<width {
                if mask[row + x] { lastOn = x }
                if x - lastOn <= radius { across[row + x] = true }
            }
            lastOn = Int.max / 2
            for x in stride(from: width - 1, through: 0, by: -1) {
                if mask[row + x] { lastOn = x }
                if lastOn - x <= radius { across[row + x] = true }
            }
        }
        var grown = [Bool](repeating: false, count: mask.count)
        for x in 0..<width {
            var lastOn = Int.min / 2
            for y in 0..<height {
                if across[y * width + x] { lastOn = y }
                if y - lastOn <= radius { grown[y * width + x] = true }
            }
            lastOn = Int.max / 2
            for y in stride(from: height - 1, through: 0, by: -1) {
                if across[y * width + x] { lastOn = y }
                if lastOn - y <= radius { grown[y * width + x] = true }
            }
        }
        return grown
    }

    let width: Int
    let height: Int
    /// -1 for a line pixel, otherwise its area's number, from 1.
    private let labels: [Int32]
    private let areaCount: Int

    /// The coloring page's lines, drawn the way the page sits on the paper.
    /// Drawn once per page; pass it to `find` each time.
    @MainActor
    static func lineArt(of page: ColoringPage, pageSize: CGSize) -> CGImage? {
        let art = ZStack(alignment: .topLeading) {
            Color.white
            ColoringPageArt(page: page, scale: 1)
        }
        .frame(width: pageSize.width, height: pageSize.height, alignment: .topLeading)
        .clipped()
        .environment(\.colorScheme, .light)

        let renderer = ImageRenderer(content: art)
        renderer.scale = pixelsPerPoint
        return renderer.cgImage
    }

    /// Finds the areas closed off by the coloring page's `lineArt` (if any)
    /// and the child's `strokes` (the PencilKit drawing as a picture with a
    /// clear background), both at 2 pixels per point.
    static func find(lineArt: CGImage?, strokes: CGImage?, pageSize: CGSize) async -> PageRegions? {
        let width = Int((pageSize.width * pixelsPerPoint).rounded())
        let height = Int((pageSize.height * pixelsPerPoint).rounded())
        return await Task.detached(priority: .userInitiated) {
            PageRegions(lineArt: lineArt, strokes: strokes, width: width, height: height)
        }.value
    }

    private init?(lineArt: CGImage?, strokes: CGImage?, width: Int, height: Int) {
        guard width > 0, height > 0 else { return nil }
        let rect = CGRect(x: 0, y: 0, width: width, height: height)

        // true where there's a line: coloring page ink or a stroke.
        var isLine = [Bool](repeating: false, count: width * height)

        if let lineArt {
            var gray = [UInt8](repeating: 255, count: width * height)
            let drawn = gray.withUnsafeMutableBytes { bytes -> Bool in
                guard let context = CGContext(
                    data: bytes.baseAddress, width: width, height: height,
                    bitsPerComponent: 8, bytesPerRow: width,
                    space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                ) else { return false }
                context.draw(lineArt, in: rect)
                return true
            }
            guard drawn else { return nil }
            for i in 0..<isLine.count where gray[i] < Self.lineThreshold {
                isLine[i] = true
            }
        }

        if let strokes {
            var rgba = [UInt8](repeating: 0, count: width * height * 4)
            let drawn = rgba.withUnsafeMutableBytes { bytes -> Bool in
                guard let context = CGContext(
                    data: bytes.baseAddress, width: width, height: height,
                    bitsPerComponent: 8, bytesPerRow: width * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ) else { return false }
                context.draw(strokes, in: rect)
                return true
            }
            guard drawn else { return nil }
            var strokeLine = [Bool](repeating: false, count: width * height)
            for i in 0..<strokeLine.count where rgba[i * 4 + 3] > Self.strokeAlphaThreshold {
                strokeLine[i] = true
            }
            // Thicken strokes so small gaps where a child's line doesn't quite
            // meet (and the Pencil's grain) don't let the paint leak out.
            let grown = Self.thicken(strokeLine, width: width, height: height, by: Self.gapPixels)
            for i in 0..<isLine.count where grown[i] { isLine[i] = true }
        }

        // Number the areas with a scanline flood fill from each pixel not yet
        // numbered. 0 means "not numbered yet" while this runs.
        var labels = [Int32](repeating: 0, count: width * height)
        var count: Int32 = 0
        labels.withUnsafeMutableBufferPointer { labels in
            isLine.withUnsafeBufferPointer { isLine in
                for i in 0..<labels.count where isLine[i] {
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
        for radius in 0...(12 + Self.gapPixels) {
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
                    // Line pixels take the color of a nearby area, so the paint
                    // tucks under the line (and under a stroke's thickened edge).
                    let reach = Self.gapPixels + 3
                    for i in 0..<pixels.count where labels[i] < 0 {
                        let x = i % width, y = i / width
                        search: for distance in 1...reach {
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

/// The fills, drawn under the child's drawing.
struct PageFillLayer: View {
    let fills: [PageFill]
    let regions: PageRegions?
    let pageSize: CGSize
    let scale: CGFloat

    @State private var picture: UIImage?

    private struct PictureKey: Equatable {
        let fills: [PageFill]
        let regions: ObjectIdentifier?
    }

    var body: some View {
        ZStack {
            if let picture {
                Image(uiImage: picture)
                    .resizable()
            }
        }
        .frame(width: pageSize.width * scale, height: pageSize.height * scale)
        .task(id: PictureKey(fills: fills, regions: regions.map(ObjectIdentifier.init))) {
            guard let regions else {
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
