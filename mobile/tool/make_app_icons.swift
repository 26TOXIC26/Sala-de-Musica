// Makes the icon of the app, its launch images and the icons of the web page from ONE picture:
// `assets/icons/logo.png`.
//
// Run it from the folder `mobile/` (it needs a Mac: it uses the picture tools of macOS):
//
//   swift tool/make_app_icons.swift
//
// It writes (and replaces) these files, so change the logo, run it again, and commit them:
//
//   Android  mipmap-*/ic_launcher.png             the icon of the phones before Android 8
//            mipmap-*/ic_launcher_foreground.png  the front layer of the round / square icon of
//                                                 Android 8 and later (its back is a color:
//                                                 res/values/colors.xml)
//            drawable-*/launch_logo.png           the picture of the start screen (before Android 12)
//   iOS      AppIcon.appiconset/*.png             every size that Contents.json asks for
//            LaunchImage.imageset/*.png           the picture of the start screen
//   web      favicon.png                          the little icon of the browser tab (only the
//                                                 headphones and the S: the name is too small there)
//   app      assets/images/logo_mark.png          the same headphones and S, 256 pixels, for the logo
//                                                 tile of the splash page, of Welcome and of the
//                                                 side bar (the name is written next to it)
//            icons/Icon-*.png                     the icon of an installed page (and of iOS)
//
// The logo is a picture with its own dark background (#090A0F). Every file here keeps that
// background, so the logo shows no frame on the dark start screens.

import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The background of the logo, and the color behind it on every start screen and icon.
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

/// An empty square picture. [opaque]: no transparent part (the stores want that for an icon).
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

/// One smoothing step to a square of [side] pixels.
func step(_ image: CGImage, to side: Int, opaque: Bool) -> CGImage {
  let context = canvas(side, opaque: opaque)
  context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
  return context.makeImage()!
}

/// The picture at [side] pixels. A big reduction is made in halves, so the thin lines
/// of the logo stay clean.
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

/// The logo in the middle of a [side] square. [share]: how much of the square it takes
/// (1 = all of it). [opaque]: on the background color, or on nothing.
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

// The densities of Android: the name of the folder, and how many pixels one dp has.
let densities: [(name: String, scale: Double)] = [
  ("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4),
]
let res = "android/app/src/main/res"

print("Android")
for density in densities {
  // The old icon: the whole logo, 48 dp.
  save(
    resized(logo, to: Int(48 * density.scale)),
    "\(res)/mipmap-\(density.name)/ic_launcher.png")
  // The new icon is 108 dp, and the phone shows a circle or a square of 72 dp in its middle
  // (and keeps only 66 dp safe). The farthest point of the headphones and of the name is 0.45
  // of the logo from its center, so the logo is 70 dp wide: 31.5 dp, inside the 33 dp.
  save(
    centered(logo, side: Int(108 * density.scale), share: 70.0 / 108, opaque: false),
    "\(res)/mipmap-\(density.name)/ic_launcher_foreground.png")
  // The start screen of Android before 12: the logo, 200 dp wide, in the middle.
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
  // "size" is in points ("83.5x83.5") and "scale" says how many pixels one point has ("2x").
  let points = Double((entry["size"] as! String).split(separator: "x")[0])!
  let scale = Double((entry["scale"] as! String).dropLast())!
  save(
    resized(logo, to: Int((points * scale).rounded())),
    "\(appIcons)/\(entry["filename"] as! String)")
}
// The start screen: the logo, 200 points wide, in the middle (LaunchScreen.storyboard).
for (suffix, scale) in [("", 1), ("@2x", 2), ("@3x", 3)] {
  save(
    resized(logo, to: 200 * scale),
    "ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage\(suffix).png")
}

print("web")
// The tab of a browser is 16 to 32 pixels wide: only the headphones and the S fit there. A square
// around them, with the name painted over by the background.
let mark = canvas(760, opaque: true)
mark.draw(
  logo.cropping(to: CGRect(x: 245, y: 140, width: 760, height: 760))!,
  in: CGRect(x: 0, y: 0, width: 760, height: 760))
mark.setFillColor(background)
// The picture starts at the top, the context at the bottom: this is the strip with the name.
mark.fill(CGRect(x: 0, y: 0, width: 760, height: 75))
save(resized(mark.makeImage()!, to: 64), "web/favicon.png")
save(resized(mark.makeImage()!, to: 256), "assets/images/logo_mark.png")
for side in [192, 512] {
  save(resized(logo, to: side), "web/icons/Icon-\(side).png")
  // A "maskable" icon is cut by the phone into any shape: the logo stays in the middle 80 percent.
  save(
    centered(logo, side: side, share: 0.8, opaque: true),
    "web/icons/Icon-maskable-\(side).png")
}
