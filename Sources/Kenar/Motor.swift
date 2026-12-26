import AppKit
import CKenar
import KenarCore
import IOKit
import Combine

private typealias Aygit = UnsafeMutableRawPointer
private typealias Geri = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
private enum MT {
    static let k = "MultitouchSupport"
    static let liste = ozel(k, "MTDeviceCreateList", (@convention(c) () -> Unmanaged<CFArray>?).self)
    static let kaydet = ozel(k, "MTRegisterContactFrameCallback", (@convention(c) (Aygit, Geri) -> Void).self)
    static let birak = ozel(k, "MTUnregisterContactFrameCallback", (@convention(c) (Aygit, Geri) -> Void).self)
    static let basla = ozel(k, "MTDeviceStart", (@convention(c) (Aygit, Int32) -> Int32).self)
    static let dur = ozel(k, "MTDeviceStop", (@convention(c) (Aygit) -> Int32).self)
    static let calisiyor = ozel(k, "MTDeviceIsRunning", (@convention(c) (Aygit) -> Bool).self)
    static let olcu = ozel(k, "MTDeviceGetSensorSurfaceDimensions", (@convention(c) (Aygit, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32).self)
    static let kimlik = ozel(k, "MTDeviceGetDeviceID", (@convention(c) (Aygit, UnsafeMutablePointer<UInt64>) -> Int32).self)
    static let titYap = ozel(k, "MTActuatorCreateFromDeviceID", (@convention(c) (UInt64) -> Aygit?).self)
    static let titAc = ozel(k, "MTActuatorOpen", (@convention(c) (Aygit) -> Int32).self)
    static let titVur = ozel(k, "MTActuatorActuate", (@convention(c) (Aygit, Int32, UInt32, Float, Float) -> Int32).self)
}

private let kareGeldi: Geri = { d, t, n, zaman, _ in
    if let d { Motor.shared.kare(d, t?.assumingMemoryBound(to: KTouch.self), Int(n), zaman) }
    return 0
}

/// Touchpad'in atanabilir bir parçası.
enum Bolge: Hashable { case kenar(Yan), dugme(Yan, Int) }

/// Parmak noktaları ayrı durur: her karede yalnız noktalar çizilsin, bütün pencere değil.
final class Parmaklar: ObservableObject {
    static let shared = Parmaklar()
    @Published var l: [CGPoint] = []   // 0...1, sol üst başlangıç
}

final class Motor: ObservableObject {
    static let shared = Motor()
    private final class Pad {
        let ref: AnyObject, id: UInt64, w: Double, h: Double
        var alg = Algilayici(), tit: Aygit?, bos = true
        init(_ r: AnyObject, _ i: UInt64, _ w: Double, _ h: Double) { ref = r; id = i; self.w = w; self.h = h }
    }
    private let kilit = NSLock()
    private var padler: [Aygit: Pad] = [:]
    private var sonPad: Pad?
    private var tus = Tus.yok
    private var izle = false                 // ayar ekranı açıkken parmakları yayınla

    var yalnizDeneme = false                 // uçtan uca denemede gerçek parmaklar karışmasın
    let nabiz = PassthroughSubject<Void, Never>()   // yalnız pencere görünürken atar
    private var nabizSaati: Timer?, sonYayin = 0.0, port: IONotificationPortRef?
    @Published var etkin: Yan?
    @Published var on: String?               // öndeki uygulama
    @Published var onAd = ""
    @Published var vurulan: Bolge?           // az önce tetiklenen düğme

    // Yalnız ana iş parçacığında:
    private var imlec: CGPoint?, donuk = false
    private var deger = 0.0, kademe = 0, atladi = false, yol = 0.0
    private var uyglar: [Uyg] = [], secili = 0
    private var calan: Calan?, sarHedef: Double?, sarOturum = 0

    // MARK: Aygıtlar

    func kur() {
        ayarla(); yenile()
        let ws = NSWorkspace.shared.notificationCenter
        for ad in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            ws.addObserver(forName: ad, object: nil, queue: .main) { _ in
                // Uykudan sonra aygıt sessizce ölebiliyor: kökten yeniden bağlan.
                for s in [0.5, 3.0] { DispatchQueue.main.asyncAfter(deadline: .now() + s) { self.yenile(zorla: true) } }
            }
        }
        ws.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { n in
            let u = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard let b = u?.bundleIdentifier, b != Bundle.main.bundleIdentifier else { return }
            self.on = b; self.onAd = u?.localizedName ?? b; self.ayarla()
        }
        if let u = NSWorkspace.shared.frontmostApplication, u.bundleIdentifier != Bundle.main.bundleIdentifier { on = u.bundleIdentifier; onAd = u.localizedName ?? ""; ayarla() }
        aygitlariDinle()
    }

