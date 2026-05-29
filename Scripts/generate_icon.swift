import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    fputs("usage: generate_icon.swift <iconset-dir>\n", stderr)
    exit(64)
}

let outputDirectory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let fileManager = FileManager.default
try fileManager.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

struct IconOutput {
    let fileName: String
    let points: CGFloat
    let scale: CGFloat

    var pixels: CGFloat { points * scale }
}

let outputs = [
    IconOutput(fileName: "icon_16x16.png", points: 16, scale: 1),
    IconOutput(fileName: "icon_16x16@2x.png", points: 16, scale: 2),
    IconOutput(fileName: "icon_32x32.png", points: 32, scale: 1),
    IconOutput(fileName: "icon_32x32@2x.png", points: 32, scale: 2),
    IconOutput(fileName: "icon_128x128.png", points: 128, scale: 1),
    IconOutput(fileName: "icon_128x128@2x.png", points: 128, scale: 2),
    IconOutput(fileName: "icon_256x256.png", points: 256, scale: 1),
    IconOutput(fileName: "icon_256x256@2x.png", points: 256, scale: 2),
    IconOutput(fileName: "icon_512x512.png", points: 512, scale: 1),
    IconOutput(fileName: "icon_512x512@2x.png", points: 512, scale: 2)
]

func drawIcon(pixelSize: CGFloat) -> NSImage {
    let size = NSSize(width: pixelSize, height: pixelSize)
    let image = NSImage(size: size)
    image.lockFocus()

    let bounds = NSRect(origin: .zero, size: size)
    let radius = pixelSize * 0.215
    NSColor(red: 0.12, green: 0.44, blue: 0.92, alpha: 1).setFill()
    NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius).fill()

    let calendarRect = NSRect(
        x: pixelSize * 0.205,
        y: pixelSize * 0.235,
        width: pixelSize * 0.59,
        height: pixelSize * 0.525
    )
    NSColor.white.setFill()
    NSBezierPath(roundedRect: calendarRect, xRadius: pixelSize * 0.07, yRadius: pixelSize * 0.07).fill()

    let headerRect = NSRect(
        x: calendarRect.minX,
        y: calendarRect.maxY - pixelSize * 0.135,
        width: calendarRect.width,
        height: pixelSize * 0.135
    )
    NSColor(red: 0.06, green: 0.16, blue: 0.27, alpha: 1).setFill()
    NSBezierPath(roundedRect: headerRect, xRadius: pixelSize * 0.07, yRadius: pixelSize * 0.07).fill()

    let cellSize = pixelSize * 0.094
    let cellRadius = pixelSize * 0.02
    let colors = [
        NSColor(red: 0.12, green: 0.44, blue: 0.92, alpha: 1),
        NSColor(red: 0.18, green: 0.64, blue: 0.31, alpha: 1),
        NSColor(red: 0.82, green: 0.56, blue: 0.13, alpha: 1),
        NSColor(red: 0.55, green: 0.58, blue: 0.62, alpha: 1),
        NSColor(red: 0.55, green: 0.58, blue: 0.62, alpha: 1)
    ]
    let origins = [
        NSPoint(x: pixelSize * 0.3, y: pixelSize * 0.46),
        NSPoint(x: pixelSize * 0.455, y: pixelSize * 0.46),
        NSPoint(x: pixelSize * 0.61, y: pixelSize * 0.46),
        NSPoint(x: pixelSize * 0.3, y: pixelSize * 0.615),
        NSPoint(x: pixelSize * 0.455, y: pixelSize * 0.615)
    ]

    for (index, origin) in origins.enumerated() {
        colors[index].setFill()
        NSBezierPath(
            roundedRect: NSRect(origin: origin, size: NSSize(width: cellSize, height: cellSize)),
            xRadius: cellRadius,
            yRadius: cellRadius
        ).fill()
    }

    let clockCenter = NSPoint(x: pixelSize * 0.74, y: pixelSize * 0.665)
    let clockRadius = pixelSize * 0.127
    NSColor(red: 0.06, green: 0.16, blue: 0.27, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(
        x: clockCenter.x - clockRadius,
        y: clockCenter.y - clockRadius,
        width: clockRadius * 2,
        height: clockRadius * 2
    )).fill()

    NSColor.white.setStroke()
    let handPath = NSBezierPath()
    handPath.lineWidth = max(2, pixelSize * 0.032)
    handPath.lineCapStyle = .round
    handPath.lineJoinStyle = .round
    handPath.move(to: clockCenter)
    handPath.line(to: NSPoint(x: clockCenter.x, y: clockCenter.y + pixelSize * 0.071))
    handPath.move(to: clockCenter)
    handPath.line(to: NSPoint(x: clockCenter.x + pixelSize * 0.057, y: clockCenter.y - pixelSize * 0.033))
    handPath.stroke()

    image.unlockFocus()
    return image
}

for output in outputs {
    let image = drawIcon(pixelSize: output.pixels)
    guard
        let tiffData = image.tiffRepresentation,
        let bitmap = NSBitmapImageRep(data: tiffData),
        let pngData = bitmap.representation(using: .png, properties: [:])
    else {
        fputs("failed to render \(output.fileName)\n", stderr)
        exit(1)
    }

    let url = outputDirectory.appendingPathComponent(output.fileName)
    try pngData.write(to: url)
}
