// Renders the app icon: a window with aurora rays and two spruces in front of it, in the flat
// one-colour style shared with Monthy and Gym Notebook, so the three read as one family.
// Development tool only. Usage: swift tools/render-app-icon.swift
// Writes the default, dark and tinted 1024×1024 PNGs into the AppIcon asset.
import AppKit

let out = "Revontulet/Resources/Assets.xcassets/AppIcon.appiconset"

func rgb(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: 1)
}

/// A spruce with three tiers and a trunk; `x` is its centre and `top` its tip.
func spruce(x: CGFloat, top: CGFloat, height: CGFloat, width: CGFloat) -> CGPath {
    // The right side from the tip down: half-width as a fraction of `width / 2`, and the height fraction.
    let outline: [(CGFloat, CGFloat)] = [(0.62, 0.32), (0.34, 0.32), (0.82, 0.60), (0.46, 0.60), (1, 0.88)]
    let right = outline.map { CGPoint(x: width / 2 * $0.0, y: top + height * $0.1) }
        + [CGPoint(x: 22, y: top + height * 0.88), CGPoint(x: 22, y: top + height)]
    let path = CGMutablePath()
    path.addLines(between: [CGPoint(x: x, y: top)] + right.map { CGPoint(x: x + $0.x, y: $0.y) }
        + right.reversed().map { CGPoint(x: x - $0.x, y: $0.y) })
    path.closeSubpath()
    return path
}

func render(_ name: String, ground: Int, object: Int) {
    // No alpha channel: App Store icons must be opaque.
    let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    // y runs down from the top, as in the design.
    ctx.translateBy(x: 0, y: 1024)
    ctx.scaleBy(x: 1, y: -1)
    func fill(_ color: Int, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) {
        ctx.setFillColor(rgb(color))
        ctx.addPath(CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil))
        ctx.fillPath()
    }
    fill(ground, 0, 0, 1024, 1024)
    // The window frame.
    fill(object, 152, 132, 720, 672, 96)
    fill(ground, 236, 216, 552, 504, 12)
    // The aurora: rays with round tops, whose feet follow one wave (left, control and right y).
    let rays: [(x: CGFloat, width: CGFloat, top: CGFloat, left: CGFloat, control: CGFloat, right: CGFloat)] = [
        (280, 74, 312, 500, 477, 461), (378, 73, 248, 454, 445, 453), (475, 74, 314, 460, 473, 489),
        (573, 73, 372, 498, 511, 508), (670, 74, 301, 504, 495, 472),
    ]
    ctx.setFillColor(rgb(object))
    for ray in rays {
        let r = ray.width / 2
        ctx.move(to: CGPoint(x: ray.x, y: ray.left))
        ctx.addArc(center: CGPoint(x: ray.x + r, y: ray.top + r), radius: r, startAngle: .pi, endAngle: 0, clockwise: false)
        ctx.addLine(to: CGPoint(x: ray.x + ray.width, y: ray.right))
        ctx.addQuadCurve(to: CGPoint(x: ray.x, y: ray.left), control: CGPoint(x: ray.x + r, y: ray.control))
        ctx.fillPath()
    }
    // The spruces over the frame's lower right edge, with a gap of ground around both.
    let spruces = [spruce(x: 556, top: 560, height: 340, width: 210), spruce(x: 722, top: 640, height: 260, width: 170)]
    ctx.setLineJoin(.round)
    for (color, line) in [(ground, 60), (object, 12)] as [(Int, CGFloat)] {
        ctx.setFillColor(rgb(color))
        ctx.setStrokeColor(rgb(color))
        ctx.setLineWidth(line)
        for tree in spruces {
            ctx.addPath(tree)
            ctx.drawPath(using: .fillStroke)
        }
    }

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(name).png"))
}

render("AppIcon", ground: 0x0b8465, object: 0xf2f2f2)
render("AppIcon-Dark", ground: 0x161616, object: 0x22b88f)
render("AppIcon-Tinted", ground: 0x000000, object: 0xf2f2f2)
