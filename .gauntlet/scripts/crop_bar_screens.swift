import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func cropScreen(inputPath: String, outputPath: String, rectFraction: CGRect) {
    let url = URL(fileURLWithPath: inputPath)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        print("Failed to load \(inputPath)")
        return
    }
    let w = CGFloat(img.width)
    let h = CGFloat(img.height)
    let cropRect = CGRect(
        x: round(rectFraction.origin.x * w),
        y: round(rectFraction.origin.y * h),
        width: round(rectFraction.size.width * w),
        height: round(rectFraction.size.height * h)
    )
    guard let cropped = img.cropping(to: cropRect) else {
        print("Failed to crop \(inputPath)")
        return
    }
    let outUrl = URL(fileURLWithPath: outputPath)
    try? FileManager.default.createDirectory(at: outUrl.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(outUrl as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, cropped, nil)
    CGImageDestinationFinalize(dest)
    print("Cropped -> \(outputPath) (\(cropped.width)x\(cropped.height))")
}

let base = "/Users/xia/mobile_project/apsis/.gauntlet/bar_reference"

// Sky Guide upright iPhone frames (Explore, ISS Pass, News, Calendar)
for i in [3, 4, 6, 7] {
    cropScreen(
        inputPath: "\(base)/skyguide_iphone_\(i).png",
        outputPath: "\(base)/cropped/skyguide_iphone_\(i).png",
        rectFraction: CGRect(x: 0.088, y: 0.242, width: 0.824, height: 0.745)
    )
}

// Sky Guide upright iPad frames (AR/Constellations, Trails, Eclipse Split, Deep Zoom)
for i in [1, 2, 4, 5, 6, 7] {
    cropScreen(
        inputPath: "\(base)/skyguide_ipad_\(i).png",
        outputPath: "\(base)/cropped/skyguide_ipad_\(i).png",
        rectFraction: CGRect(x: 0.125, y: 0.245, width: 0.750, height: 0.745)
    )
}

// Brilliant upright iPhone frames (Card UI inside light stone marketing border)
for i in [1, 2, 3, 4, 5, 6, 7] {
    cropScreen(
        inputPath: "\(base)/brilliant_iphone_\(i).png",
        outputPath: "\(base)/cropped/brilliant_iphone_\(i).png",
        rectFraction: CGRect(x: 0.070, y: 0.270, width: 0.860, height: 0.670)
    )
}

// Brilliant upright iPad frames
for i in [1, 2, 3, 4, 5, 6, 7] {
    cropScreen(
        inputPath: "\(base)/brilliant_ipad_\(i).png",
        outputPath: "\(base)/cropped/brilliant_ipad_\(i).png",
        rectFraction: CGRect(x: 0.095, y: 0.265, width: 0.810, height: 0.725)
    )
}
