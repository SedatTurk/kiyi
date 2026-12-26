import SwiftUI
import KenarCore

/// Ekrandaki gösterge, dokunulan kenarın yanında belirir: sağ kenar sağda, sol kenar solda.
final class Gosterge: ObservableObject {
    static let shared = Gosterge()
    enum Icerik: Equatable { case seviye(KenarIsi, Double, Bool), sarma(Double, Double, Double), bildiri(String, String), uygulamalar([Uyg], Int) }
    @Published var icerik: Icerik = .bildiri("", "")
    @Published var gorunur = false
    private var panel: NSPanel?, kapat: DispatchWorkItem?

    func seviye(_ i: KenarIsi, _ v: Double, _ e: Yan, sessiz: Bool = false) {
        guard Depo.shared.a.gosterge else { return }
        goster(.seviye(i, v, e == .left || e == .right), e, 0.9)
    }
    func sarma(_ hedef: Double, _ sure: Double, _ fark: Double, _ e: Yan) { goster(.sarma(hedef, sure, fark), e, 1.2) }
    func uygulamalar(_ l: [Uyg], _ i: Int, _ e: Yan) { goster(.uygulamalar(l, i), nil, 5) }
    func kapatHemen() { kapat?.perform(); kapat?.cancel() }
    func bildir(_ simge: String, _ yazi: String) { goster(.bildiri(simge, yazi), .bottom, 1.3) }

