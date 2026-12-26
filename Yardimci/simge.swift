import AppKit
// Kıyı logosu: kuşbakışı kıyı (kum, köpük, deniz) ve kıyıya dokunan parmak izi noktası.
let cikti = CommandLine.arguments[1]
func renk(_ h: Int) -> NSColor { NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1) }
func ciz(_ n: Int) -> Data {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r)
    let c = NSGraphicsContext.current!.cgContext; c.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let kutu = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    kutu.addClip()
    NSGradient(starting: renk(0x0B4F8A), ending: renk(0x0E8FB3))!.draw(in: NSRect(x: 100, y: 100, width: 824, height: 824), angle: 20)
    // Sağdaki kıyı; x kaydırınca bantlar oluşur.
    func kiyi(_ x: CGFloat, _ k: NSColor) {
        let p = NSBezierPath(); p.move(to: NSPoint(x: 470 + x, y: 60))
        p.curve(to: NSPoint(x: 640 + x, y: 530), controlPoint1: NSPoint(x: 700 + x, y: 180), controlPoint2: NSPoint(x: 700 + x, y: 380))
        p.curve(to: NSPoint(x: 780 + x, y: 980), controlPoint1: NSPoint(x: 580 + x, y: 680), controlPoint2: NSPoint(x: 600 + x, y: 880))
        p.line(to: NSPoint(x: 1300, y: 980)); p.line(to: NSPoint(x: 1300, y: 60)); p.close(); k.setFill(); p.fill()
    }
    kiyi(-120, renk(0x2FB7C4)); kiyi(-40, renk(0xFFFFFF)); kiyi(12, renk(0xFFC857))
    // Parmak: kıyı çizgisinin üstünde
    renk(0xF2545B).setFill(); NSBezierPath(ovalIn: NSRect(x: 520, y: 424, width: 200, height: 200)).fill()
    NSColor.white.setStroke(); let h = NSBezierPath(ovalIn: NSRect(x: 520, y: 424, width: 200, height: 200)); h.lineWidth = 34; h.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return r.representation(using: .png, properties: [:])!
}
for b in [16, 32, 128, 256, 512] { for k in [1, 2] {
    try! ciz(b * k).write(to: URL(fileURLWithPath: "\(cikti)/icon_\(b)x\(b)\(k == 2 ? "@2x" : "").png"))
} }
