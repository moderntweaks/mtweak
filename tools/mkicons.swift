// SPDX-License-Identifier: MIT
// mkicons.swift: draws the source's and Tumble's icons into site/ (kept in the repository; run
// again only to change them): swift tools/mkicons.swift
import AppKit

func icon(_ path: String, top: NSColor, bottom: NSColor, turns: [CGFloat]) {
  let side = 256
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                             hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  NSGradient(starting: bottom, ending: top)!.draw(in: NSRect(x: 0, y: 0, width: side, height: side), angle: 90)
  let cell: CGFloat = 78, gap: CGFloat = 26, start = (CGFloat(side) - cell * 2 - gap) / 2
  for (i, turn) in turns.enumerated() {
    let x = start + CGFloat(i % 2) * (cell + gap), y = start + CGFloat(1 - i / 2) * (cell + gap)
    let move = NSAffineTransform()
    move.translateX(by: x + cell / 2, yBy: y + cell / 2)
    move.rotate(byDegrees: turn)
    NSGraphicsContext.saveGraphicsState()
    move.concat()
    NSColor.white.withAlphaComponent(i == 3 ? 0.82 : 1).setFill()
    NSBezierPath(roundedRect: NSRect(x: -cell / 2, y: -cell / 2, width: cell, height: cell), xRadius: 20, yRadius: 20).fill()
    NSGraphicsContext.restoreGraphicsState()
  }
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let blue = NSColor(srgbRed: 0.04, green: 0.42, blue: 1, alpha: 1), deep = NSColor(srgbRed: 0.02, green: 0.25, blue: 0.78, alpha: 1)
icon("site/repo/CydiaIcon.png", top: blue, bottom: deep, turns: [0, -14, 9, -32])
icon("site/tweaks/tumble/icon.png", top: NSColor(srgbRed: 1, green: 0.62, blue: 0.04, alpha: 1),
     bottom: NSColor(srgbRed: 1, green: 0.22, blue: 0.37, alpha: 1), turns: [-8, -22, -38, -58])
