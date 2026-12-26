import AppKit

let size = NSSize(width: 1024, height: 1024)
let image = NSImage(size: size)
image.lockFocus()
let bounds = NSRect(origin: .zero, size: size)
NSColor.clear.setFill()
bounds.fill()

let inset: CGFloat = 42
let tile = bounds.insetBy(dx: inset, dy: inset)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 220, yRadius: 220)
let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.25, green: 0.78, blue: 1.0, alpha: 1),
    NSColor(calibratedRed: 0.02, green: 0.27, blue: 0.92, alpha: 1)
])!
gradient.draw(in: tilePath, angle: -90)

let gap: CGFloat = 42
let cellW: CGFloat = 365
let cellH: CGFloat = 365
let startX = (size.width - (cellW * 2 + gap)) / 2
let startY = (size.height - (cellH * 2 + gap)) / 2
for row in 0..<2 {
    for col in 0..<2 {
        let rect = NSRect(x: startX + CGFloat(col) * (cellW + gap),
                          y: startY + CGFloat(1 - row) * (cellH + gap),
                          width: cellW, height: cellH)
        let path = NSBezierPath(roundedRect: rect, xRadius: 78, yRadius: 78)
        NSColor(white: 1.0, alpha: 0.97).setFill()
        path.fill()
    }
}
image.unlockFocus()

let tiff = image.tiffRepresentation!
let bitmap = NSBitmapImageRep(data: tiff)!
let png = bitmap.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
