// SPDX-License-Identifier: MIT
// Draws Seedling, a small original icon theme, in the IconBundles layout that Mosaic,
// SnowBoard, NeonBoard and Anemone read: IconBundles/<bundle id>-large.png. Run by build.sh:
// swift mkicons.swift FOLDER
import AppKit

let out = CommandLine.arguments[1]
let apps: [(String, [UInt32], String)] = [
    ("com.apple.mobilesafari", [0x2EC4B6, 0x0B6E4F], "compass"),
    ("com.apple.Preferences", [0x8D99AE, 0x2B2D42], "gear"),
    ("com.apple.mobileslideshow", [0xFFB703, 0xFB5607], "flower"),
    ("com.apple.camera", [0x6C757D, 0x212529], "lens"),
    ("com.apple.Maps", [0x90BE6D, 0x277DA1], "pin"),
    ("com.apple.mobilenotes", [0xFFE066, 0xF4A261], "lines"),
    ("com.apple.mobilecal", [0xFF6B6B, 0xC9184A], "grid"),
    ("com.apple.mobiletimer", [0x4361EE, 0x3A0CA3], "clock"),
    ("com.apple.MobileSMS", [0x80ED99, 0x38B000], "bubble"),
    ("com.apple.mobilemail", [0x4CC9F0, 0x4361EE], "envelope"),
    ("com.apple.Music", [0xF72585, 0x7209B7], "note"),
    ("com.apple.weather", [0x48CAE4, 0x0077B6], "sun"),
    ("com.apple.AppStore", [0x00B4D8, 0x03045E], "plus"),
    ("com.apple.mobilephone", [0x52B788, 0x1B4332], "dot"),
]

func color(_ v: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
            blue: CGFloat(v & 255) / 255, alpha: 1)
}

func draw(_ glyph: String, in c: CGContext, size s: CGFloat) {
    c.setStrokeColor(NSColor.white.cgColor)
    c.setFillColor(NSColor.white.cgColor)
    c.setLineWidth(s * 0.06)
    c.setLineCap(.round)
    let m = s / 2
    switch glyph {
    case "compass":
        c.strokeEllipse(in: CGRect(x: s * 0.2, y: s * 0.2, width: s * 0.6, height: s * 0.6))
        c.move(to: CGPoint(x: m - s * 0.12, y: m - s * 0.12)); c.addLine(to: CGPoint(x: m + s * 0.16, y: m + s * 0.16)); c.strokePath()
    case "gear":
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4
            c.move(to: CGPoint(x: m + cos(a) * s * 0.2, y: m + sin(a) * s * 0.2))
            c.addLine(to: CGPoint(x: m + cos(a) * s * 0.32, y: m + sin(a) * s * 0.32))
        }
        c.strokePath(); c.strokeEllipse(in: CGRect(x: m - s * 0.14, y: m - s * 0.14, width: s * 0.28, height: s * 0.28))
    case "flower":
        for i in 0..<6 {
            let a = CGFloat(i) * .pi / 3
            c.fillEllipse(in: CGRect(x: m + cos(a) * s * 0.17 - s * 0.1, y: m + sin(a) * s * 0.17 - s * 0.1, width: s * 0.2, height: s * 0.2))
        }
    case "lens":
        c.strokeEllipse(in: CGRect(x: s * 0.28, y: s * 0.28, width: s * 0.44, height: s * 0.44))
        c.fillEllipse(in: CGRect(x: m - s * 0.08, y: m - s * 0.08, width: s * 0.16, height: s * 0.16))
    case "pin":
        c.fillEllipse(in: CGRect(x: m - s * 0.15, y: m - s * 0.02, width: s * 0.3, height: s * 0.3))
        c.move(to: CGPoint(x: m, y: s * 0.2)); c.addLine(to: CGPoint(x: m, y: m)); c.strokePath()
    case "lines":
        for i in 0..<4 { let y = s * (0.3 + CGFloat(i) * 0.13); c.move(to: CGPoint(x: s * 0.27, y: y)); c.addLine(to: CGPoint(x: s * 0.73, y: y)) }
        c.strokePath()
    case "grid":
        for i in 0..<3 { for j in 0..<3 {
            c.fillEllipse(in: CGRect(x: s * (0.25 + CGFloat(i) * 0.2), y: s * (0.25 + CGFloat(j) * 0.2), width: s * 0.1, height: s * 0.1))
        } }
    case "clock":
        c.strokeEllipse(in: CGRect(x: s * 0.2, y: s * 0.2, width: s * 0.6, height: s * 0.6))
        c.move(to: CGPoint(x: m, y: m)); c.addLine(to: CGPoint(x: m, y: m + s * 0.2))
        c.move(to: CGPoint(x: m, y: m)); c.addLine(to: CGPoint(x: m + s * 0.14, y: m)); c.strokePath()
    case "bubble":
        c.fillEllipse(in: CGRect(x: s * 0.2, y: s * 0.3, width: s * 0.6, height: s * 0.45))
        c.move(to: CGPoint(x: s * 0.3, y: s * 0.38)); c.addLine(to: CGPoint(x: s * 0.24, y: s * 0.22)); c.addLine(to: CGPoint(x: s * 0.42, y: s * 0.33)); c.fillPath()
    case "envelope":
        c.stroke(CGRect(x: s * 0.22, y: s * 0.3, width: s * 0.56, height: s * 0.4))
        c.move(to: CGPoint(x: s * 0.22, y: s * 0.7)); c.addLine(to: CGPoint(x: m, y: s * 0.48)); c.addLine(to: CGPoint(x: s * 0.78, y: s * 0.7)); c.strokePath()
    case "note":
        c.fillEllipse(in: CGRect(x: s * 0.28, y: s * 0.25, width: s * 0.18, height: s * 0.14))
        c.move(to: CGPoint(x: s * 0.45, y: s * 0.32)); c.addLine(to: CGPoint(x: s * 0.45, y: s * 0.75)); c.addLine(to: CGPoint(x: s * 0.68, y: s * 0.68)); c.strokePath()
    case "sun":
        c.fillEllipse(in: CGRect(x: m - s * 0.13, y: m - s * 0.13, width: s * 0.26, height: s * 0.26))
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4
            c.move(to: CGPoint(x: m + cos(a) * s * 0.21, y: m + sin(a) * s * 0.21))
            c.addLine(to: CGPoint(x: m + cos(a) * s * 0.3, y: m + sin(a) * s * 0.3))
        }
        c.strokePath()
    case "plus":
        c.move(to: CGPoint(x: m, y: s * 0.27)); c.addLine(to: CGPoint(x: m, y: s * 0.73))
        c.move(to: CGPoint(x: s * 0.27, y: m)); c.addLine(to: CGPoint(x: s * 0.73, y: m)); c.strokePath()
    default:
        c.fillEllipse(in: CGRect(x: m - s * 0.16, y: m - s * 0.16, width: s * 0.32, height: s * 0.32))
    }
}

for (bundle, colors, glyph) in apps {
    for (scale, suffix) in [(2, "-large@2x.png"), (3, "-large@3x.png"), (3, "-large.png")] {
        let s = CGFloat(60 * scale)
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let c = CGContext(data: nil, width: Int(s), height: Int(s), bitsPerComponent: 8, bytesPerRow: 0,
                          space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let g = CGGradient(colorsSpace: cs, colors: [color(colors[0]).cgColor, color(colors[1]).cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
        draw(glyph, in: c, size: s)
        let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/\(bundle)\(suffix)"))
    }
}
print("ok \(apps.count)")
