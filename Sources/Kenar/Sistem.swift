import AppKit
import CoreAudio
import AudioToolbox

func ozel<T>(_ lib: String, _ ad: String, _ t: T.Type) -> T? {
    guard let h = dlopen("/System/Library/PrivateFrameworks/\(lib).framework/\(lib)", RTLD_NOW), let s = dlsym(h, ad) else { return nil }
    return unsafeBitCast(s, to: t)
}

/// Ses: tuş taklidi yok, CoreAudio'ya doğrudan yazılır.
enum Ses {
    private static func adres(_ s: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope) -> AudioObjectPropertyAddress {
        .init(mSelector: s, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
    private static func aygit(_ giris: Bool) -> AudioObjectID {
        var id = AudioObjectID(0), n = UInt32(MemoryLayout<AudioObjectID>.size)
        var a = adres(giris ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice, kAudioObjectPropertyScopeGlobal)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &n, &id)
        return id
    }
    static var seviye: Double? { get { oku(false) } set { yaz(newValue, false) } }
    static var mikrofon: Double? { get { oku(true) } set { yaz(newValue, true) } }
    private static func oku(_ giris: Bool) -> Double? {
        var v = Float32(0), n = UInt32(4)
        var a = adres(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, giris ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput)
        return AudioObjectGetPropertyData(aygit(giris), &a, 0, nil, &n, &v) == noErr ? Double(v) : nil
    }
    private static func yaz(_ y: Double?, _ giris: Bool) {
        guard let y else { return }
        var v = Float32(min(1, max(0, y)))
        var a = adres(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, giris ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput)
        AudioObjectSetPropertyData(aygit(giris), &a, 0, nil, 4, &v)
    }
    static func sessiz(giris: Bool = false) -> Bool? {
        var v = UInt32(0), n = UInt32(4)
        var a = adres(kAudioDevicePropertyMute, giris ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput)
        return AudioObjectGetPropertyData(aygit(giris), &a, 0, nil, &n, &v) == noErr ? v != 0 : nil
    }
    @discardableResult static func sessizYap(_ s: Bool, giris: Bool = false) -> Bool {
        var v = UInt32(s ? 1 : 0)
        var a = adres(kAudioDevicePropertyMute, giris ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput)
        return AudioObjectSetPropertyData(aygit(giris), &a, 0, nil, 4, &v) == noErr
    }
    static var cikisAdi: String {
        var ad: Unmanaged<CFString>?, n = UInt32(MemoryLayout<CFString?>.size)
        var a = adres(kAudioObjectPropertyName, kAudioObjectPropertyScopeGlobal)
        return AudioObjectGetPropertyData(aygit(false), &a, 0, nil, &n, &ad) == noErr ? (ad?.takeRetainedValue() as String? ?? "") : ""
    }
}

enum Parlaklik {
    private static let al = ozel("DisplayServices", "DisplayServicesGetBrightness", (@convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32).self)
    private static let yaz = ozel("DisplayServices", "DisplayServicesSetBrightness", (@convention(c) (UInt32, Float) -> Int32).self)
    /// İmlecin olduğu ekran ayarlanabiliyorsa o, değilse dahili ekran.
    private static func ekran() -> UInt32? {
        var id = CGDirectDisplayID(0), n = UInt32(0), v = Float(0)
        if let p = CGEvent(source: nil)?.location, CGGetDisplaysWithPoint(p, 1, &id, &n) == .success, n > 0, al?(id, &v) == 0 { return id }
        var hepsi = [CGDirectDisplayID](repeating: 0, count: 8)
        CGGetOnlineDisplayList(8, &hepsi, &n)
        return hepsi.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 && al?($0, &v) == 0 }
    }
    static var seviye: Double? {
        get { var v = Float(0); guard let e = ekran(), al?(e, &v) == 0 else { return nil }; return Double(v) }
        set { if let y = newValue, let e = ekran() { _ = yaz?(e, Float(min(1, max(0, y)))) } }
    }
}