    private func goster(_ i: Icerik, _ e: Yan?, _ sure: Double) {
        let p = panel ?? kur(); panel = p
        let boy: CGSize = switch i {
        case .seviye(_, _, let dikey): dikey ? CGSize(width: 96, height: 270) : CGSize(width: 330, height: 96)
        case .sarma: CGSize(width: 400, height: 110)
        case .bildiri: CGSize(width: 420, height: 90)
        case .uygulamalar(let l, _): CGSize(width: CGFloat(l.count) * 72 + 60, height: 160)
        }
        let m = NSEvent.mouseLocation
        if let s = NSScreen.screens.first(where: { $0.frame.contains(m) }) ?? NSScreen.main {
            let v = s.visibleFrame
            let o: CGPoint = switch e {
            case .left: CGPoint(x: v.minX + 4, y: v.midY - boy.height / 2)
            case .right: CGPoint(x: v.maxX - boy.width - 4, y: v.midY - boy.height / 2)
            case .top: CGPoint(x: v.midX - boy.width / 2, y: v.maxY - boy.height - 4)
            case nil: CGPoint(x: v.midX - boy.width / 2, y: v.midY - boy.height / 2)
            case .bottom: CGPoint(x: v.midX - boy.width / 2, y: v.minY + 24)
            }
            let f = CGRect(origin: o, size: boy)
            if p.frame != f { p.setFrame(f, display: true) }
        }
        icerik = i
        p.orderFrontRegardless()
        if !gorunur { withAnimation(.easeOut(duration: 0.12)) { gorunur = true } }
        kapat?.cancel()
        let w = DispatchWorkItem { [weak self] in
            withAnimation(.easeIn(duration: 0.2)) { self?.gorunur = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { if self?.gorunur == false { self?.panel?.orderOut(nil) } }
        }
        kapat = w
        DispatchQueue.main.asyncAfter(deadline: .now() + sure, execute: w)
    }
    private func kur() -> NSPanel {
        let p = saydamPanel()
        p.contentView = NSHostingView(rootView: GostergeGorunumu(g: self))
        return p
    }
}

func saydamPanel() -> NSPanel {
    let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.ignoresMouseEvents = true
    p.level = .screenSaver; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false
    p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    return p
}

extension View {
    @ViewBuilder func cam<S: Shape>(_ s: S) -> some View {
        if #available(macOS 26.0, *) { glassEffect(.regular, in: s) }
        else { background(.ultraThinMaterial, in: s) }
    }
}

struct GostergeGorunumu: View {
    @ObservedObject var g: Gosterge
    var body: some View {
        Group {
            switch g.icerik {
            case .seviye(let i, let v, let dikey): seviye(i, v, dikey)
            case .sarma(let h, let s, let f): sarma(h, s, f)
            case .uygulamalar(let l, let i): uygulamalar(l, i)
            case .bildiri(let i, let y):
                HStack(spacing: 10) {
                    Image(systemName: i).font(.system(size: 17, weight: .semibold))
                    Text(y).font(.system(size: 15, weight: .medium)).lineLimit(1)
                }
                .padding(.horizontal, 20).frame(height: 48).cam(Capsule())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .opacity(g.gorunur ? 1 : 0)
    }
    @ViewBuilder func seviye(_ i: KenarIsi, _ v: Double, _ dikey: Bool) -> some View {
        let simge = i == .ses && v < 0.005 ? "speaker.slash.fill" : i.simge
        let yuzde = Text("\(Int((v * 100).rounded()))").font(.system(size: 15, weight: .semibold)).monospacedDigit()
        if dikey {
            VStack(spacing: 10) {
                yuzde
                cubuk(v, i.renk, dikey: true)
                Image(systemName: simge).font(.system(size: 17, weight: .semibold)).frame(height: 20)
            }
            .padding(.vertical, 16).frame(width: 56).cam(Capsule())
        } else {
            HStack(spacing: 12) {
                Image(systemName: simge).font(.system(size: 17, weight: .semibold)).frame(width: 22)
                cubuk(v, i.renk, dikey: false)
                yuzde.frame(width: 32, alignment: .trailing)
            }
            .padding(.horizontal, 18).frame(height: 52).cam(Capsule())
        }
    }
    func cubuk(_ v: Double, _ renk: Color, dikey: Bool) -> some View {
        GeometryReader { b in
            ZStack(alignment: dikey ? .bottom : .leading) {
                Capsule().fill(.primary.opacity(0.14))
                Capsule().fill(renk).frame(width: dikey ? nil : max(8, b.size.width * v), height: dikey ? max(8, b.size.height * v) : nil)
                    .opacity(v < 0.005 ? 0 : 1)
            }
        }
        .frame(width: dikey ? 8 : nil, height: dikey ? nil : 8)
    }
    func uygulamalar(_ l: [Uyg], _ i: Int) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(Array(l.enumerated()), id: \.offset) { k, u in
                    Image(nsImage: u.simge).resizable().frame(width: 52, height: 52).padding(6)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.primary.opacity(k == i ? 0.18 : 0)))
                }
            }
            Text(i < l.count ? l[i].ad : "").font(.system(size: 13, weight: .semibold))
        }
        .padding(14).cam(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
    func sarma(_ h: Double, _ s: Double, _ f: Double) -> some View {
        VStack(spacing: 9) {
            Text((f < 0 ? "−" : "+") + sure(abs(f))).font(.system(size: 15, weight: .semibold)).monospacedDigit()
            HStack(spacing: 10) {
                Text(sure(h)); cubuk(s > 0 ? h / s : 0, KenarIsi.sar.renk, dikey: false); Text(sure(s))
            }.font(.system(size: 12, weight: .medium)).monospacedDigit()
        }
        .padding(.horizontal, 22).frame(height: 72).cam(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

struct Uyg: Equatable {
    var ad: String, url: URL, simge: NSImage
    /// Öndekinden arkadakine, ekranda penceresi olan uygulamalar.
    static func liste() -> [Uyg] {
        let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var gorulen = Set<pid_t>(), son: [Uyg] = []
        for d in l where d[kCGWindowLayer as String] as? Int == 0 {
            guard let p = d[kCGWindowOwnerPID as String] as? pid_t, gorulen.insert(p).inserted,
                  let a = NSRunningApplication(processIdentifier: p), a.activationPolicy == .regular, let u = a.bundleURL else { continue }
            son.append(Uyg(ad: a.localizedName ?? "", url: u, simge: a.icon ?? NSImage()))
        }
        return Array(son.prefix(9))
    }
}

func sure(_ s: Double) -> String {
    let t = Int(max(0, s).rounded())
    return t >= 3600 ? String(format: "%d:%02d:%02d", t / 3600, t / 60 % 60, t % 60) : String(format: "%d:%02d", t / 60, t % 60)
}
