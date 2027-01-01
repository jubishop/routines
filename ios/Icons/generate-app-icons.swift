// Copyright Justin Bishop, 2027

// Draws the app icons into Routines/Assets.xcassets: a white arrow looping around a checkmark, on
// the light-mode accent color for Routines and on a lighter green for Routines Dev. Each is one
// opaque 1024-pixel PNG, since App Store Connect rejects an icon with an alpha channel, and iOS
// rounds the corners itself.
//
// Run it from any directory after changing the drawing, and commit the images:
//
//   swift ios/Icons/generate-app-icons.swift

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

private enum IconError: Error {
  case drawing(String)
  case writing(URL)
}

private let iconSide = 1024

// In pixels from the icon's center, with y growing downward, and angles in radians clockwise from
// the right.
private enum Drawing {
  static let lineWidth: CGFloat = 76
  static let radius: CGFloat = 290
  // The loop's gap is at the top and its arrowhead at the top left, clear of the checkmark even in
  // the smallest icon.
  static let loopStart: CGFloat = -1
  static let loopEnd: CGFloat = 4.1
  static let checkmark = [
    CGPoint(x: -126, y: 6), CGPoint(x: -36, y: 96), CGPoint(x: 126, y: -84),
  ]
  // The arrowhead, pointing along y from the loop's end at the origin. Stroking it in the corner
  // width rounds its corners and adds half that width to each side.
  static let arrowhead = [
    CGPoint(x: -86, y: 0), CGPoint(x: 86, y: 0), CGPoint(x: 0, y: 124),
  ]
  static let cornerWidth: CGFloat = 44
  // Turns the arrowhead inward, since the loop would curve on along its length.
  static let arrowheadTurn: CGFloat = 0.2
}

private func color(_ hex: Int) -> CGColor {
  CGColor(
    srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
    green: CGFloat((hex >> 8) & 0xFF) / 255,
    blue: CGFloat(hex & 0xFF) / 255,
    alpha: 1
  )
}

private func drawIcon(background: Int) throws -> CGImage {
  guard let space = CGColorSpace(name: CGColorSpace.sRGB),
    let context = CGContext(
      data: nil,
      width: iconSide,
      height: iconSide,
      bitsPerComponent: 8,
      bytesPerRow: 0,
      space: space,
      // No alpha channel, so the PNG has none.
      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )
  else {
    throw IconError.drawing("couldn't create an sRGB bitmap context")
  }
  let side = CGFloat(iconSide)
  context.setFillColor(color(background))
  context.fill(CGRect(x: 0, y: 0, width: side, height: side))

  context.translateBy(x: side / 2, y: side / 2)
  context.scaleBy(x: 1, y: -1)
  context.setFillColor(color(0xFFFFFF))
  context.setStrokeColor(color(0xFFFFFF))
  context.setLineCap(.round)
  context.setLineJoin(.round)

  context.setLineWidth(Drawing.lineWidth)
  context.addArc(
    center: .zero,
    radius: Drawing.radius,
    startAngle: Drawing.loopStart,
    endAngle: Drawing.loopEnd,
    clockwise: false
  )
  context.strokePath()
  context.addLines(between: Drawing.checkmark)
  context.strokePath()

  // Turned to the loop's end, x points away from the center and y along the loop.
  context.rotate(by: Drawing.loopEnd)
  context.translateBy(x: Drawing.radius, y: 0)
  context.rotate(by: Drawing.arrowheadTurn)
  context.setLineWidth(Drawing.cornerWidth)
  context.addLines(between: Drawing.arrowhead)
  context.closePath()
  context.drawPath(using: .fillStroke)

  guard let image = context.makeImage() else {
    throw IconError.drawing("couldn't make the image")
  }
  return image
}

private func writePNG(_ image: CGImage, to url: URL) throws {
  guard
    let destination = CGImageDestinationCreateWithURL(
      url as CFURL,
      UTType.png.identifier as CFString,
      1,
      nil
    )
  else {
    throw IconError.writing(url)
  }
  CGImageDestinationAddImage(destination, image, nil)
  guard CGImageDestinationFinalize(destination) else {
    throw IconError.writing(url)
  }
}

let assets = URL(filePath: #filePath)
  .deletingLastPathComponent()
  .deletingLastPathComponent()
  .appending(path: "Routines/Assets.xcassets")
// Each icon set's name, which the variants' .xcconfig files pick, and its background.
let icons = [("AppIcon", 0x096E53), ("DevAppIcon", 0x2FA882)]

do {
  for (name, background) in icons {
    let url = assets.appending(path: "\(name).appiconset/\(name).png")
    try writePNG(try drawIcon(background: background), to: url)
    print("Wrote \(url.path)")
  }
} catch {
  FileHandle.standardError.write(Data("generate-app-icons: \(error)\n".utf8))
  exit(1)
}
