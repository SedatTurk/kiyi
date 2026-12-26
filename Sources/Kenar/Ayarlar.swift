import SwiftUI
import KenarCore
import ServiceManagement

/// Türkçe metin anahtardır; karşılığı Diller/<dil>.lproj içinde.
func cev(_ s: String) -> String { Bundle.main.localizedString(forKey: s, value: s, table: nil) }

enum KenarIsi: String, Codable, CaseIterable, Identifiable {
    case ses, parlaklik, klavye, mikrofon, parca, sar, uygulama, kapali
    var id: String { rawValue }
    private var bilgi: (String, String, Color) {
        switch self {
        case .ses: ("Ses", "speaker.wave.2.fill", Color(red: 0.20, green: 0.52, blue: 0.98))
        case .parlaklik: ("Parlaklık", "sun.max.fill", Color(red: 0.98, green: 0.66, blue: 0.10))
        case .klavye: ("Klavye ışığı", "light.max", Color(red: 0.13, green: 0.70, blue: 0.62))
        case .mikrofon: ("Mikrofon seviyesi", "mic.fill", Color(red: 0.90, green: 0.42, blue: 0.20))
        case .parca: ("Parça değiştir", "forward.end.fill", Color(red: 0.93, green: 0.30, blue: 0.45))
        case .sar: ("İleri / geri sar", "arrow.left.arrow.right", Color(red: 0.93, green: 0.30, blue: 0.45))
        case .uygulama: ("Uygulama değiştir", "square.stack.3d.up.fill", Color(red: 0.48, green: 0.40, blue: 0.93))
        case .kapali: ("Kapalı", "minus", .secondary)
        }
    }
    var ad: String { cev(bilgi.0) }
    var simge: String { bilgi.1 }
    var renk: Color { bilgi.2 }
    var seviyeli: Bool { [.ses, .parlaklik, .klavye, .mikrofon].contains(self) }
    static let gruplar: [(String, [KenarIsi])] = [
        ("Seviye", [.ses, .parlaklik, .klavye, .mikrofon]), ("Medya", [.sar, .parca]), ("Gezinme", [.uygulama]),
    ]
}

enum Is: String, CaseIterable, Identifiable {
    case kapali, sessiz, mikrofon, oynat, sonraki, onceki, missionControl, uygulamaPencereleri
    case masaustu, ekranGoruntusu, koyuMod, klavyeIsigi, kilitle, ekraniKapat
    var id: String { rawValue }
    private var bilgi: (String, String) {
        switch self {
        case .kapali: ("Kapalı", "minus")
        case .sessiz: ("Sesi kapat / aç", "speaker.slash.fill")
        case .mikrofon: ("Mikrofonu kapat / aç", "mic.slash.fill")
        case .oynat: ("Oynat / duraklat", "playpause.fill")
        case .sonraki: ("Sonraki parça", "forward.end.fill")
        case .onceki: ("Önceki parça", "backward.end.fill")
        case .missionControl: ("Bütün pencereler", "rectangle.3.group")
        case .uygulamaPencereleri: ("Uygulamanın pencereleri", "macwindow.on.rectangle")
        case .masaustu: ("Masaüstünü göster", "menubar.dock.rectangle")
        case .ekranGoruntusu: ("Ekran görüntüsü", "camera.viewfinder")
        case .koyuMod: ("Koyu / açık görünüm", "circle.lefthalf.filled")
        case .klavyeIsigi: ("Klavye ışığı aç / kapat", "light.max")
        case .kilitle: ("Ekranı kilitle", "lock.fill")
        case .ekraniKapat: ("Ekranı uyut", "moon.fill")
        }
    }
    var ad: String { cev(bilgi.0) }
    var simge: String { bilgi.1 }
    static let gruplar: [(String, [Is])] = [
        ("Ses ve medya", [.sessiz, .mikrofon, .oynat, .onceki, .sonraki]),
        ("Pencereler", [.missionControl, .uygulamaPencereleri, .masaustu]),
        ("Sistem", [.ekranGoruntusu, .koyuMod, .klavyeIsigi, .kilitle, .ekraniKapat]),
    ]
}

/// Atanan iş bir metindir: Is adı ya da "app:yol", "url:adres" ya da "kestirme:ad".
func isAdi(_ s: String) -> String {
    let d = s.split(separator: ":", maxSplits: 1).last.map(String.init) ?? ""
    if s.hasPrefix("app:") { return URL(fileURLWithPath: d).deletingPathExtension().lastPathComponent }
    if s.hasPrefix("url:") { return URL(string: d)?.host() ?? d }
    if s.hasPrefix("kestirme:") { return d }
    return (Is(rawValue: s) ?? .kapali).ad
}
/// Düğmenin altına sığan kısa ad.
func kisaAd(_ s: String) -> String {
    if Is(rawValue: s) == nil { return isAdi(s) }
    let k = switch Is(rawValue: s)! {
    case .kapali: "Boş"
    case .sessiz: "Sessiz"
    case .mikrofon: "Mikrofon"
    case .oynat: "Oynat"
    case .sonraki: "Sonraki"
    case .onceki: "Önceki"
    case .missionControl: "Pencereler"
    case .uygulamaPencereleri: "Uygulama"
    case .masaustu: "Masaüstü"
    case .ekranGoruntusu: "Ekran al"
    case .koyuMod: "Görünüm"
    case .klavyeIsigi: "Klavye ışığı"
    case .kilitle: "Kilitle"
    case .ekraniKapat: "Uyut"
    }
    return cev(k)
}
func isSimgesi(_ s: String) -> String {
    if s.hasPrefix("app:") { return "app.fill" }
    if s.hasPrefix("url:") { return "globe" }
    if s.hasPrefix("kestirme:") { return "bolt.fill" }
    return (Is(rawValue: s) ?? .kapali).simge
}

