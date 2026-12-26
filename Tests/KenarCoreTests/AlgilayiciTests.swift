import XCTest
@testable import KenarCore

final class AlgilayiciTests: XCTestCase {
    var a = Algilayici(); var t = 0.0
    override func setUp() { a = Algilayici(); t = 0 }

    func cek(_ p: [(Double, Double)], kalk: Bool = true, major: Double = 8, key: Double = 100, mod: Bool = true, btn: Bool = false) -> [Olay] {
        var o: [Olay] = []
        for q in p { t += 0.01; o += a.isle([Touch(id: 1, x: q.0, y: q.1, major: major)], Ortam(time: t, buttonDown: btn, keyIdle: key, modifierOK: mod)) }
        if kalk { t += 0.01; o += a.isle([], Ortam(time: t)) }
        return o
    }
    func yol(_ a: (Double, Double), _ b: (Double, Double), _ n: Int = 30) -> [(Double, Double)] {
        (0...n).map { let k = Double($0) / Double(n); return (a.0 + (b.0 - a.0) * k, a.1 + (b.1 - a.1) * k) }
    }
    func kaydi(_ o: [Olay]) -> Yan? { for x in o { if case .slideBegan(let e) = x { return e } }; return nil }
    func toplam(_ o: [Olay]) -> Double { o.reduce(0) { if case .slideMoved(_, let d) = $1 { return $0 + d }; return $0 } }

