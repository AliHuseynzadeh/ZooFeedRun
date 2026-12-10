import AppKit
import CoreGraphics
import Foundation

let size = 1024
let colorSpace = CGColorSpaceCreateDeviceRGB()
let context = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: size * 4,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!
context.setAllowsAntialiasing(true)
context.setShouldAntialias(true)
context.translateBy(x: 0, y: CGFloat(size))
context.scaleBy(x: 1, y: -1)

func color(_ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(red: red, green: green, blue: blue, alpha: alpha)
}

func ellipse(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ fill: CGColor) {
    context.setFillColor(fill)
    context.fillEllipse(in: CGRect(x: x, y: y, width: width, height: height))
}

func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ fill: CGColor) {
    ellipse(x - radius, y - radius, radius * 2, radius * 2, fill)
}

func line(_ points: [CGPoint], _ stroke: CGColor, _ width: CGFloat) {
    guard let first = points.first else { return }
    context.beginPath()
    context.move(to: first)
    for point in points.dropFirst() {
        context.addLine(to: point)
    }
    context.setStrokeColor(stroke)
    context.setLineWidth(width)
    context.setLineCap(.round)
    context.setLineJoin(.round)
    context.strokePath()
}

func polygon(_ points: [CGPoint], _ fill: CGColor) {
    guard let first = points.first else { return }
    context.beginPath()
    context.move(to: first)
    for point in points.dropFirst() {
        context.addLine(to: point)
    }
    context.closePath()
    context.setFillColor(fill)
    context.fillPath()
}

func star(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat, _ fill: CGColor) {
    let points = (0..<10).map { index -> CGPoint in
        let angle = -CGFloat.pi / 2 + CGFloat(index) * CGFloat.pi / 5
        let scale = index.isMultiple(of: 2) ? radius : radius * 0.38
        return CGPoint(x: x + cos(angle) * scale, y: y + sin(angle) * scale)
    }
    polygon(points, fill)
}

let radial = CGGradient(
    colorsSpace: colorSpace,
    colors: [color(0.11, 0.31, 0.84), color(0.02, 0.71, 0.83)] as CFArray,
    locations: [0, 1]
)!
context.drawRadialGradient(
    radial,
    startCenter: CGPoint(x: 345, y: 330),
    startRadius: 10,
    endCenter: CGPoint(x: 512, y: 512),
    endRadius: 920,
    options: [.drawsAfterEndLocation]
)

for ray in 0..<24 {
    let angle = CGFloat(ray) * 2 * CGFloat.pi / 24
    line(
        [CGPoint(x: 512, y: 500), CGPoint(x: 512 + cos(angle) * 760, y: 500 + sin(angle) * 760)],
        color(1, 0.82, 0.3, 0.09),
        25
    )
}

circle(512, 512, 484, color(1, 0.81, 0.31))
circle(512, 512, 466, color(0.08, 0.44, 0.81))
circle(512, 512, 451, color(0.22, 0.8, 0.85, 0.14))
line([CGPoint(x: 230, y: 171), CGPoint(x: 408, y: 92)], color(1, 1, 1, 0.52), 12)
line([CGPoint(x: 415, y: 89), CGPoint(x: 515, y: 73)], color(1, 1, 1, 0.35), 7)

let cx: CGFloat = 505
let cy: CGFloat = 520
circle(cx + 8, cy + 14, 363, color(0.65, 0.27, 0.09, 0.44))
circle(cx, cy, 358, color(0.98, 0.45, 0.09))
circle(cx - 18, cy - 25, 319, color(0.98, 0.8, 0.08))
circle(cx, cy + 6, 285, color(0.97, 0.49, 0.13))
for index in 0..<18 {
    let angle = CGFloat(index) * 2 * CGFloat.pi / 18
    let x = cx + cos(angle) * 302
    let y = cy + sin(angle) * 310
    circle(x, y, 72, color(0.98, 0.59, 0.14))
    circle(x - 9, y - 10, 40, color(1, 0.77, 0.25, 0.62))
}

for side: CGFloat in [-1, 1] {
    circle(cx + side * 277, cy - 168, 92, color(0.91, 0.39, 0.1))
    circle(cx + side * 277, cy - 168, 56, color(1, 0.72, 0.56))
    circle(cx + side * 280, cy - 180, 22, color(1, 0.87, 0.75))
}
circle(cx, cy + 9, 267, color(1, 0.87, 0.6))
circle(cx - 28, cy - 84, 187, color(1, 0.91, 0.72, 0.68))
ellipse(cx - 195, cy + 68, 170, 100, color(1, 0.59, 0.6, 0.57))
ellipse(cx + 25, cy + 68, 170, 100, color(1, 0.59, 0.6, 0.57))