enum Titresim: Int, Codable, CaseIterable { case yok = 0, hafif = 3, orta = 4, guclu = 6
    var ad: String { switch self { case .yok: cev("Yok"); case .hafif: cev("Hafif"); case .orta: cev("Orta"); case .guclu: cev("Güçlü") } }
}

/// Kenarların çalışması için basılı tutulacak tuş.
enum Tus: String, Codable, CaseIterable {
    case yok, fn, option, ikisi
    var ad: String { switch self { case .yok: cev("Her zaman"); case .fn: "fn"; case .option: "⌥ option"; case .ikisi: cev("fn ya da ⌥") } }
    func uygun(_ f: CGEventFlags) -> Bool {
        switch self {
        case .yok: true
        case .fn: f.contains(.maskSecondaryFn)
        case .option: f.contains(.maskAlternate)
        case .ikisi: f.contains(.maskSecondaryFn) || f.contains(.maskAlternate)
        }
    }
}

struct Ayar: Codable, Equatable {
    var acik = true
    var kenarlar: [String: KenarIsi] = ["left": .parlaklik, "right": .ses, "top": .klavye, "bottom": .sar]
    var titresim = Titresim.hafif
    var hassasiyet = 1.0
    var serit = 8.0
    var bolum = 1.0
    var tus = Tus.yok
    var inceAyar = false
    /// Üst ve alt kenar ya düğme ya kaydırma olur.
    var dugmeli: [String] = ["top"]
    var dugmeler: [String: [String]] = ["top": ["missionControl", "ekranGoruntusu", "koyuMod", "klavyeIsigi", "sessiz"], "bottom": ["onceki", "oynat", "sonraki"]]
    var tekDokunus = false
    var durdur: [String] = []   // bu uygulamalar öndeyken çalışma
    var tersKaydir = false
    var gosterge = true

    func isi(_ e: Yan) -> KenarIsi { kenarlar[e.rawValue] ?? .kapali }
    func dugme(_ e: Yan, _ i: Int) -> String { let l = dugmeler[e.rawValue] ?? []; return i < l.count ? l[i] : "kapali" }
    func dugmeMi(_ e: Yan) -> Bool { dugmeli.contains(e.rawValue) }

    /// Sürükleyip bırakınca oluşacak düzen; bu ikisi yer değiştiremiyorsa nil.
    func tasinmis(_ a: Bolge, _ b: Bolge) -> Ayar? {
        guard a != b else { return nil }
        var y = self
        switch (a, b) {
        case (.dugme(let e, let i), .dugme(let f, let j)):
            guard var l = dugmeler[e.rawValue], l.indices.contains(i) else { return nil }
            if e == f {   // aynı sıra: araya gir, diğerleri kaysın
                guard l.indices.contains(j) else { return nil }
                l.insert(l.remove(at: i), at: j); y.dugmeler[e.rawValue] = l
            } else {
                guard var m = dugmeler[f.rawValue], m.indices.contains(j) else { return nil }
                (l[i], m[j]) = (m[j], l[i]); y.dugmeler[e.rawValue] = l; y.dugmeler[f.rawValue] = m
            }
        case (.kenar(let e), .kenar(let f)):
            y.kenarlar[e.rawValue] = isi(f); y.kenarlar[f.rawValue] = isi(e)
        case (.kenar(let e), .dugme(let f, _)):   // üst ile alt bütünüyle yer değiştirir; yanlara düğme sığmaz
            guard e == .top || e == .bottom else { return nil }
            y.kenarlar[e.rawValue] = isi(f); y.kenarlar[f.rawValue] = isi(e)
            y.dugmeler[e.rawValue] = dugmeler[f.rawValue]; y.dugmeler[f.rawValue] = dugmeler[e.rawValue]
            y.dugmeli = dugmeli.map { $0 == f.rawValue ? e.rawValue : $0 }
        case (.dugme, .kenar): return nil
        }
        return y
    }
}

final class Depo: ObservableObject {
    static let shared = Depo()
    @Published var a: Ayar { didSet { if a != oldValue { kaydet(); degisti?() } } }
    @Published var girisTeAc = SMAppService.mainApp.status == .enabled
    var degisti: (() -> Void)?

    /// Deneme kopyası: kayıtlı ayarları ne okur ne yazar.
    static let gecici = CommandLine.arguments.contains("--gecici")
    private init() {
        // Yeni sürümde eklenen alanlar eski kaydı bozmasın: kaydı varsayılanların üstüne bindir.
        let def = Ayar()
        a = def
        if !Self.gecici, let d = UserDefaults.standard.data(forKey: "ayar"),
           let eski = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           let y = try? JSONEncoder().encode(def),
           var temel = try? JSONSerialization.jsonObject(with: y) as? [String: Any] {
            temel.merge(eski) { $1 }
            if let b = try? JSONSerialization.data(withJSONObject: temel), let r = try? JSONDecoder().decode(Ayar.self, from: b) { a = r }
        }
    }
    private func kaydet() {
        if Self.gecici { print("AYAR ust=\(a.dugmeler["top"] ?? []) alt=\(a.dugmeler["bottom"] ?? []) dugmeli=\(a.dugmeli) " + Yan.allCases.map { "\($0.rawValue)=\(a.isi($0).rawValue)" }.joined(separator: " ")); fflush(stdout); return }
        if let d = try? JSONEncoder().encode(a) { UserDefaults.standard.set(d, forKey: "ayar") }
    }

    func giris(_ ac: Bool) {
        do { if ac { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() } }
        catch { NSLog("Kıyı: girişte aç ayarlanamadı: \(error)") }
        girisTeAc = SMAppService.mainApp.status == .enabled
    }
}
