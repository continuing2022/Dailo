import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let canvas: CGFloat = 1024
let output = "Dailo/Resources/Assets.xcassets/AppIcon.appiconset"
let assetURL = URL(fileURLWithPath: "Dailo/Resources/Assets.xcassets")

func assetColor(_ name: String) throws -> CGColor {
    let bytes = try Data(contentsOf: assetURL.appendingPathComponent("\(name).colorset/Contents.json"))
    guard let object = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
          let colors = object["colors"] as? [[String: Any]],
          let color = colors.first?["color"] as? [String: Any],
          let components = color["components"] as? [String: String],
          let red = components["red"].flatMap(Double.init),
          let green = components["green"].flatMap(Double.init),
          let blue = components["blue"].flatMap(Double.init) else {
        throw CocoaError(.fileReadCorruptFile)
    }
    return CGColor(red: red, green: green, blue: blue, alpha: 1)
}

let background = try assetColor("bg")
let foreground = try assetColor("ink")
let white = try assetColor("card")

func generate(size: Int, path: String) throws {
    guard let context = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { throw CocoaError(.coderInvalidValue) }
    context.scaleBy(x: CGFloat(size) / canvas, y: CGFloat(size) / canvas)
    context.setFillColor(background)
    context.fill(CGRect(x: 0, y: 0, width: canvas, height: canvas))
    let side = canvas * 0.62
    let inset = (canvas - side) / 2
    context.setFillColor(foreground)
    context.addPath(CGPath(
        roundedRect: CGRect(x: inset, y: inset, width: side, height: side),
        cornerWidth: 224, cornerHeight: 224, transform: nil
    ))
    context.fillPath()
    context.setStrokeColor(white)
    context.setLineWidth(62)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.move(to: CGPoint(x: 355, y: 510))
    context.addLine(to: CGPoint(x: 465, y: 400))
    context.addLine(to: CGPoint(x: 680, y: 625))
    context.strokePath()
    guard let image = context.makeImage(),
          let destination = CGImageDestinationCreateWithURL(
              URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil
          ) else { throw CocoaError(.fileWriteUnknown) }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
}

try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
try generate(size: 1024, path: "\(output)/AppIcon-1024.png")
try generate(size: 120, path: "Dailo/Resources/AppIcon-60@2x.png")
try generate(size: 180, path: "Dailo/Resources/AppIcon-60@3x.png")
try generate(size: 120, path: "Dailo/Resources/BrandIcon.png")
print("ICON OK: 1024×1024 RGB / no alpha")