for side: CGFloat in [-1, 1] {
    let eyeX = cx + side * 106
    let eyeY = cy - 28
    ellipse(eyeX - 76, eyeY - 84, 152, 182, color(0.77, 0.46, 0.2))
    ellipse(eyeX - 69, eyeY - 84, 138, 168, color(1, 1, 0.98))
    ellipse(eyeX + side * 4 - 39, eyeY - 42, 78, 108, color(0.29, 0.17, 0.1))
    ellipse(eyeX + side * 7 - 25, eyeY - 19, 50, 74, color(0.15, 0.19, 0.26))
    circle(eyeX - 13, eyeY - 19, 21, color(1, 1, 1))
    circle(eyeX + 16, eyeY + 31, 9, color(1, 1, 1))
    line([CGPoint(x: eyeX - 54, y: eyeY - 73), CGPoint(x: eyeX - 8, y: eyeY - 83)], color(0.53, 0.25, 0.13), 16)
}

ellipse(cx - 134, cy + 66, 268, 232, color(0.58, 0.21, 0.16))
ellipse(cx - 92, cy + 137, 184, 130, color(0.41, 0.14, 0.17))
ellipse(cx - 62, cy + 208, 124, 56, color(0.96, 0.36, 0.44))
polygon(
    [
        CGPoint(x: cx - 65, y: cy + 163), CGPoint(x: cx - 43, y: cy + 133),
        CGPoint(x: cx + 45, y: cy + 133), CGPoint(x: cx + 67, y: cy + 163)
    ],
    color(1, 1, 0.94)
)
ellipse(cx - 49, cy + 88, 98, 68, color(0.4, 0.22, 0.15))
ellipse(cx - 25, cy + 101, 24, 14, color(1, 1, 1, 0.72))
line([CGPoint(x: cx - 7, y: cy + 145), CGPoint(x: cx - 7, y: cy + 167)], color(0.47, 0.24, 0.17), 7)
line([CGPoint(x: cx - 7, y: cy + 167), CGPoint(x: cx - 43, y: cy + 174)], color(0.47, 0.24, 0.17), 7)
line([CGPoint(x: cx - 7, y: cy + 167), CGPoint(x: cx + 31, y: cy + 173)], color(0.47, 0.24, 0.17), 7)

line(
    [CGPoint(x: 667, y: 581), CGPoint(x: 704, y: 624), CGPoint(x: 764, y: 630), CGPoint(x: 803, y: 616), CGPoint(x: 827, y: 578)],
    color(0.72, 0.41, 0.03),
    63
)
line(
    [CGPoint(x: 682, y: 570), CGPoint(x: 722, y: 612), CGPoint(x: 764, y: 630), CGPoint(x: 803, y: 616), CGPoint(x: 827, y: 578)],
    color(1, 0.82, 0.12),
    40
)
line([CGPoint(x: 689, y: 570), CGPoint(x: 722, y: 605)], color(1, 0.96, 0.55), 10)
circle(670, 581, 13, color(0.47, 0.3, 0.13))
circle(831, 574, 12, color(0.48, 0.28, 0.12))

ellipse(736, 654, 158, 166, color(0.59, 0.09, 0.14))
ellipse(746, 654, 138, 150, color(0.94, 0.18, 0.21))
ellipse(762, 670, 44, 60, color(1, 0.61, 0.52, 0.82))
line([CGPoint(x: 816, y: 661), CGPoint(x: 822, y: 636)], color(0.36, 0.23, 0.12), 13)
ellipse(814, 631, 62, 28, color(0.19, 0.6, 0.31))
line([CGPoint(x: 817, y: 661), CGPoint(x: 845, y: 644)], color(0.13, 0.44, 0.22), 6)

for (x, y, radius): (CGFloat, CGFloat, CGFloat) in [
    (182, 427, 26), (846, 397, 20), (253, 742, 18), (675, 281, 17), (909, 806, 17)
] {
    star(x, y, radius, color(1, 0.96, 0.57))
    circle(x - radius * 0.2, y - radius * 0.25, radius * 0.18, color(1, 1, 1))
}

let output = CommandLine.arguments.dropFirst().first ?? "Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
let image = context.makeImage()!
let bitmap = NSBitmapImageRep(cgImage: image)
let png = bitmap.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: output), options: .atomic)
