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

import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// One tap of the Fill tool on the page, or one swipe of the Eraser over
/// the fill color. Saved as the tap or the swipe, not as pixels, so a saved
/// drawing can be opened and changed later. They're kept in the order they
/// happened: an erase clears the fill painted before it, and a later fill
/// paints over the erased spot.
nonisolated struct PageFill: Codable, Equatable {
    /// Where the child tapped, in page points (the paper's inner box). For
    /// an erase, where the swipe started.
    var point: CGPoint
    var color: Color.Resolved
    /// An Eraser swipe, in page points. Nil for a fill. Optional, so
    /// stories saved before this still load.
    var erasePath: [CGPoint]? = nil
    /// The eraser's width for `erasePath`, in page points.
    var eraseWidth: CGFloat? = nil
    /// The exact area the fill covered when the child tapped, as a mask
    /// picture of the page (PNG, white where the color goes). The fill keeps
    /// to it even if a line around it is erased later, so the color never
    /// spreads past where it was put. Nil for stories saved before this,
    /// whose fills follow the lines as they are now.
    var areaMask: Data? = nil

    var isErase: Bool { erasePath != nil }

    /// An Eraser swipe along `path` (page points), `width` wide.
    static func erase(_ path: [CGPoint], width: CGFloat) -> PageFill {
        PageFill(point: path.first ?? .zero, color: Color.Resolved(red: 0, green: 0, blue: 0, opacity: 0),
                 erasePath: path, eraseWidth: width)
    }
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

    /// The area at `point` as it is now, as a mask for `PageFill.areaMask`:
    /// white over the area and just under the lines around it (as a fill
    /// is painted), black elsewhere. Nil when there's no area there.
    ///
    /// `within`: when the child taps a color that's already there, the new
    /// fill stays inside that earlier fill's area, even if a line around it
    /// has since been erased (so recoloring a shape recolors just the shape).
    /// `excluding`: other colors already on the page, which the new fill
    /// never paints over, even if a gap now joins them to this area.
    func areaMask(at point: CGPoint, within: Data? = nil, excluding: [Data] = []) -> Data? {
        guard let area = area(at: point) else { return nil }
        let width = width
        let height = height
        var gray = [UInt8](repeating: 0, count: width * height)
        gray.withUnsafeMutableBufferPointer { gray in
            labels.withUnsafeBufferPointer { labels in
                for i in 0..<gray.count where labels[i] == area {
                    gray[i] = 255
                }
                // Tucked under the lines beside it, like `areas(filledBy:)`.
                let reach = Self.gapPixels + 3
                for i in 0..<gray.count where labels[i] < 0 {
                    let x = i % width, y = i / width
                    search: for distance in 1...reach {
                        for (dx, dy) in [(distance, 0), (-distance, 0), (0, distance), (0, -distance)] {
                            let nx = x + dx, ny = y + dy
                            guard nx >= 0, ny >= 0, nx < width, ny < height else { continue }
                            if labels[ny * width + nx] == area {
                                gray[i] = 255
                                break search
                            }
                        }
                    }
                }
            }
        }

        if let within, let limit = Self.grayPixels(within), limit.count == gray.count {
            for i in 0..<gray.count where limit[i] <= 127 { gray[i] = 0 }
        }
        for other in excluding {
            guard let taken = Self.grayPixels(other), taken.count == gray.count else { continue }
            for i in 0..<gray.count where taken[i] > 127 { gray[i] = 0 }
        }
        guard gray.contains(where: { $0 > 127 }) else { return nil }
        return Self.png(gray: gray, width: width, height: height)
    }

    /// True when a fill's saved area `mask` covers `point` (page points).
    static func mask(_ mask: Data, contains point: CGPoint) -> Bool {
        guard let image = maskImage(mask) else { return false }
        let x = Int(point.x * pixelsPerPoint), y = Int(point.y * pixelsPerPoint)
        guard x >= 0, y >= 0, x < image.width, y < image.height,
              let gray = grayPixels(mask) else { return false }
        return gray[y * image.width + x] > 127
    }

    /// True when every white pixel of the mask `inner` is white in `outer`,
    /// so a fill through `outer` covers all of one through `inner`.
    static func mask(_ inner: Data, isInside outer: Data) -> Bool {
        guard let a = grayPixels(inner), let b = grayPixels(outer), a.count == b.count else { return false }
        for i in 0..<a.count where a[i] > 127 && b[i] <= 127 { return false }
        return true
    }

    private static func png(gray: [UInt8], width: Int, height: Int) -> Data? {
        let data = gray.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8,
                bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
              )
        else { return nil }
        let out = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return out as Data
    }

    /// Masks decoded once and kept, since the fill picture is redrawn often.
    nonisolated(unsafe) private static let maskImages = NSCache<NSData, CGImage>()

    private static func maskImage(_ data: Data) -> CGImage? {
        let key = data as NSData
        if let cached = maskImages.object(forKey: key) { return cached }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return nil }
        maskImages.setObject(image, forKey: key)
        return image
    }

    private static func grayPixels(_ data: Data) -> [UInt8]? {
        guard let image = maskImage(data) else { return nil }
        var gray = [UInt8](repeating: 0, count: image.width * image.height)
        let drawn = gray.withUnsafeMutableBytes { bytes -> Bool in
            guard let context = CGContext(
                data: bytes.baseAddress, width: image.width, height: image.height,
                bitsPerComponent: 8, bytesPerRow: image.width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        return drawn ? gray : nil
    }

    /// Paints `color` through a fill's saved area mask.
    private func paint(_ color: Color.Resolved, through maskData: Data, in context: CGContext) {
        guard let mask = Self.maskImage(maskData) else { return }
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: 0, width: width, height: height), mask: mask)
        context.setFillColor(CGColor(srgbRed: CGFloat(color.red), green: CGFloat(color.green),
                                     blue: CGFloat(color.blue), alpha: CGFloat(color.opacity)))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.restoreGState()
    }

    /// The fills as a picture of the page, at 2 pixels per point, or nil when
    /// nothing is filled. Each area takes the color of the last fill in it,
    /// and the color tucks under the lines beside it so no pale edge shows.
    /// Eraser swipes clear the color painted before them.
    func picture(of steps: [PageFill]) -> UIImage? {
        guard steps.contains(where: { !$0.isErase }),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                    | CGBitmapInfo.byteOrder32Little.rawValue
              )
        else { return nil }
        let whole = CGRect(x: 0, y: 0, width: width, height: height)

        // Older fills (without a saved area) between two erases are painted
        // together; a fill with its saved area is painted through it; an
        // erase clears what's been painted so far along its path.
        var batch: [PageFill] = []
        func paintBatch() {
            if let image = areas(filledBy: batch) { context.draw(image, in: whole) }
            batch = []
        }
        for step in steps {
            if let path = step.erasePath {
                paintBatch()
                erase(path, width: step.eraseWidth ?? 30, in: context)
            } else if let mask = step.areaMask {
                // Exactly where it was put, whatever the lines are now.
                paintBatch()
                paint(step.color, through: mask, in: context)
            } else {
                batch.append(step)
            }
        }
        paintBatch()

        guard let image = context.makeImage() else { return nil }
        return UIImage(cgImage: image, scale: Self.pixelsPerPoint, orientation: .up)
    }

    /// Clears `path` (page points) from `context`, with round ends like the
    /// Eraser's.
    private func erase(_ path: [CGPoint], width: CGFloat, in context: CGContext) {
        guard let first = path.first else { return }
        let k = Self.pixelsPerPoint
        // The bitmap's origin is its bottom-left; page points start top-left.
        func pixel(_ point: CGPoint) -> CGPoint {
            CGPoint(x: point.x * k, y: CGFloat(height) - point.y * k)
        }
        context.saveGState()
        context.setBlendMode(.clear)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        context.setLineWidth(width * k)
        context.move(to: pixel(first))
        // A tap without a swipe still clears a dot.
        for point in path.count > 1 ? Array(path.dropFirst()) : [first] {
            context.addLine(to: pixel(point))
        }
        context.strokePath()
        context.restoreGState()
    }

    /// The areas `fills` paint, as a picture of the page, or nil when they
    /// paint nothing.
    private func areas(filledBy fills: [PageFill]) -> CGImage? {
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
              let space = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        return CGImage(
            width: width, height: height,
            bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: space,
            // Native BGRA: each UInt32 is 0xAARRGGBB.
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                                     | CGBitmapInfo.byteOrder32Little.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true,
            intent: .defaultIntent
        )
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
    /// The Eraser swipe under the child's finger right now (page points),
    /// cleared from the fill as it goes. It's added to `fills` when the
    /// finger lifts.
    var liveErase: [CGPoint] = []
    var liveEraseWidth: CGFloat = 30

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
            if !liveErase.isEmpty {
                Canvas { context, _ in
                    var path = Path()
                    path.addLines(liveErase.map { CGPoint(x: $0.x * scale, y: $0.y * scale) })
                    if liveErase.count == 1, let dot = liveErase.first {
                        path.addLine(to: CGPoint(x: dot.x * scale, y: dot.y * scale))
                    }
                    context.stroke(path, with: .color(.black),
                                   style: StrokeStyle(lineWidth: liveEraseWidth * scale,
                                                      lineCap: .round, lineJoin: .round))
                }
                .blendMode(.destinationOut)
            }
        }
        .compositingGroup()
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