    func yenile(zorla: Bool = false) {
        let l = (MT.liste?()?.takeRetainedValue() as [AnyObject]?) ?? []
        var yeni: [(AnyObject, UInt64, Double, Double)] = []
        for d in l {
            let p = Unmanaged.passUnretained(d).toOpaque()
            var w = Int32(0), h = Int32(0), id = UInt64(0)
            _ = MT.olcu?(p, &w, &h); _ = MT.kimlik?(p, &id)
            if w >= 8000, h >= 5000 { yeni.append((d, id, Double(w) / 100, Double(h) / 100)) } // Magic Mouse ve Touch Bar değil
        }
        kilit.lock(); let eski = padler; kilit.unlock()
        let saglam = eski.keys.allSatisfy { MT.calisiyor?($0) ?? true }
        if !zorla, saglam, Set(eski.values.map(\.id)) == Set(yeni.map(\.1)) { return }

        birak()
        kilit.lock(); padler = [:]; sonPad = nil; kilit.unlock()
        for (p, _) in eski { MT.birak?(p, kareGeldi); _ = MT.dur?(p) }
        for (d, id, w, h) in yeni {
            let p = Unmanaged.passUnretained(d).toOpaque(), pad = Pad(d, id, w, h)
            if let t = MT.titYap?(id), MT.titAc?(t) == 0 { pad.tit = t }
            kilit.lock(); padler[p] = pad; kilit.unlock()
            MT.kaydet?(p, kareGeldi); _ = MT.basla?(p, 0)
        }
        ayarla()
    }

    func ayarla() {
        var a = Depo.shared.a
        if let on, a.durdur.contains(on) { a.acik = false }
        kilit.lock(); defer { kilit.unlock() }
        tus = a.tus
        for p in padler.values {
            var c = AlgilayiciAyar()
            c.width = p.w; c.height = p.h; c.strip = a.serit; c.activeArea = a.bolum
            c.edges = a.acik ? Set(Yan.allCases.filter { a.isi($0) != .kapali && !a.dugmeMi($0) }) : []
            c.singleTap = a.tekDokunus; c.twoFinger = false
            c.buttons = a.acik ? a.dugmeler.reduce(into: [:]) { if let y = Yan(rawValue: $1.key), a.dugmeMi(y), $1.value.contains(where: { $0 != "kapali" }) { $0[y] = $1.value.count } } : [:]
            p.alg.ayar = c
        }
    }
    /// Touchpad takılıp çıkınca sistem haber verir; düzenli yoklama yapılmaz.
    private func aygitlariDinle() {
        guard let p = IONotificationPortCreate(kIOMainPortDefault) else { return }
        port = p; IONotificationPortSetDispatchQueue(p, .main)
        for tur in [kIOFirstMatchNotification, kIOTerminatedNotification] {
            var it: io_iterator_t = 0
            let geri: IOServiceMatchingCallback = { _, it in
                while case let s = IOIteratorNext(it), s != 0 { IOObjectRelease(s) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Motor.shared.yenile() }
            }
            if IOServiceAddMatchingNotification(p, tur, IOServiceMatching("AppleMultitouchDevice"), geri, nil, &it) == KERN_SUCCESS {
                while case let s = IOIteratorNext(it), s != 0 { IOObjectRelease(s) }
            }
        }
    }

    /// Penceremiz ya da menümüz gerçekten görünüyor mu? Görünmüyorsa çizim için hiçbir şey yapılmaz.
    func gorunurlukDegisti() {
        let ac = NSApp.windows.contains { $0.isVisible && $0.occlusionState.contains(.visible) && !$0.ignoresMouseEvents && !$0.className.contains("StatusBar") }
        guard ac != (nabizSaati != nil) else { return }
        kilit.lock(); izle = ac; kilit.unlock()
        nabizSaati?.invalidate(); nabizSaati = nil
        if ac {
            nabiz.send()
            let t = Timer(timeInterval: 0.5, repeats: true) { _ in self.nabiz.send() }
            t.tolerance = 0.2; RunLoop.main.add(t, forMode: .common); nabizSaati = t
        } else { Parmaklar.shared.l = [] }
    }

