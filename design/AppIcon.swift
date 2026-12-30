import AppKit
import CoreGraphics

// Builds every app icon from the ColdBore artwork (coldbore-brand/coldbore-icon.jpeg).
// Run from the repository root:  swift design/AppIcon.swift
//
// The artwork is a rounded tile with a metal rim on a white background. iOS, watchOS and Android apply their own
// mask, so icons must be full-bleed squares. This removes the rim and white corners by continuing the carbon-fiber
// weave to the edges. The dial itself is not changed.

struct Pixels {
    let size: Int
    var data: [UInt8]   // RGBA, sRGB

    init(size: Int) {
        self.size = size
        data = [UInt8](repeating: 255, count: size * size * 4)
    }

    func luma(_ x: Int, _ y: Int) -> Int {
        let i = (y * size + x) * 4
        return (Int(data[i]) * 2 + Int(data[i + 1]) * 5 + Int(data[i + 2])) / 8
    }

    func isWhite(_ x: Int, _ y: Int) -> Bool {
        let i = (y * size + x) * 4
        return min(data[i], data[i + 1], data[i + 2]) > 190
    }
}

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
let opaque = CGImageAlphaInfo.noneSkipLast.rawValue

func load(_ path: String) -> Pixels {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil), image.width == image.height
    else { fatalError("Can't read a square image at \(path). Run this from the repository root.") }
    var pixels = Pixels(size: image.width)
    let size = image.width
    pixels.data.withUnsafeMutableBytes { buffer in
        let ctx = CGContext(data: buffer.baseAddress, width: size, height: size, bitsPerComponent: 8,
                            bytesPerRow: size * 4, space: sRGB, bitmapInfo: opaque)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    }
    return pixels
}

func write(_ pixels: Pixels, side: Int, to path: String) {
    var copy = pixels.data
    let image = copy.withUnsafeMutableBytes { buffer in
        CGContext(data: buffer.baseAddress, width: pixels.size, height: pixels.size, bitsPerComponent: 8,
                  bytesPerRow: pixels.size * 4, space: sRGB, bitmapInfo: opaque)!.makeImage()!
    }
    let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                        space: sRGB, bitmapInfo: opaque)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    print("wrote \(path) (\(side)x\(side))")
}

/// Distance in pixels from each pixel to the white background or the image border (two-pass chamfer).
func insetDistance(_ art: Pixels) -> [Float] {
    let n = art.size
    var outside = [Bool](repeating: false, count: n * n)
    var stack = [(0, 0), (n - 1, 0), (0, n - 1), (n - 1, n - 1)]
    while let (x, y) = stack.popLast() {
        guard x >= 0, y >= 0, x < n, y < n, !outside[y * n + x], art.isWhite(x, y) else { continue }
        outside[y * n + x] = true
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    }
    var d = [Float](repeating: 0, count: n * n)
    for y in 1..<(n - 1) { for x in 1..<(n - 1) where !outside[y * n + x] { d[y * n + x] = .greatestFiniteMagnitude } }
    let diagonal = Float(2).squareRoot()
    for y in 1..<(n - 1) {
        for x in 1..<(n - 1) {
            let i = y * n + x
            d[i] = min(d[i], d[i - 1] + 1, d[i - n] + 1, d[i - n - 1] + diagonal, d[i - n + 1] + diagonal)
        }
    }
    for y in (1..<(n - 1)).reversed() {
        for x in (1..<(n - 1)).reversed() {
            let i = y * n + x
            d[i] = min(d[i], d[i + 1] + 1, d[i + n] + 1, d[i + n + 1] + diagonal, d[i + n - 1] + diagonal)
        }
    }
    return d
}

/// The weave's repeat distance along one axis, found by matching a carbon-only patch against shifted copies.
func weavePeriod(_ art: Pixels, dx: Int, dy: Int) -> Int {
    var best = (error: Int.max, shift: 0)
    for shift in 30...64 {
        var error = 0
        for y in 170..<330 { for x in 170..<330 {
            let e = art.luma(x, y) - art.luma(x + dx * shift, y + dy * shift)
            error += e * e
        } }
        if error < best.error { best = (error, shift) }
    }
    return best.shift
}

/// Returns a full-bleed square with `margin` extra pixels of carbon fiber on every side of the artwork.
func fullBleed(_ art: Pixels, margin: Int) -> Pixels {
    let n = art.size
    let inset = insetDistance(art)
    let px = weavePeriod(art, dx: 1, dy: 0), py = weavePeriod(art, dx: 0, dy: 1)
    print("weave repeats every \(px)x\(py) px")
    let rim: Float = 30, feather: Float = 10
    let dialRadius = 0.457 * Double(n)   // includes the turret tabs on the dial's outer edge

    // Clean carbon: inside the rim and outside the dial.
    func isCarbon(_ x: Int, _ y: Int) -> Bool {
        guard x >= 0, y >= 0, x < n, y < n, inset[y * n + x] >= rim + feather else { return false }
        return hypot(Double(x) - Double(n) / 2, Double(y) - Double(n) / 2) > dialRadius
    }
    // Whole-weave steps toward the center, nearest first, so copied checks line up with their neighbors.
    let reach = (margin + 400) / min(px, py) + 1
    let steps = (0...reach).flatMap { i in (0...reach).map { j in (i, j) } }
        .sorted { hypot(Double($0.0 * px), Double($0.1 * py)) < hypot(Double($1.0 * px), Double($1.1 * py)) }

    var out = Pixels(size: n + margin * 2)
    for oy in 0..<out.size {
        for ox in 0..<out.size {
            let x = ox - margin, y = oy - margin, o = (oy * out.size + ox) * 4
            let inArt = x >= 0 && y >= 0 && x < n && y < n
            let depth = inArt ? inset[y * n + x] : 0
            let keep = min(max((depth - rim) / feather, 0), 1)   // 0 = all fill, 1 = all artwork
            if keep == 1 {
                for c in 0..<3 { out.data[o + c] = art.data[(y * n + x) * 4 + c] }
                continue
            }
            let sx = x < n / 2 ? px : -px, sy = y < n / 2 ? py : -py
            guard let step = steps.first(where: { isCarbon(x + $0.0 * sx, y + $0.1 * sy) })
            else { fatalError("No carbon to copy for \(x),\(y)") }
            let from = ((y + step.1 * sy) * n + x + step.0 * sx) * 4
            for c in 0..<3 {
                let fill = Float(art.data[from + c])
                let own = inArt ? Float(art.data[(y * n + x) * 4 + c]) : fill
                out.data[o + c] = UInt8((own * keep + fill * (1 - keep)).rounded())
            }
        }
    }
    return out
}

let art = load("coldbore-brand/coldbore-icon.jpeg")
let icon = fullBleed(art, margin: 0)
write(icon, side: 1024, to: "BallisticsCalculator/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
write(icon, side: 1024, to: "BallisticsWatch/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
write(icon, side: 512, to: "web/public/icon-512.png")
write(icon, side: 192, to: "web/public/icon-192.png")
write(icon, side: 180, to: "web/public/icon-180.png")
write(icon, side: 64, to: "web/public/favicon.png")
// Android may crop a maskable icon to the middle 80%, so this one gets extra background around the dial.
write(fullBleed(art, margin: art.size / 8), side: 512, to: "web/public/icon-maskable-512.png")
