import SwiftUI
import KenarCore

@main struct KiyiUygulamasi: App {
    @NSApplicationDelegateAdaptor(Temsilci.self) var temsilci
    @ObservedObject var depo = Depo.shared
    var body: some Scene {
        MenuBarExtra { MenuPaneli() } label: { Image(nsImage: menuSimgesi).opacity(depo.a.acik ? 1 : 0.4).accessibilityLabel("Kıyı") }
            .menuBarExtraStyle(.window)
    }
}

/// Logonun tek renkli hâli: touchpad, kıyı çizgisi ve parmak.
let menuSimgesi: NSImage = {
    let i = NSImage(size: NSSize(width: 20, height: 16), flipped: false) { _ in
        NSColor.black.set()
        let p = NSBezierPath(roundedRect: NSRect(x: 1.5, y: 1.5, width: 17, height: 13), xRadius: 3.5, yRadius: 3.5)
        p.lineWidth = 1.5; p.stroke()
        p.addClip()
        let d = NSBezierPath(); d.move(to: NSPoint(x: 11, y: 0))
        d.curve(to: NSPoint(x: 15, y: 16), controlPoint1: NSPoint(x: 15.5, y: 4), controlPoint2: NSPoint(x: 10.5, y: 10))
        d.line(to: NSPoint(x: 20, y: 16)); d.line(to: NSPoint(x: 20, y: 0)); d.close(); d.fill()
        NSBezierPath(ovalIn: NSRect(x: 5, y: 6, width: 4, height: 4)).fill()
        return true
    }
    i.isTemplate = true; return i
}()

final class Temsilci: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        let arg = CommandLine.arguments
        if let i = arg.firstIndex(of: "--resim"), i + 1 < arg.count { Deneme.resim(arg[i + 1]); return }
        if arg.contains("--dene") { Motor.shared.yalnizDeneme = true; Motor.shared.kur(); Deneme.calistir(); return }
        let ben = Bundle.main.bundleIdentifier ?? ""
        if !Depo.gecici, NSRunningApplication.runningApplications(withBundleIdentifier: ben).count > 1 { NSApp.terminate(nil); return }
        Depo.shared.degisti = { Motor.shared.ayarla() }
        for ad in [NSWindow.didChangeOcclusionStateNotification, NSWindow.didBecomeKeyNotification] {
            NotificationCenter.default.addObserver(forName: ad, object: nil, queue: .main) { _ in Motor.shared.gorunurlukDegisti() }
        }
        if !Depo.gecici || arg.contains("--olc") { Motor.shared.kur() }
        if arg.contains("--kapat") { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { NSApp.windows.first { $0.title == "Kıyı" }?.close() } }
        if arg.contains("--yuk") { Motor.shared.yukDenemesi() }   // pil ölçümü: imleç gezdirir gibi 120 kare/sn
        if let i = arg.firstIndex(of: "--tikla"), i + 2 < arg.count, let x = Double(arg[i + 1]), let y = Double(arg[i + 2]) { Self.tikla(x, y) }
        // --surukle x1 y1 x2 y2 [bekleme]: aynı pencere içinde gerçek sürükleme olayları.
        if let i = arg.firstIndex(of: "--surukle") {
            let n = arg.dropFirst(i + 1).prefix { Double($0) != nil }.compactMap { Double($0) }
            if n.count >= 4 { Self.surukle(NSPoint(x: n[0], y: n[1]), NSPoint(x: n[2], y: n[3]), n.count > 4 ? n[4] : 0.2) }
        }
        if arg.contains("--sec") { Pencere_.shared.ac(.dugme(.top, 1)) } else if !UserDefaults.standard.bool(forKey: "tanitildi") || arg.contains("--ac") { UserDefaults.standard.set(true, forKey: "tanitildi"); Pencere_.shared.ac(nil) }
    }
    /// Deneme: pencerenin içine gerçek tık olayı gönderir (x y, sol alttan).
    static func tikla(_ x: Double, _ y: Double) {
        Pencere_.shared.ac(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            guard let w = NSApp.windows.first(where: { $0.title == "Kıyı" }) else { return }
            for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                if let e = NSEvent.mouseEvent(with: t, location: NSPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { NSApp.postEvent(e, atStart: false) }
            }
        }
    }
    static func surukle(_ a: NSPoint, _ b: NSPoint, _ bekle: Double) {
        Pencere_.shared.ac(nil)
        func olay(_ t: NSEvent.EventType, _ p: NSPoint, _ an: Double) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1 + an) {
                guard let w = NSApp.windows.first(where: { $0.title == "Kıyı" }) else { return }
                if let e = NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) { NSApp.postEvent(e, atStart: false) }
            }
        }
        olay(.leftMouseDown, a, 0)
        for k in 1...10 { let o = Double(k) / 10; olay(.leftMouseDragged, NSPoint(x: a.x + (b.x - a.x) * o, y: a.y + (b.y - a.y) * o), o * 0.4) }
        olay(.leftMouseUp, b, 0.4 + bekle)
    }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows v: Bool) -> Bool { Pencere_.shared.ac(nil); return false }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ n: Notification) { Motor.shared.birak() }
}