enum KlavyeIsigi {
    private static let istemci: NSObject? = {
        dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW)
        return (NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type)?.init()
    }()
    private static let kimlik: UInt64? = {
        let s = NSSelectorFromString("copyKeyboardBacklightIDs")
        guard let k = istemci, k.responds(to: s) else { return nil }
        return (k.perform(s)?.takeRetainedValue() as? [NSNumber])?.first?.uint64Value
    }()
    static var seviye: Double? {
        get {
            let s = NSSelectorFromString("brightnessForKeyboard:")
            guard let k = istemci, let id = kimlik, k.responds(to: s) else { return nil }
            return Double(unsafeBitCast(k.method(for: s), to: (@convention(c) (AnyObject, Selector, UInt64) -> Float).self)(k, s, id))
        }
        set {
            let s = NSSelectorFromString("setBrightness:forKeyboard:")
            guard let y = newValue, let k = istemci, let id = kimlik, k.responds(to: s) else { return }
            _ = unsafeBitCast(k.method(for: s), to: (@convention(c) (AnyObject, Selector, Float, UInt64) -> Bool).self)(k, s, Float(min(1, max(0, y))), id)
        }
    }
}

struct Calan: Decodable { var title: String?, artist: String?, elapsed: Double?, duration: Double?, rate: Double? }

/// Medya komutları Apple imzalı perl içinde çalışan küçük yardımcıya gider; boştayken işlemci harcamaz.
final class Medya {
    static let shared = Medya()
    private var surec: Process?, giris: FileHandle?, kapat: DispatchWorkItem?
    private var tampon = Data(), bekleyen: [(Calan?) -> Void] = []

    private func baslat() {
        if surec?.isRunning == true { return }
        let k = bekleyen; bekleyen = []; k.forEach { $0(nil) }
        guard let lib = Bundle.main.path(forResource: "medya", ofType: "dylib") else { return }
        let p = Process(), i = Pipe(), o = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        p.arguments = ["-e", "use DynaLoader; my $l=DynaLoader::dl_load_file($ARGV[0],0) or die; DynaLoader::dl_install_xsub('main::m',DynaLoader::dl_find_symbol($l,'kenar_medya')); &main::m();", lib]
        p.standardInput = i; p.standardOutput = o; p.standardError = FileHandle.nullDevice
        o.fileHandleForReading.readabilityHandler = { h in
            let d = h.availableData
            if d.isEmpty { h.readabilityHandler = nil; return }
            DispatchQueue.main.async { self.oku(d) }
        }
        do { try p.run() } catch { return }
        _ = fcntl(i.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        tampon = Data(); surec = p; giris = i.fileHandleForWriting
    }
    private func oku(_ d: Data) {
        tampon.append(d)
        while let n = tampon.firstIndex(of: 10) {
            let c = try? JSONDecoder().decode(Calan.self, from: tampon[tampon.startIndex..<n])
            tampon = Data(tampon[(n + 1)...])
            if !bekleyen.isEmpty { bekleyen.removeFirst()(c?.title == nil && c?.duration == nil ? nil : c) }
        }
    }
    /// Yarım dakika kullanılmayan yardımcı kapanır; gerekince yeniden açılır.
    private func kapatmayiErtele() {
        kapat?.cancel()
        let w = DispatchWorkItem { [weak self] in
            guard let self, self.bekleyen.isEmpty else { return }
            try? self.giris?.close(); self.giris = nil; self.surec = nil
        }
        kapat = w; DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: w)
    }
    func komut(_ s: String) { baslat(); kapatmayiErtele(); try? giris?.write(contentsOf: Data((s + "\n").utf8)) }
    func bilgi(_ k: @escaping (Calan?) -> Void) {
        baslat()
        guard giris != nil else { k(nil); return }
        bekleyen.append(k); komut("info")
    }
}

enum Eylem {
    private static let dock = ozel("../Frameworks/ApplicationServices", "CoreDockSendNotification", (@convention(c) (CFString, Int32) -> Void).self)
        ?? dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CoreDockSendNotification").map { unsafeBitCast($0, to: (@convention(c) (CFString, Int32) -> Void).self) }
    private static let kilit = ozel("login", "SACLockScreenImmediate", (@convention(c) () -> Int32).self)

