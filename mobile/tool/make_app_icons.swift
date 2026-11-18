import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let background = CGColor(
  colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
  components: [9.0 / 255, 10.0 / 255, 15.0 / 255, 1])!

let folder = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func fail(_ message: String) -> Never {
  FileHandle.standardError.write(Data("make_app_icons: \(message)\n".utf8))
  exit(1)
}

func load(_ path: String) -> CGImage {
  guard let source = CGImageSourceCreateWithURL(folder.appendingPathComponent(path) as CFURL, nil),
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
  else { fail("cannot read \(path) (run this from the folder mobile/)") }
  return image
}

func canvas(_ side: Int, opaque: Bool) -> CGContext {
  let info = opaque ? CGImageAlphaInfo.noneSkipLast : CGImageAlphaInfo.premultipliedLast
  guard
    let context = CGContext(
      data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue)
  else { fail("cannot make a picture of \(side) pixels") }
  context.interpolationQuality = .high
  if opaque {
    context.setFillColor(background)
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
  }
  return context
}

func step(_ image: CGImage, to side: Int, opaque: Bool) -> CGImage {
  let context = canvas(side, opaque: opaque)
  context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
  return context.makeImage()!
}

func resized(_ image: CGImage, to side: Int, opaque: Bool = true) -> CGImage {
  var current = image
  while current.width > side * 2 {
    current = step(current, to: current.width / 2, opaque: opaque)
  }
  return step(current, to: side, opaque: opaque)
}

func save(_ image: CGImage, _ path: String) {
  let url = folder.appendingPathComponent(path)
  try? FileManager.default.createDirectory(
    at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  guard let target = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
  else { fail("cannot write \(path)") }
  CGImageDestinationAddImage(target, image, nil)
  guard CGImageDestinationFinalize(target) else { fail("cannot write \(path)") }
  print("  \(path)  \(image.width)x\(image.height)")
}

func centered(_ logo: CGImage, side: Int, share: Double, opaque: Bool) -> CGImage {
  let inner = Int((Double(side) * share).rounded())
  let context = canvas(side, opaque: opaque)
  let offset = (side - inner) / 2
  context.draw(
    resized(logo, to: inner), in: CGRect(x: offset, y: offset, width: inner, height: inner))
  return context.makeImage()!
}

let logo = load("assets/icons/logo.png")
guard logo.width == logo.height else { fail("the logo must be a square") }

let densities: [(name: String, scale: Double)] = [
  ("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4),
]
let res = "android/app/src/main/res"

print("Android")
for density in densities {
  save(
    resized(logo, to: Int(48 * density.scale)),
    "\(res)/mipmap-\(density.name)/ic_launcher.png")
  save(
    centered(logo, side: Int(108 * density.scale), share: 70.0 / 108, opaque: false),
    "\(res)/mipmap-\(density.name)/ic_launcher_foreground.png")
  save(
    resized(logo, to: Int(200 * density.scale)),
    "\(res)/drawable-\(density.name)/launch_logo.png")
}

print("iOS")
let appIcons = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
let contents = try! JSONSerialization.jsonObject(
  with: Data(contentsOf: folder.appendingPathComponent("\(appIcons)/Contents.json")))
  as! [String: Any]
for entry in contents["images"] as! [[String: Any]] {
  let points = Double((entry["size"] as! String).split(separator: "x")[0])!
  let scale = Double((entry["scale"] as! String).dropLast())!
  save(
    resized(logo, to: Int((points * scale).rounded())),
    "\(appIcons)/\(entry["filename"] as! String)")
}
for (suffix, scale) in [("", 1), ("@2x", 2), ("@3x", 3)] {
  save(
    resized(logo, to: 200 * scale),
    "ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage\(suffix).png")
}

print("web")
let mark = canvas(760, opaque: true)
mark.draw(
  logo.cropping(to: CGRect(x: 245, y: 140, width: 760, height: 760))!,
  in: CGRect(x: 0, y: 0, width: 760, height: 760))
mark.setFillColor(background)
mark.fill(CGRect(x: 0, y: 0, width: 760, height: 75))
save(resized(mark.makeImage()!, to: 64), "web/favicon.png")
save(resized(mark.makeImage()!, to: 256), "assets/images/logo_mark.png")
for side in [192, 512] {
  save(resized(logo, to: side), "web/icons/Icon-\(side).png")
  save(
    centered(logo, side: side, share: 0.8, opaque: true),
    "web/icons/Icon-maskable-\(side).png")
}
