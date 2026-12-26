import Foundation
import CoreGraphics

public enum Yan: String, Codable, CaseIterable, Sendable { case left, right, top, bottom }

/// Milimetre cinsinden parmak; başlangıç noktası touchpad'in sol alt köşesi.
public struct Touch: Sendable, Equatable {
    public var id: Int32, x: Double, y: Double, major: Double
    public init(id: Int32, x: Double, y: Double, major: Double = 8) { self.id = id; self.x = x; self.y = y; self.major = major }
}

public struct Ortam: Sendable {
    public var time: Double, buttonDown: Bool, keyIdle: Double, modifierOK: Bool
    public init(time: Double, buttonDown: Bool = false, keyIdle: Double = 100, modifierOK: Bool = true) {
        self.time = time; self.buttonDown = buttonDown; self.keyIdle = keyIdle; self.modifierOK = modifierOK
    }
}

public struct AlgilayiciAyar: Sendable {
    public var width = 122.0, height = 74.0
    public var strip = 8.0
    public var edges: Set<Yan> = Set(Yan.allCases)
    /// Üst ve alt kenardaki düğme sayısı (0 = yok)
    public var buttons: [Yan: Int] = [:]
    public var singleTap = false
    public var threeTap = false
    public var twoFinger = true
    /// Yan kenarlarda kaydırmanın başlayabileceği alt bölüm (1 = tamamı)
    public var activeArea = 1.0
    public init() {}
}

public enum Olay: Equatable, Sendable {
    case armed                       // şeride parmak değdi: imlecin yerini hatırla
    case slideBegan(Yan)
    case slideMoved(Yan, Double)    // mm; yukarı ve sağ artı
    case slideEnded(Yan)
    case button(Yan, Int)            // soldan sağa
    case threeTap
    case swipeBegan
    case swipeMoved(Double, Double)
    case swipeEnded
    case swipeCancelled
}

/// Parmak karelerinden niyeti çıkarır. Bir hareket ancak şeridin İÇİNDE başlar, tek parmakla
/// yapılır ve kenar BOYUNCA giderse kaydırma sayılır. Kararsız kalırsa hep imleçten yanadır.
public struct Algilayici {
    private enum Faz: Equatable { case idle, undecided, pointer, dead, sliding(Yan, Int32), two }
    public var ayar = AlgilayiciAyar()
    private var faz = Faz.idle
    private var origin: [Int32: Touch] = [:]
    private var first: Touch?
    private var last: Touch?
    private var startTime = 0.0
    private var maxTravel = 0.0
    private var maxCount = 0
    private var ilk: [Int32: Touch] = [:]    // oturumdaki her parmağın ilk yeri
    private var enUzak = 0.0, tik = false
    private var lastTap: (zone: String, time: Double)?

    public init() {}

    /// Bu temas artık hiçbir işe dönüşemez: parmaklar kalkana kadar kareler atlanabilir.
    public var ilgisiz: Bool { !ayar.threeTap && !ayar.twoFinger && (faz == .pointer || faz == .dead) }
    /// Açık hiçbir kenar ya da düğme yok.
    public var bosta: Bool { ayar.edges.isEmpty && ayar.buttons.isEmpty && !ayar.threeTap && !ayar.twoFinger }