    private static func calistir(_ yol: String, _ arg: [String]) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: yol); p.arguments = arg; try? p.run()
    }
    static func yap(_ s: String) {
        if s.hasPrefix("app:") {
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: String(s.dropFirst(4))), configuration: .init())
            return
        }
        let govde = s.split(separator: ":", maxSplits: 1).last.map(String.init) ?? ""
        if s.hasPrefix("url:") { if let u = URL(string: govde) { NSWorkspace.shared.open(u) }; return }
        if s.hasPrefix("kestirme:") { calistir("/usr/bin/shortcuts", ["run", govde]); Gosterge.shared.bildir("bolt.fill", govde); return }
        let g = Gosterge.shared
        switch Is(rawValue: s) ?? .kapali {
        case .kapali: break
        case .sessiz:
            guard let m = Ses.sessiz(), Ses.sessizYap(!m) else { g.bildir("speaker.slash", cev("Bu çıkışta sessiz yok")); return }
            g.bildir(m ? "speaker.wave.2.fill" : "speaker.slash.fill", m ? cev("Ses açık") : cev("Ses kapalı"))
        case .mikrofon:
            guard let m = Ses.sessiz(giris: true), Ses.sessizYap(!m, giris: true) else { g.bildir("mic", cev("Bu mikrofon kapatılamıyor")); return }
            g.bildir(m ? "mic.fill" : "mic.slash.fill", m ? cev("Mikrofon açık") : cev("Mikrofon kapalı"))
        case .oynat: medya("toggle", "playpause.fill", cev("Oynat / duraklat"))
        case .sonraki: medya("next", "forward.end.fill", cev("Sonraki parça"))
        case .onceki: medya("prev", "backward.end.fill", cev("Önceki parça"))
        case .missionControl: calistir("/usr/bin/open", ["-a", "Mission Control"])
        case .uygulamaPencereleri: dock?("com.apple.expose.front.awake" as CFString, 0)
        case .masaustu: dock?("com.apple.showdesktop.awake" as CFString, 0)
        case .koyuMod:
            let oku = ozel("SkyLight", "SLSGetAppearanceThemeLegacy", (@convention(c) () -> Bool).self)
            let yaz = ozel("SkyLight", "SLSSetAppearanceThemeLegacy", (@convention(c) (Bool) -> Void).self)
            if let oku, let yaz { yaz(!oku()) }
        case .ekranGoruntusu: calistir("/usr/bin/open", ["-a", "Screenshot"])
        case .klavyeIsigi:
            guard let v = KlavyeIsigi.seviye else { g.bildir("light.max", cev("Klavye ışığı ayarlanamıyor")); return }
            if v > 0.01 { UserDefaults.standard.set(v, forKey: "sonIsik"); KlavyeIsigi.seviye = 0 }
            else { let s = UserDefaults.standard.double(forKey: "sonIsik"); KlavyeIsigi.seviye = s > 0.01 ? s : 0.5 }
            g.bildir("light.max", v > 0.01 ? cev("Klavye ışığı kapalı") : cev("Klavye ışığı açık"))
        case .kilitle: _ = kilit?()
        case .ekraniKapat: calistir("/usr/bin/pmset", ["displaysleepnow"])
        }
    }
    static func kestirmeler() -> [String] {
        let p = Process(), o = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts"); p.arguments = ["list"]; p.standardOutput = o; p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return [] }
        return String(decoding: o.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n").map(String.init)
    }

    /// Bir şey çalmıyorsa komut göndermez; yoksa macOS Müzik'i açar.
    static func medya(_ k: String, _ simge: String, _ yazi: String) {
        Medya.shared.bilgi { c in
            guard c != nil else { Gosterge.shared.bildir("music.note", cev("Çalan bir şey yok")); return }
            Medya.shared.komut(k)
            Gosterge.shared.bildir(simge, yazi)
            guard k != "toggle" else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                Medya.shared.bilgi { if let t = $0?.title { Gosterge.shared.bildir(simge, t) } }
            }
        }
    }
}