/// Geliştirme için: sahte parmakla uçtan uca deneme ve ekran resimleri.
enum Deneme {
    static func yol(_ a: (Double, Double), _ b: (Double, Double)) -> [[Touch]] {
        (0...30).map { let k = Double($0) / 30; return [Touch(id: 1, x: a.0 + (b.0 - a.0) * k, y: a.1 + (b.1 - a.1) * k)] }
    }
    static func calistir() {
        let m = Motor.shared, s0 = Ses.seviye, sz = Ses.sessiz(), p0 = Parlaklik.seviye, k0 = KlavyeIsigi.seviye
        let konum = { CGEvent(source: nil)!.location }
        print("önce  ses \(s0 ?? -1) sessiz \(sz as Any) parlaklık \(p0 ?? -1) klavye \(k0 ?? -1)")
        let c0 = konum()
        m.dene(yol((119, 40), (119, 22))) {
            print("ses ↓      ", Ses.seviye ?? -1, "imleç oynadı mı:", konum() != c0)
            m.dene(yol((3, 40), (3, 25))) {
                print("parlaklık ↓", Parlaklik.seviye ?? -1)
                m.dene(yol((40, 3), (70, 3))) {
                    print("alt kenar (sarma) tamam")
                    let d = [Touch(id: 1, x: 117, y: 70)]
                    m.dene([d, d, d, [], [], [], d, d, d]) {
                        print("son düğme sessiz", Ses.sessiz() as Any)
                        Ses.seviye = s0; if let sz { Ses.sessizYap(sz) }; Parlaklik.seviye = p0; KlavyeIsigi.seviye = k0
                        m.dene(yol((60, 40), (119, 60))) {
                            print("orta→kenar: ses değişti mi:", abs((Ses.seviye ?? 0) - (s0 ?? 0)) > 0.01)
                            Medya.shared.bilgi { c in
                                print("medya:", c.map { "\($0)" } ?? "çalan yok")
                                print("geri yüklendi  ses \(Ses.seviye ?? -1) sessiz \(Ses.sessiz() as Any) parlaklık \(Parlaklik.seviye ?? -1) klavye \(KlavyeIsigi.seviye ?? -1)")
                                exit(0)
                            }
                        }
                    }
                }
            }
        }
    }
    static func resim(_ klasor: String) {
        let l: [(String, NSView, CGSize)] = [
            ("menu", NSHostingView(rootView: MenuPaneli()), CGSize(width: 320, height: 400)),
            ("ana1", NSHostingView(rootView: AnaPencere(sayfa: 0, secili: nil)), CGSize(width: 780, height: 640)),
            ("secim", NSHostingView(rootView: SecimPaneli(bolge: .dugme(.top, 1), sec: { _ in }).background(Color(nsColor: .windowBackgroundColor))), CGSize(width: 290, height: 430)),
            ("ana3", NSHostingView(rootView: AnaPencere(sayfa: 1)), CGSize(width: 780, height: 640)),
        ]
        let koyu = CommandLine.arguments.contains("--koyu")
        var ws: [NSWindow] = []
        for (_, v, b) in l {
            let w = NSWindow(contentRect: CGRect(origin: CGPoint(x: -5000, y: 0), size: b), styleMask: [.titled], backing: .buffered, defer: false)
            w.appearance = NSAppearance(named: koyu ? .darkAqua : .aqua); w.contentView = v; w.orderBack(nil); ws.append(w)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            for (ad, v, _) in l {
                guard let r = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { continue }
                v.cacheDisplay(in: v.bounds, to: r)
                try? r.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(klasor)/\(ad).png"))
            }
            exit(0)
        }
    }
}