    fileprivate func kare(_ d: Aygit, _ t: UnsafePointer<KTouch>?, _ n: Int, _ zaman: Double) {
        kilit.lock()
        guard !yalnizDeneme, let p = padler[d] else { kilit.unlock(); return }
        // Pil: imleç gezdirirken karelerin neredeyse hepsi burada biter.
        if !izle, p.alg.bosta || p.alg.ilgisiz, let t, (0..<n).contains(where: { t[$0].state == 3 || t[$0].state == 4 }) { kilit.unlock(); return }
        var l: [Touch] = []
        if let t { for i in 0..<n where t[i].state == 3 || t[i].state == 4 {
            l.append(Touch(id: t[i].identifier, x: Double(t[i].pos.x) * p.w, y: Double(t[i].pos.y) * p.h, major: Double(t[i].majorAxis)))
        } }
        if l.isEmpty && p.bos { kilit.unlock(); return }
        p.bos = l.isEmpty
        isleKilitli(p, l, zaman)
    }

    func yukDenemesi() {
        Thread.detachNewThread {
            guard let d = self.padler.keys.first else { return }
            var k = 0.0
            while true {
                var t = KTouch(); t.identifier = 1; t.state = 4; t.majorAxis = 8
                t.pos.x = Float(0.5 + 0.2 * sin(k / 40)); t.pos.y = Float(0.5 + 0.2 * cos(k / 40))
                _ = self.kare(d, &t, 1, ProcessInfo.processInfo.systemUptime); k += 1
                usleep(8333)
            }
        }
    }

