import AppKit
import CoreGraphics

// Renders the app icon: a scope view with a BDC-style reticle and an orange hold dot.
let size = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"
let cs = CGColorSpaceCreateDeviceRGB()
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let S = CGFloat(size)
let c = CGPoint(x: S / 2, y: S / 2)

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: cs, components: [r / 255, g / 255, b / 255, a])!
}

// Background: deep charcoal-olive gradient.
let bg = CGGradient(colorsSpace: cs, colors: [rgb(44, 48, 40), rgb(18, 20, 17)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: S), end: CGPoint(x: S, y: 0), options: [])

// Scope tube / eyepiece ring.
let outerR: CGFloat = 452
let ringR: CGFloat = 414
ctx.setFillColor(rgb(10, 11, 10))
ctx.fillEllipse(in: CGRect(x: c.x - outerR, y: c.y - outerR, width: outerR * 2, height: outerR * 2))
let ringGrad = CGGradient(colorsSpace: cs, colors: [rgb(92, 96, 88), rgb(36, 38, 34)] as CFArray, locations: [0, 1])!
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: c.x - 440, y: c.y - 440, width: 880, height: 880))
ctx.addEllipse(in: CGRect(x: c.x - ringR - 6, y: c.y - ringR - 6, width: (ringR + 6) * 2, height: (ringR + 6) * 2))
ctx.clip(using: .evenOdd)
ctx.drawLinearGradient(ringGrad, start: CGPoint(x: 0, y: S), end: CGPoint(x: S, y: 0), options: [])
ctx.restoreGState()

// Lens: bright field-of-view with a soft vignette.
let lens = CGRect(x: c.x - ringR, y: c.y - ringR, width: ringR * 2, height: ringR * 2)
ctx.saveGState()
ctx.addEllipse(in: lens)
ctx.clip()
let sky = CGGradient(colorsSpace: cs, colors: [rgb(236, 230, 214), rgb(204, 196, 172)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(sky, start: CGPoint(x: c.x, y: c.y + ringR), end: CGPoint(x: c.x, y: c.y - ringR), options: [])
let vignette = CGGradient(colorsSpace: cs, colors: [rgb(0, 0, 0, 0), rgb(0, 0, 0, 0), rgb(0, 0, 0, 0.45)] as CFArray,
                          locations: [0, 0.72, 1])!
ctx.drawRadialGradient(vignette, startCenter: c, startRadius: 0, endCenter: c, endRadius: ringR, options: [])

// Reticle (MOA scale: 1 MOA = u points). Image y-axis points up, so "down" is negative.
let u: CGFloat = 24
let ink = rgb(22, 22, 20)
ctx.setStrokeColor(ink)
ctx.setLineCap(.butt)
func line(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ w: CGFloat) {
    ctx.setLineWidth(w)
    ctx.move(to: CGPoint(x: c.x + x1 * u, y: c.y + y1 * u))
    ctx.addLine(to: CGPoint(x: c.x + x2 * u, y: c.y + y2 * u))
    ctx.strokePath()
}
let edge = ringR / u + 1
// Heavy posts.
line(-edge, 0, -8, 0, 30)
line(8, 0, edge, 0, 30)
line(0, edge, 0, 8, 30)
line(0, -11, 0, -edge, 30)
// Fine crosshair.
line(-8, 0, 8, 0, 9)
line(0, 8, 0, -11, 9)
// Windage hashes every 2 MOA.
for x in [2.0, 4.0, 6.0] as [CGFloat] {
    line(x, -0.9, x, 0.9, 9)
    line(-x, -0.9, -x, 0.9, 9)
}
// Holdover hashes at 1.5, 4.5, 7.5 MOA.
for y in [1.5, 4.5, 7.5] as [CGFloat] {
    line(-1.3, -y, 1.3, -y, 10)
}

// Orange hold dot on the 2nd hashmark, with a halo.
let hold = CGPoint(x: c.x, y: c.y - 4.5 * u)
ctx.setStrokeColor(rgb(255, 149, 0, 0.55))
ctx.setLineWidth(10)
ctx.strokeEllipse(in: CGRect(x: hold.x - 50, y: hold.y - 50, width: 100, height: 100))
ctx.setFillColor(rgb(255, 149, 0))
ctx.fillEllipse(in: CGRect(x: hold.x - 32, y: hold.y - 32, width: 64, height: 64))

ctx.restoreGState()

// Lens glint.
ctx.saveGState()
ctx.addEllipse(in: lens)
ctx.clip()
let glint = CGGradient(colorsSpace: cs, colors: [rgb(255, 255, 255, 0.35), rgb(255, 255, 255, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glint, startCenter: CGPoint(x: c.x - 170, y: c.y + 190), startRadius: 0,
                       endCenter: CGPoint(x: c.x - 170, y: c.y + 190), endRadius: 240, options: [])
ctx.restoreGState()

let image = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: image)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