    public mutating func isle(_ touches: [Touch], _ o: Ortam) -> [Olay] {
        if touches.isEmpty { return bitir(o) }
        var out: [Olay] = []
        maxCount = max(maxCount, touches.count)

        if faz == .idle {
            ilk = [:]; enUzak = 0; tik = o.keyIdle < 0.35
            startTime = o.time; maxTravel = 0; maxCount = touches.count; origin = [:]
            first = touches[0]; last = touches[0]
            faz = .undecided
            // Yazı yazarken değen avuç, tık ya da avuç kadar büyük temas kenar hareketi başlatmaz.
            if o.keyIdle < 0.35 || o.buttonDown || touches[0].major > 18 { faz = .pointer; lastTap = nil }
            else if touches.count == 1, !adaylar(touches[0], o).isEmpty { out.append(.armed) }
        }
        for t in touches where origin[t.id] == nil { origin[t.id] = t }
        for t in touches {
            if let i = ilk[t.id] { enUzak = max(enUzak, hypot(t.x - i.x, t.y - i.y)) } else { ilk[t.id] = t }
        }
        if o.buttonDown { tik = true }

        switch faz {
        case .idle, .dead: break
        case .undecided, .pointer:
            if o.buttonDown { faz = .dead; lastTap = nil; break }
            if touches.count == 2, ayar.twoFinger {
                origin = Dictionary(touches.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
                faz = .two; out.append(.swipeBegan); break
            }
            if touches.count > 1 { faz = .dead; break }
            guard faz == .undecided, let f = first, let t = touches.first else { break }
            guard t.id == f.id else { faz = .pointer; break }
            last = t
            let dx = t.x - f.x, dy = t.y - f.y
            maxTravel = max(maxTravel, hypot(dx, dy))
            if maxTravel < 3 { break }
            let c = adaylar(f, o)
            var bekle = false
            for e in c {
                let yan = e == .left || e == .right
                let along = abs(yan ? dy : dx), perp = abs(yan ? dx : dy)
                if perp > max(1.5, along * 0.5) || uzaklik(t, e) > ayar.strip + 3 { continue }
                // Alt kenar başparmağın dinlendiği yer: daha kesin bir hareket iste.
                if along >= (e == .bottom ? 7 : 3) {
                    faz = .sliding(e, t.id); out.append(.slideBegan(e)); bekle = true; break
                }
                bekle = true
            }
            if !bekle { faz = .pointer }
        case .sliding(let e, let id):
            guard !o.buttonDown, let t = touches.first(where: { $0.id == id }) else {
                faz = .dead; out.append(.slideEnded(e)); break
            }
            let p = last ?? t
            let d = (e == .left || e == .right) ? t.y - p.y : t.x - p.x
            last = t
            if d != 0 { out.append(.slideMoved(e, d)) }
        case .two:
            if o.buttonDown || touches.count > 2 { faz = .dead; out.append(.swipeCancelled); break }
            let ds = touches.compactMap { t in origin[t.id].map { (t.x - $0.x, t.y - $0.y) } }
            if touches.count < 2 { faz = .dead; out.append(.swipeEnded); break }
            let ax = ds.map(\.0).reduce(0, +) / 2, ay = ds.map(\.1).reduce(0, +) / 2
            // Dinlenen başparmak + tek parmak ya da kıstırma, iki parmak kaydırma değildir.
            let len = hypot(ax, ay)
            let birlikte = len < 1 || ds.allSatisfy { ($0.0 * ax + $0.1 * ay) / len > len * 0.5 }
            out.append(birlikte ? .swipeMoved(ax, ay) : .swipeMoved(0, 0))
        }
        return out
    }

    private mutating func bitir(_ o: Ortam) -> [Olay] {
        defer { faz = .idle; first = nil; last = nil; origin = [:] }
        if ayar.threeTap, maxCount == 3, !tik, enUzak < 2.5, o.time - startTime < 0.28, faz != .idle {
            lastTap = nil
            return faz == .two ? [.swipeCancelled, .threeTap] : [.threeTap]
        }
        switch faz {
        case .sliding(let e, _): lastTap = nil; return [.slideEnded(e)]
        case .two: lastTap = nil; return [.swipeEnded]
        case .undecided:
            guard maxCount == 1, maxTravel < 2.5, o.time - startTime < 0.25, o.modifierOK, let f = first, let z = bolge(f) else {
                lastTap = nil; return []
            }
            if case .button = z.1, ayar.singleTap { lastTap = nil; return [z.1] }
            if let l = lastTap, l.zone == z.0, startTime - l.time < 0.35 { lastTap = nil; return [z.1] }
            lastTap = (z.0, o.time)
            return []
        case .idle: return []
        default: lastTap = nil; return []
        }
    }

    private func uzaklik(_ t: Touch, _ e: Yan) -> Double {
        switch e {
        case .left: t.x
        case .right: ayar.width - t.x
        case .top: ayar.height - t.y
        case .bottom: t.y
        }
    }

    private func adaylar(_ t: Touch, _ o: Ortam) -> [Yan] {
        guard o.modifierOK else { return [] }
        return Yan.allCases.filter {
            ayar.edges.contains($0) && uzaklik(t, $0) <= ayar.strip
                && (($0 == .top || $0 == .bottom) || t.y <= ayar.height * ayar.activeArea)
        }
    }

    private func bolge(_ t: Touch) -> (String, Olay)? {
        for y in [Yan.top, .bottom] {
            guard let n = ayar.buttons[y], n > 0, uzaklik(t, y) <= 12 else { continue }
            let i = min(n - 1, max(0, Int(t.x / ayar.width * Double(n))))
            return ("\(y.rawValue)\(i)", .button(y, i))
        }
        return nil
    }
}

/// Başlık çubuğunda iki parmakla kaydırmanın hedefi.
public enum Yerlesim: String, Sendable, CaseIterable {
    case full, left, right, topLeft, topRight, bottomLeft, bottomRight, restore

    /// Sekiz yönlü; 9 mm'den kısa hareket seçim sayılmaz (geri dönerek vazgeçilebilir).
    public static func yon(_ dx: Double, _ dy: Double) -> Yerlesim? {
        guard hypot(dx, dy) >= 9 else { return nil }
        let i = (Int((atan2(dy, dx) / (.pi / 4)).rounded()) + 8) % 8
        return [.right, .topRight, .full, .topLeft, .left, .bottomLeft, .restore, .bottomRight][i]
    }

    /// `alan` ve sonuç: sol üst köşe başlangıçlı ekran koordinatı.
    public func cerceve(_ a: CGRect) -> CGRect? {
        let w = (a.width / 2).rounded(), h = (a.height / 2).rounded()
        switch self {
        case .full: return a
        case .left: return CGRect(x: a.minX, y: a.minY, width: w, height: a.height)
        case .right: return CGRect(x: a.minX + w, y: a.minY, width: a.width - w, height: a.height)
        case .topLeft: return CGRect(x: a.minX, y: a.minY, width: w, height: h)
        case .topRight: return CGRect(x: a.minX + w, y: a.minY, width: a.width - w, height: h)
        case .bottomLeft: return CGRect(x: a.minX, y: a.minY + h, width: w, height: a.height - h)
        case .bottomRight: return CGRect(x: a.minX + w, y: a.minY + h, width: a.width - w, height: a.height - h)
        case .restore: return nil
        }
    }
}