    func testDortKenar() {
        let r = cek(yol((119, 20), (118, 55)))
        XCTAssertEqual(kaydi(r), .right); XCTAssertEqual(r.last, .slideEnded(.right)); XCTAssertEqual(toplam(r), 32, accuracy: 1.5)
        XCTAssertLessThan(toplam(cek(yol((3, 55), (3, 20)))), -28)
        XCTAssertEqual(kaydi(cek(yol((40, 71), (80, 71)))), .top)
        XCTAssertEqual(kaydi(cek(yol((40, 3), (80, 4)))), .bottom)
    }
    func testOrtadanKenaraGidenImlec() {
        XCTAssertNil(kaydi(cek(yol((60, 30), (120, 30)) + yol((120, 30), (120, 70)))))
    }
    func testKenardanIceriGidenImlec() {
        XCTAssertNil(kaydi(cek(yol((119, 40), (60, 42)))))
        XCTAssertNil(kaydi(cek(yol((119, 30), (90, 60)))))
        // İçeri girip sonra dikey hareket: geri dönüş yok
        XCTAssertNil(kaydi(cek(yol((119, 30), (112, 30)) + yol((112, 30), (112, 60)))))
    }
    func testDinlenenBasparmak() {
        XCTAssertNil(kaydi(cek(yol((60, 4), (64, 5)))))
    }
    func testYazarkenAvucVeTik() {
        XCTAssertNil(kaydi(cek(yol((119, 20), (119, 55)), key: 0.1)))
        XCTAssertNil(kaydi(cek(yol((119, 20), (119, 55)), major: 25)))
        XCTAssertNil(kaydi(cek(yol((119, 20), (119, 55)), btn: true)))
        XCTAssertNil(kaydi(cek(yol((119, 20), (119, 55)), mod: false)))
    }
    func testIkiParmakKaydirmaKenardaTetiklemez() {
        var o: [Olay] = []
        for i in 0..<30 { t += 0.01; o += a.isle([Touch(id: 1, x: 118, y: 20 + Double(i)), Touch(id: 2, x: 100, y: 20 + Double(i))], Ortam(time: t)) }
        o += a.isle([], Ortam(time: t))
        XCTAssertNil(kaydi(o)); XCTAssertEqual(o.first, .swipeBegan); XCTAssertEqual(o.last, .swipeEnded)
        XCTAssertTrue(o.contains(.swipeMoved(0, 29)))
    }
    func testKistirmaPencereTasimaz() {
        for i in 0..<20 { t += 0.01; let d = Double(i)
            for x in a.isle([Touch(id: 1, x: 60 - d, y: 40), Touch(id: 2, x: 62 + d * 1.2, y: 40)], Ortam(time: t)) {
                if case .swipeMoved(let x, let y) = x { XCTAssertNil(Yerlesim.yon(x, y)) } } }
    }
    func testCiftDokunus() {
        a.ayar.buttons = [.top: 5]
        let son = Olay.button(.top, 4)
        XCTAssertFalse(cek([(118, 70), (118, 70)]).contains(son)); t += 0.1
        XCTAssertTrue(cek([(117, 70), (117, 70)]).contains(son)); t += 0.1
        XCTAssertFalse(cek([(117, 70)]).contains(son)); t += 1   // üçüncü dokunuş tekrar tetiklemez
        XCTAssertFalse(cek([(117, 70)]).contains(son)); t += 0.1 // yavaş
        XCTAssertFalse(cek([(5, 70)]).contains(.button(.top, 0))) // başka düğme
    }
    func testKosedenYoneGoreKenar() {
        XCTAssertEqual(kaydi(cek(yol((119, 71), (119, 40)))), .right)
        XCTAssertEqual(kaydi(cek(yol((119, 71), (80, 71)))), .top)
    }
    func testKapaliKenarVeAlan() {
        a.ayar.edges = [.right]; a.ayar.activeArea = 0.5
        XCTAssertNil(kaydi(cek(yol((3, 20), (3, 55)))))
        XCTAssertNil(kaydi(cek(yol((119, 50), (119, 20)))))
        XCTAssertEqual(kaydi(cek(yol((119, 30), (119, 60)))), .right)
    }
    func testTikKaydirmayiBitirir() {
        _ = cek(yol((119, 20), (119, 40)), kalk: false)
        XCTAssertEqual(cek([(119, 41)], btn: true), [.slideEnded(.right)])
    }
    func testDugmeler() {
        a.ayar.buttons = [.top: 4, .bottom: 3]
        XCTAssertEqual(cek([(20, 70)]), [.armed]); t += 0.1
        XCTAssertTrue(cek([(22, 69)]).contains(.button(.top, 0))); t += 1
        _ = cek([(100, 66)]); t += 0.1
        XCTAssertTrue(cek([(100, 66)]).contains(.button(.top, 3))); t += 1
        _ = cek([(20, 70)]); t += 0.1
        XCTAssertFalse(cek([(100, 70)]).contains { if case .button = $0 { return true }; return false }) // iki ayrı düğme
        t += 1; a.ayar.singleTap = true
        XCTAssertTrue(cek([(61, 4)]).contains(.button(.bottom, 1)))
        XCTAssertEqual(kaydi(cek(yol((40, 71), (80, 71)))), .top) // düğmeler kaydırmayı bozmaz
        XCTAssertFalse(cek(yol((40, 71), (80, 71))).contains { if case .button = $0 { return true }; return false })
        XCTAssertFalse(cek([(61, 40)]).contains { if case .button = $0 { return true }; return false })
    }
    func testUcParmak() {
        a.ayar.threeTap = true
        func uc(_ kay: Double, _ n: Int = 6) -> [Olay] {
            var o: [Olay] = []
            for i in 0..<n { t += 0.02; let d = kay * Double(i)
                o += a.isle((0..<min(3, i + 1)).map { Touch(id: Int32($0), x: 40 + Double($0) * 18 + d, y: 40) }, Ortam(time: t)) }
            t += 0.01; return o + a.isle([], Ortam(time: t))
        }
        XCTAssertEqual(uc(0).last, .threeTap)
        XCTAssertNotEqual(uc(3).last, .threeTap)      // üç parmak kaydırma
        XCTAssertNotEqual(uc(0, 30).last, .threeTap)  // uzun dinlenme
    }
    func testYonler() {
        XCTAssertNil(Yerlesim.yon(4, 4))
        XCTAssertEqual(Yerlesim.yon(-20, 1), .left); XCTAssertEqual(Yerlesim.yon(20, -2), .right)
        XCTAssertEqual(Yerlesim.yon(0, 15), .full); XCTAssertEqual(Yerlesim.yon(1, -15), .restore)
        XCTAssertEqual(Yerlesim.yon(12, 12), .topRight); XCTAssertEqual(Yerlesim.yon(-12, -12), .bottomLeft)
        let e = CGRect(x: 0, y: 33, width: 1471, height: 900)
        XCTAssertEqual(Yerlesim.left.cerceve(e)!.maxX, Yerlesim.right.cerceve(e)!.minX)
        XCTAssertEqual(Yerlesim.bottomRight.cerceve(e)!.maxY, e.maxY)
    }
    /// Pil için atlanan kareler sonucu değiştirmemeli.
    func testAtlananKarelerSonucuDegistirmez() {
        func kos(_ atla: Bool) -> [Olay] {
            var a = Algilayici(), out: [Olay] = []; a.ayar.twoFinger = false; a.ayar.buttons = [.top: 5]; a.ayar.edges = [.left, .right, .bottom]
            var tohum: UInt64 = 7; func r(_ m: Double) -> Double { tohum = tohum &* 6364136223846793005 &+ 1442695040888963407; return Double(tohum >> 33) / Double(1 << 31) * m }
            var z = 0.0
            for _ in 0..<3000 {
                let x = r(122), y = r(74), kenar = r(1) < 0.6, dx = r(2) - 1, dy = r(2) - 1, n = Int(r(25)), iki = r(1) < 0.2, tik = r(1) < 0.1
                let bx = kenar ? (r(1) < 0.5 ? r(8) : 114 + r(8)) : x
                for k in 0..<n {
                    z += 0.008
                    var t = [Touch(id: 1, x: bx + dx * Double(k), y: y + dy * Double(k))]; if iki, k > 3 { t.append(Touch(id: 2, x: 60, y: 30)) }
                    if atla, a.ilgisiz { continue }
                    out += a.isle(t, Ortam(time: z, buttonDown: tik && k > 5))
                }
                z += 0.05; out += a.isle([], Ortam(time: z))
            }
            return out
        }
        let tam = kos(false)
        XCTAssertGreaterThan(tam.count, 500); XCTAssertEqual(tam, kos(true))
    }
}