    /// `kilit` alınmış olarak girer, bırakarak çıkar.
    private func isleKilitli(_ p: Pad, _ l: [Touch], _ zaman: Double, deneme: Bool = false) {
        let f = CGEventSource.flagsState(.combinedSessionState)
        let o = Ortam(time: zaman, buttonDown: !deneme && CGEventSource.buttonState(.combinedSessionState, button: .left),
                      keyIdle: deneme ? 100 : CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown),
                      modifierOK: tus.uygun(f))
        let olaylar = p.alg.isle(l, o)
        sonPad = p
        let w = p.w, h = p.h, yayin = izle && (l.isEmpty || zaman - sonYayin > 0.03 || zaman < sonYayin)
        if yayin { sonYayin = zaman }
        kilit.unlock()
        if yayin { DispatchQueue.main.async { Parmaklar.shared.l = l.map { CGPoint(x: $0.x / w, y: 1 - $0.y / h) } } }
        if !olaylar.isEmpty { DispatchQueue.main.async { olaylar.forEach { self.uygula($0, w) } } }
    }

    // MARK: Uygulama

    private func uygula(_ o: Olay, _ en: Double) {
        if Depo.gecici, !yalnizDeneme { return }   // deneme kopyası ses ya da parlaklığa dokunmasın
        switch o {
        case .armed: imlec = CGEvent(source: nil)?.location
        case .slideBegan(let e): basla(e)
        case .slideMoved(let e, let mm): kaydir(e, mm, en)
        case .slideEnded(let e): bitir(e)
        case .button(let e, let i): tetikle(.dugme(e, i), Depo.shared.a.dugme(e, i))
        case .threeTap, .swipeBegan, .swipeMoved, .swipeEnded, .swipeCancelled: break
        }
    }

    private func tetikle(_ b: Bolge, _ i: String) {
        guard i != "kapali" else { return }
        titre(guc: 1); vurulan = b; Eylem.yap(i)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { if self.vurulan == b { self.vurulan = nil } }
    }

    private func seviye(_ i: KenarIsi) -> Double? {
        switch i { case .ses: Ses.seviye; case .parlaklik: Parlaklik.seviye; case .klavye: KlavyeIsigi.seviye; case .mikrofon: Ses.mikrofon; default: nil }
    }

    private func basla(_ e: Yan) {
        let i = Depo.shared.a.isi(e)
        etkin = e; yol = 0; deger = 0; kademe = 0; atladi = false; calan = nil; sarHedef = nil; sarOturum += 1
        dondur()
        if i.seviyeli {
            guard let v = seviye(i) else {
                Gosterge.shared.bildir(i.simge, i == .ses ? String(format: cev("%@: ses buradan ayarlanamıyor"), "\(Ses.cikisAdi)") : String(format: cev("%@ bu aygıtta ayarlanamıyor"), i.ad))
                deger = .nan; return
            }
            deger = i == .ses && Ses.sessiz() == true ? 0 : v
            kademe = Int((deger * 16).rounded())
            Gosterge.shared.seviye(i, deger, e)
        } else if i == .uygulama {
            uyglar = Uyg.liste(); secili = 0
            if uyglar.count > 1 { Gosterge.shared.uygulamalar(uyglar, 0, e) }
        } else if i == .sar {
            let s = sarOturum
            Medya.shared.bilgi { c in
                guard s == self.sarOturum else { return }
                guard let c, let d = c.duration, d > 1, c.elapsed != nil else {
                    Gosterge.shared.bildir("music.note", c == nil ? cev("Çalan bir şey yok") : cev("Bu yayın sarılamıyor")); return
                }
                self.calan = c
            }
        }
    }

    private func kaydir(_ e: Yan, _ mm: Double, _ en: Double) {
        guard etkin == e else { return }
        let a = Depo.shared.a, i = a.isi(e), f = CGEventSource.flagsState(.combinedSessionState)
        dondur()
        let ince = (f.contains(.maskShift) && f.contains(.maskAlternate)) != a.inceAyar
        let d = mm * a.hassasiyet * (ince ? 0.25 : 1)
        yol += d
        switch i {
        case .ses, .parlaklik, .klavye, .mikrofon:
            guard !deger.isNaN else { return }
            deger = min(1, max(0, deger + d / (e == .left || e == .right ? 55 : 80)))
            switch i {
            case .ses: Ses.seviye = deger; if deger > 0, Ses.sessiz() == true { Ses.sessizYap(false) }
            case .parlaklik: Parlaklik.seviye = deger
            case .mikrofon: Ses.mikrofon = deger
            default: KlavyeIsigi.seviye = deger
            }
            // Titreşim her 1/16'da bir; uçlarda biraz daha güçlü.
            let k = Int((deger * 16).rounded())
            if k != kademe { kademe = k; titre(guc: k == 0 || k == 16 ? 1 : 0) }
            Gosterge.shared.seviye(i, deger, e)
        case .parca:
            guard !atladi, abs(yol) > 14 else { return }
            atladi = true; titre(guc: 1)
            Eylem.yap((yol > 0) != a.tersKaydir ? "sonraki" : "onceki")
        case .sar:
            guard let c = calan, let s = c.duration, let g = c.elapsed else { return }
            // Bir boydan boya kaydırma en çok 10 dakika sarar; uzun videoda da isabet kaybolmaz.
            let h = min(s, max(0, g + (a.tersKaydir ? -yol : yol) / en * min(s, 600)))
            let k = Int(h / max(1, min(s, 600) / 24))
            if sarHedef != nil, k != kademe { titre(guc: 0) }
            kademe = k; sarHedef = h
            Gosterge.shared.sarma(h, s, h - g, e)
        case .uygulama:
            guard uyglar.count > 1 else { return }
            let k = min(uyglar.count - 1, max(0, Int((abs(yol) / 8).rounded(.down))))
            if k != secili { secili = k; titre(guc: 0); Gosterge.shared.uygulamalar(uyglar, k, e) }
        case .kapali: break
        }
    }

    private func bitir(_ e: Yan) {
        sarOturum += 1
        if let h = sarHedef { Medya.shared.komut("seek \(h)"); sarHedef = nil }
        if !uyglar.isEmpty {
            Gosterge.shared.kapatHemen()
            if secili > 0 { NSWorkspace.shared.openApplication(at: uyglar[secili].url, configuration: .init()) }
            uyglar = []
        }
        etkin = nil
        birak()
    }

    /// İmleci tutar. Olay akışına girmediği için uygulama takılsa bile fare ve klavye kilitlenmez.
    private func dondur() {
        guard let i = imlec else { return }
        if !donuk { CGAssociateMouseAndMouseCursorPosition(0); donuk = true }
        if let p = CGEvent(source: nil)?.location, hypot(p.x - i.x, p.y - i.y) > 0.5 { CGWarpMouseCursorPosition(i) }
    }
    func birak() {
        if donuk { CGAssociateMouseAndMouseCursorPosition(1); donuk = false }
    }

    func titre(guc: Int) {
        let t = Depo.shared.a.titresim
        guard t != .yok else { return }
        kilit.lock(); let a = sonPad?.tit; kilit.unlock()
        let k: Int32 = guc == 0 ? Int32(t.rawValue) : [3: 4, 4: 6, 6: 6][t.rawValue]!
        if let a { _ = MT.titVur?(a, k, 0, 0, 0) }
    }

    /// Uçtan uca deneme: sahte parmak kareleri gerçek zincirden geçer.
    func dene(_ parmak: [[Touch]], _ bitti: @escaping () -> Void) {
        DispatchQueue.global().async {
            for (i, l) in (parmak + [[]]).enumerated() {
                self.kilit.lock()
                guard let p = self.padler.values.first else { self.kilit.unlock(); print("touchpad yok"); break }
                self.isleKilitli(p, l, Double(i) * 0.012, deneme: true)
                usleep(12000)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: bitti)
        }
    }
}
