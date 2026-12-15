// Draws the 1024px app icon: dark tile, jog dial with ticks, white play/pause core.
// Usage: swift tools/make-icon.swift out.png
import AppKit

let S: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(colorSpace: cs, components: [r/255, g/255, b/255, a])! }

// Tile (macOS grid: 824px body inside 1024 with soft shadow)
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: rgb(0, 0, 0, 0.45))
ctx.addPath(tilePath); ctx.setFillColor(rgb(20, 20, 25)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addPath(tilePath); ctx.clip()
let bg = CGGradient(colorsSpace: cs, colors: [rgb(44, 44, 54), rgb(14, 14, 18)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
// soft iris glow behind the dial
let glow = CGGradient(colorsSpace: cs, colors: [rgb(139, 141, 255, 0.30), rgb(139, 141, 255, 0)] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 470), startRadius: 0, endCenter: CGPoint(x: 512, y: 470), endRadius: 420, options: [])
ctx.restoreGState()
// top edge highlight
ctx.saveGState()
ctx.addPath(tilePath); ctx.setStrokeColor(rgb(255, 255, 255, 0.10)); ctx.setLineWidth(3); ctx.strokePath()
ctx.restoreGState()

let c = CGPoint(x: 512, y: 512)
// Dial body
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: rgb(0, 0, 0, 0.6))
ctx.addEllipse(in: CGRect(x: c.x - 300, y: c.y - 300, width: 600, height: 600))
ctx.setFillColor(rgb(30, 30, 37)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: c.x - 300, y: c.y - 300, width: 600, height: 600)); ctx.clip()
let dial = CGGradient(colorsSpace: cs, colors: [rgb(46, 46, 56), rgb(22, 22, 27)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(dial, start: CGPoint(x: 512, y: 812), end: CGPoint(x: 512, y: 212), options: [])
ctx.restoreGState()
ctx.addEllipse(in: CGRect(x: c.x - 300, y: c.y - 300, width: 600, height: 600))
ctx.setStrokeColor(rgb(255, 255, 255, 0.08)); ctx.setLineWidth(3); ctx.strokePath()

// Ticks around the ring (brighter arc on the right = "spinning forward")
for i in 0..<40 {
    let a = CGFloat(i) / 40 * 2 * .pi
    let lit = i >= 3 && i <= 9
    let r1: CGFloat = 248, r2: CGFloat = lit ? 278 : 270
    ctx.move(to: CGPoint(x: c.x + sin(a) * r1, y: c.y + cos(a) * r1))
    ctx.addLine(to: CGPoint(x: c.x + sin(a) * r2, y: c.y + cos(a) * r2))
    ctx.setStrokeColor(lit ? rgb(160, 162, 255, 0.95) : rgb(255, 255, 255, 0.22))
    ctx.setLineWidth(lit ? 10 : 7); ctx.setLineCap(.round); ctx.strokePath()
}

// White core
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: rgb(0, 0, 0, 0.55))
ctx.addEllipse(in: CGRect(x: c.x - 150, y: c.y - 150, width: 300, height: 300))
ctx.setFillColor(rgb(244, 244, 247)); ctx.fillPath()
ctx.restoreGState()
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: c.x - 150, y: c.y - 150, width: 300, height: 300)); ctx.clip()
let core = CGGradient(colorsSpace: cs, colors: [rgb(255, 255, 255), rgb(222, 222, 228)] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(core, start: CGPoint(x: 512, y: 662), end: CGPoint(x: 512, y: 362), options: [])
ctx.restoreGState()

// Play / pause glyph
ctx.setFillColor(rgb(12, 12, 15))
let tri = CGMutablePath()
tri.move(to: CGPoint(x: 444, y: 568)); tri.addLine(to: CGPoint(x: 444, y: 456)); tri.addLine(to: CGPoint(x: 528, y: 512)); tri.closeSubpath()
ctx.addPath(tri); ctx.setLineJoin(.round); ctx.setLineWidth(14); ctx.setStrokeColor(rgb(12, 12, 15)); ctx.drawPath(using: .fillStroke)
for x in [548.0, 580.0] {
    ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: 452, width: 20, height: 120), cornerWidth: 9, cornerHeight: 9, transform: nil))
    ctx.fillPath()
}

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
