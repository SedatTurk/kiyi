import SwiftUI
import KenarCore
import UniformTypeIdentifiers

extension Yan { var ad: String { switch self { case .left: cev("Sol kenar"); case .right: cev("Sağ kenar"); case .top: cev("Üst kenar"); case .bottom: cev("Alt kenar") } } }
extension Bolge {
    var yan: Yan { switch self { case .kenar(let e), .dugme(let e, _): e } }
    var ad: String { switch self { case .kenar(let e): e.ad; case .dugme(let e, let i): String(format: cev("%@, %lld. düğme"), e.ad, i + 1) } }
    func nasil(_ tek: Bool) -> String {
        switch self {
        case .kenar(let e): e == .left || e == .right ? cev("Yukarı aşağı kaydırınca") : cev("Sağa sola kaydırınca")
        case .dugme: tek ? cev("Bir kez dokununca") : cev("İki kez dokununca")
        }
    }
}

struct Basilir: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.scaleEffect(c.isPressed ? 0.96 : 1).animation(.easeOut(duration: 0.12), value: c.isPressed)
    }
}

// MARK: Touchpad

/// Touchpad'in canlı çizimi. Renk yalnız seviye çubuklarında; gerisi sakin.
struct PadGorunumu: View {
    @ObservedObject var depo = Depo.shared
    @ObservedObject var motor = Motor.shared
    @Binding var secili: Bolge?
    var kucuk = false
    @State private var seviye: [Yan: Double] = [:]
    @State private var ust: Bolge?
    private struct Tasima { var b: Bolge, kayma: CGSize, yer: CGPoint }
    @GestureState private var tasima: Tasima?
    @State private var cerceve: [Bolge: CGRect] = [:]
    private var pay: CGFloat { kucuk ? 8 : 14 }
    private var kose: CGFloat { kucuk ? 12 : 18 }

    var body: some View {
        VStack(spacing: pay) {
            serit(.top).frame(height: kucuk ? 38 : 70).zIndex(tasima?.b.yan == .top ? 1 : 0)
            HStack(spacing: pay) {
                dikey(.left).frame(width: kucuk ? 34 : 62)
                orta
                dikey(.right).frame(width: kucuk ? 34 : 62)
            }.zIndex(tasima?.b.yan == .left || tasima?.b.yan == .right ? 1 : 0)
            serit(.bottom).frame(height: depo.a.dugmeMi(.bottom) ? (kucuk ? 38 : 70) : (kucuk ? 30 : 46)).zIndex(tasima?.b.yan == .bottom ? 1 : 0)
        }
        .coordinateSpace(name: "pad")
        .padding(pay)
        .background {
            let s = RoundedRectangle(cornerRadius: kose + pay, style: .continuous)
            s.fill(Color(nsColor: .controlBackgroundColor)).shadow(color: .black.opacity(0.16), radius: kucuk ? 5 : 16, y: kucuk ? 2 : 7)
                .overlay(s.strokeBorder(.primary.opacity(0.09)))
        }
        .overlay(ParmakNoktalari(b: kucuk ? 16 : 28).allowsHitTesting(false))
        .aspectRatio(122.0 / 76, contentMode: .fit)
        .opacity(depo.a.acik ? 1 : 0.45)
        .focusEffectDisabled()
        .onAppear { oku() }
        .onReceive(motor.nabiz) { oku() }
        .onReceive(Parmaklar.shared.$l) { _ in if motor.etkin != nil { oku() } }
        .onChange(of: depo.a) { oku() }
    }

    @ViewBuilder private var orta: some View {
        VStack(spacing: 4) {
            if tasima != nil {
                Text(hedef == nil ? "Yeni yerinin üstüne götür" : "Bırak, yer değiştirsin").font(.title3.weight(.medium)).foregroundStyle(.secondary)
            } else if let e = motor.etkin {
                Text(depo.a.isi(e).ad).font(kucuk ? .caption.weight(.medium) : .title3.weight(.medium)).foregroundStyle(.secondary)
                if let v = seviye[e] { Text("\(Int((v * 100).rounded()))").font(.system(size: kucuk ? 26 : 56, weight: .semibold, design: .rounded)).monospacedDigit() }
            } else if case .dugme(let e, let i)? = motor.vurulan {
                Text(isAdi(depo.a.dugme(e, i))).font(kucuk ? .callout.weight(.medium) : .title3.weight(.medium))
            } else if !kucuk {
                Text("Değiştirmek için tıkla, taşımak için sürükle").font(.title3.weight(.medium))
                Text("Düğmeler de kenarlar da taşınır").font(.callout).foregroundStyle(.secondary)
                if depo.a.tus != .yok { Text("Denerken \(depo.a.tus.ad) basılı tut").font(.callout).foregroundStyle(.secondary) }
            }
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Parmağın altındaki, taşınanla yer değiştirebilecek bölge.
    private var hedef: Bolge? { tasima.flatMap { hedefi($0.b, $0.yer) } }
    private func hedefi(_ b: Bolge, _ yer: CGPoint) -> Bolge? {
        cerceve.first { k, c in
            guard c.contains(yer), depo.a.tasinmis(b, k) != nil else { return false }
            if case .dugme(let e, _) = k { return depo.a.dugmeMi(e) }   // çizimde artık olmayan eski çerçeveleri atla
            return !depo.a.dugmeMi(k.yan)
        }?.key
    }
    /// Taşınan parmağı izler; aynı sıradaki düğmeler ona yer açar.
    private func kayma(_ b: Bolge) -> CGSize {
        guard let t = tasima else { return .zero }
        if t.b == b { return t.kayma }
        if case .dugme(let e, let i) = b, case .dugme(let f, let k) = t.b, e == f, case .dugme(let h, let j)? = hedef, h == e, let g = cerceve[b]?.width {
            let adim = g + 8
            if i > k, i <= j { return CGSize(width: -adim, height: 0) }
            if i < k, i >= j { return CGSize(width: adim, height: 0) }
        }
        return .zero
    }
    /// Yer açmak yerine takas olacaksa hedefi çerçevele.
    private func takasMi(_ b: Bolge) -> Bool {
        guard let t = tasima, let h = hedef else { return false }
        if case .dugme(let e, _) = t.b, case .dugme(let f, _) = h { return e != f && h == b }
        if case .dugme(let f, _) = h { return b.yan == f }
        return h == b
    }

    /// Tıklanabilir bölge: üstüne gelince belirir, tıklayınca yanında seçim açılır.
    private func bolge<V: View>(_ b: Bolge, _ zemin: Double, _ ad: String, @ViewBuilder _ ic: () -> V) -> some View {
        let s = RoundedRectangle(cornerRadius: kose, style: .continuous), canli = motor.vurulan == b || (motor.etkin != nil && b == .kenar(motor.etkin!))
        let tasinan = tasima?.b == b
        return Button { secili = b } label: {
            ic().frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(s.fill(.primary.opacity(canli ? 0.16 : zemin + (ust == b || secili == b ? 0.05 : 0))))
                .background { if tasinan { s.fill(Color(nsColor: .controlBackgroundColor)).shadow(color: .black.opacity(0.35), radius: 12, y: 5) } }
                .overlay(s.strokeBorder(Color.accentColor, lineWidth: (secili == b && !kucuk) || takasMi(b) ? 2 : 0))
                .overlay(alignment: .topTrailing) {
                    if !kucuk, case .dugme = b { Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary).padding(10) }
                }
                .contentShape(s)
        }
        .buttonStyle(Basilir())
        .onHover { ust = $0 ? b : ust == b ? nil : ust }
        .help("\(b.ad): \(ad)").accessibilityLabel("\(b.ad), \(ad)")
        .popover(isPresented: Binding(get: { !kucuk && secili == b }, set: { if !$0, secili == b { secili = nil } }),
                 arrowEdge: b.yan == .left ? .trailing : b.yan == .right ? .leading : b.yan == .top ? .bottom : .top) {
            SecimPaneli(bolge: b, sec: { secili = $0 }).frame(width: 290, height: 430)
        }
        .offset(kayma(b))
        .animation(tasima == nil || tasinan ? nil : .easeOut(duration: 0.18), value: hedef)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("pad")) } action: { cerceve[b] = $0 }
        .onDisappear { cerceve[b] = nil }
        .zIndex(tasinan ? 1 : 0)
        .highPriorityGesture(DragGesture(minimumDistance: 6, coordinateSpace: .named("pad"))
            .updating($tasima) { v, t, _ in t = Tasima(b: b, kayma: v.translation, yer: v.location) }
            .onChanged { _ in if secili != nil { secili = nil } }
            .onEnded { v in if let h = hedefi(b, v.location), let y = depo.a.tasinmis(b, h) { depo.a = y } },
            including: kucuk ? .subviews : .all)
    }

    private func dikey(_ e: Yan) -> some View {
        let i = depo.a.isi(e), v = seviye[e]
        return bolge(.kenar(e), 0, i.ad) {
            VStack(spacing: kucuk ? 6 : 10) {
                if !kucuk { Text(v.map { "\(Int(($0 * 100).rounded()))" } ?? " ").font(.callout.weight(.semibold)).monospacedDigit() }
                cubuk(v, i, dikey: true)
                Image(systemName: i.simge).font(.system(size: kucuk ? 12 : 17, weight: .medium)).foregroundStyle(.secondary).frame(height: kucuk ? 14 : 22)
            }.padding(.vertical, kucuk ? 6 : 12)
        }
    }

    private func cubuk(_ v: Double?, _ i: KenarIsi, dikey: Bool) -> some View {
        let kalin: CGFloat = kucuk ? 6 : 10
        return GeometryReader { g in
            ZStack(alignment: dikey ? .bottom : .leading) {
                Capsule().fill(.primary.opacity(0.10))
                if let v, v > 0.004 {
                    Capsule().fill(i.renk).frame(width: dikey ? nil : max(kalin, g.size.width * v), height: dikey ? max(kalin, g.size.height * v) : nil)
                }
            }
        }.frame(width: dikey ? kalin : nil, height: dikey ? nil : kalin)
    }

    @ViewBuilder private func serit(_ e: Yan) -> some View {
        if depo.a.dugmeMi(e) {
            HStack(spacing: kucuk ? 4 : 8) {
                ForEach(Array((depo.a.dugmeler[e.rawValue] ?? []).enumerated()), id: \.offset) { i, s in
                    bolge(.dugme(e, i), 0.06, isAdi(s)) {
                        VStack(spacing: 5) {
                            if s.hasPrefix("app:") {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: String(s.dropFirst(4)))).resizable().scaledToFit().frame(height: kucuk ? 20 : 28)
                            } else {
                                Image(systemName: s == "kapali" ? "plus" : isSimgesi(s)).font(.system(size: kucuk ? 13 : 19, weight: .medium)).frame(height: kucuk ? 20 : 26)
                            }
                            if !kucuk { Text(kisaAd(s)).font(.caption).lineLimit(1).padding(.horizontal, 4) }
                        }.foregroundStyle(s == "kapali" ? .secondary : .primary)
                    }
                }
                if !kucuk, (depo.a.dugmeler[e.rawValue] ?? []).count < 6 {
                    Button {
                        let n = depo.a.dugmeler[e.rawValue]?.count ?? 0
                        depo.a.dugmeler[e.rawValue, default: []].append("kapali")
                        DispatchQueue.main.async { secili = .dugme(e, n) }
                    } label: {
                        Image(systemName: "plus").font(.system(size: 14, weight: .semibold)).foregroundStyle(.secondary)
                            .frame(width: 40).frame(maxHeight: .infinity).contentShape(Rectangle())
                    }.buttonStyle(Basilir()).help("Düğme ekle").accessibilityLabel("Düğme ekle")
                }
            }
        } else {
            let i = depo.a.isi(e)
            bolge(.kenar(e), 0, i.ad) {
                HStack(spacing: kucuk ? 8 : 12) {
                    Image(systemName: i.simge).font(.system(size: kucuk ? 12 : 17, weight: .medium)).foregroundStyle(.secondary)
                    if !kucuk { Text(i.ad).font(.callout) }
                    if i.seviyeli { cubuk(seviye[e], i, dikey: false) }
                    else if i != .kapali {
                        HStack(spacing: 6) { Image(systemName: "chevron.left"); Capsule().fill(i.renk.opacity(0.55)).frame(height: kucuk ? 3 : 4); Image(systemName: "chevron.right") }
                            .font(.system(size: kucuk ? 9 : 12, weight: .semibold)).foregroundStyle(i.renk)
                    } else { Spacer() }
                    if !kucuk, let v = seviye[e] { Text("\(Int((v * 100).rounded()))").font(.callout.weight(.semibold)).monospacedDigit() }
                }.padding(.horizontal, kucuk ? 10 : 18)
            }
        }
    }

    private func oku() {
        var y: [Yan: Double] = [:]
        for e in Yan.allCases where !depo.a.dugmeMi(e) {
            y[e] = switch depo.a.isi(e) {
            case .ses: Ses.sessiz() == true ? 0 : Ses.seviye
            case .parlaklik: Parlaklik.seviye
            case .klavye: KlavyeIsigi.seviye
            case .mikrofon: Ses.mikrofon
            default: nil
            }
        }
        if y != seviye { seviye = y }   // değişmediyse yeniden çizme
    }
}

private struct ParmakNoktalari: View {
    @ObservedObject var p = Parmaklar.shared
    let b: CGFloat
    var body: some View {
        GeometryReader { g in
            ForEach(Array(p.l.enumerated()), id: \.offset) { _, p in
                Circle().fill(.primary.opacity(0.16)).overlay(Circle().strokeBorder(.primary.opacity(0.25)))
                    .frame(width: b, height: b).position(x: p.x * g.size.width, y: p.y * g.size.height)
            }
        }
    }
}

// MARK: Seçim

struct SecimSatiri: View {
    let ad: String, simge: String, renk: Color, secili: Bool, yap: () -> Void
    @State private var ust = false
    var body: some View {
        Button(action: yap) {
            HStack(spacing: 10) {
                Image(systemName: simge).font(.system(size: 13, weight: .semibold)).foregroundStyle(renk).frame(width: 24)
                Text(ad).lineLimit(1)
                Spacer(minLength: 0)
                if secili { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.accentColor) }
            }
            .padding(.horizontal, 8).frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(secili ? Color.accentColor.opacity(0.16) : .primary.opacity(ust ? 0.06 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).onHover { ust = $0 }.accessibilityAddTraits(secili ? .isSelected : [])
    }
}

struct SecimPaneli: View {
    @ObservedObject var depo = Depo.shared
    let bolge: Bolge
    let sec: (Bolge?) -> Void
    @State private var adres = ""
    @State private var adresAcik = false
    @State private var kestirmeler: [String] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(bolge.ad).font(.title3.weight(.semibold))
                Text(bolge.nasil(depo.a.tekDokunus)).font(.callout).foregroundStyle(.secondary)
            }.padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 10)
            if bolge.yan == .top || bolge.yan == .bottom {
                Picker("Tür", selection: Binding(get: { depo.a.dugmeMi(bolge.yan) }, set: tur)) { Text("Düğmeler").tag(true); Text("Kaydırma").tag(false) }
                    .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 16).padding(.bottom, 8)
            }
            if case .dugme(let e, let i) = bolge { duzen(e, i).padding(.horizontal, 16).padding(.bottom, 8) }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    if case .kenar(let e) = bolge { kenarListesi(e) } else { isListesi }
                }.padding(.horizontal, 8).padding(.vertical, 8)
            }
        }
        .task { kestirmeler = await Task.detached { Eylem.kestirmeler() }.value }
        .onChange(of: bolge) { adresAcik = false }
    }

    private func tur(_ d: Bool) {
        let e = bolge.yan
        if d, !depo.a.dugmeMi(e) { depo.a.dugmeli.append(e.rawValue) } else if !d { depo.a.dugmeli.removeAll { $0 == e.rawValue } }
        if !d, depo.a.isi(e) == .kapali { depo.a.kenarlar[e.rawValue] = e == .top ? .klavye : .sar }
        DispatchQueue.main.async { sec(d ? .dugme(e, 0) : .kenar(e)) }
    }
    /// Sırasını değiştir, sil, yenisini ekle.
    private func duzen(_ e: Yan, _ i: Int) -> some View {
        let l = depo.a.dugmeler[e.rawValue] ?? []
        func tasi(_ y: Int) { var k = l; k.swapAt(i, y); depo.a.dugmeler[e.rawValue] = k; sec(.dugme(e, y)) }
        return HStack(spacing: 6) {
            Button { tasi(i - 1) } label: { Image(systemName: "arrow.left") }.disabled(i == 0).help("Sola taşı").accessibilityLabel("Sola taşı")
            Button { tasi(i + 1) } label: { Image(systemName: "arrow.right") }.disabled(i >= l.count - 1).help("Sağa taşı").accessibilityLabel("Sağa taşı")
            Button { sec(nil); DispatchQueue.main.async { if i < l.count { depo.a.dugmeler[e.rawValue]?.remove(at: i) } } } label: { Image(systemName: "trash") }
                .disabled(l.count <= 1).help("Düğmeyi sil").accessibilityLabel("Düğmeyi sil")
            Spacer()
            Button("Düğme ekle") { depo.a.dugmeler[e.rawValue] = l + ["kapali"]; DispatchQueue.main.async { sec(.dugme(e, l.count)) } }.disabled(l.count >= 6)
        }
    }

    private func baslik(_ s: String) -> some View {
        Text(cev(s)).font(.caption.weight(.semibold)).foregroundStyle(.secondary).padding(.horizontal, 8).padding(.top, 10).padding(.bottom, 2)
    }
    @ViewBuilder private func kenarListesi(_ e: Yan) -> some View {
        let su = depo.a.isi(e)
        SecimSatiri(ad: cev("Kapalı"), simge: "minus", renk: .secondary, secili: su == .kapali) { depo.a.kenarlar[e.rawValue] = .kapali }
        ForEach(KenarIsi.gruplar, id: \.0) { g in
            baslik(g.0)
            ForEach(g.1) { i in SecimSatiri(ad: i.ad, simge: i.simge, renk: i.renk, secili: su == i) { depo.a.kenarlar[e.rawValue] = i } }
        }
    }

    private var su: String {
        switch bolge { case .dugme(let e, let i): depo.a.dugme(e, i); case .kenar: "" }
    }
    private func ata(_ s: String) {
        switch bolge {
        case .dugme(let e, let i): depo.a.dugmeler[e.rawValue]?[i] = s
        case .kenar: break
        }
    }
    @ViewBuilder private var isListesi: some View {
        SecimSatiri(ad: cev("Boş"), simge: "minus", renk: .secondary, secili: su == "kapali") { ata("kapali") }
        baslik("Kendin belirle")
        SecimSatiri(ad: su.hasPrefix("app:") ? isAdi(su) : cev("Uygulama aç…"), simge: "app.fill", renk: .accentColor, secili: su.hasPrefix("app:")) { uygulamaSec() }
        SecimSatiri(ad: su.hasPrefix("url:") ? isAdi(su) : cev("Site aç…"), simge: "globe", renk: .accentColor, secili: su.hasPrefix("url:")) {
            adres = su.hasPrefix("url:") ? String(su.dropFirst(4)) : ""; adresAcik.toggle()
        }
        if adresAcik {
            HStack {
                TextField("ornek.com", text: $adres).textFieldStyle(.roundedBorder).onSubmit(siteAta)
                Button("Ekle", action: siteAta).disabled(adres.trimmingCharacters(in: .whitespaces).isEmpty)
            }.padding(.horizontal, 8).padding(.vertical, 4)
        }
        if !kestirmeler.isEmpty {
            Menu { ForEach(kestirmeler, id: \.self) { k in Button(k) { ata("kestirme:" + k) } } } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bolt.fill").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.accentColor).frame(width: 24)
                    Text(su.hasPrefix("kestirme:") ? isAdi(su) : cev("Kestirme çalıştır…")).lineLimit(1)
                    Spacer(minLength: 0)
                    if su.hasPrefix("kestirme:") { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.accentColor) }
                }.padding(.horizontal, 8).frame(height: 32).contentShape(Rectangle())
            }.menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
        }
        ForEach(Is.gruplar, id: \.0) { g in
            baslik(g.0)
            ForEach(g.1) { i in SecimSatiri(ad: i.ad, simge: i.simge, renk: .primary, secili: su == i.rawValue) { ata(i.rawValue) } }
        }
    }
    private func siteAta() {
        let s = adres.trimmingCharacters(in: .whitespaces)
        guard !s.isEmpty else { return }
        let t = s.contains("://") ? s : "https://" + s
        if URL(string: t) != nil { ata("url:" + t); adresAcik = false }
    }
    private func uygulamaSec() { if let u = uygulamaPaneli(cev("Dokununca açılacak uygulamayı seç")) { ata("app:" + u.path) } }
}

func uygulamaPaneli(_ m: String) -> URL? {
    let p = NSOpenPanel()
    p.directoryURL = URL(fileURLWithPath: "/Applications"); p.allowedContentTypes = [.application]; p.message = m; p.prompt = cev("Seç")
    return p.runModal() == .OK ? p.url : nil
}

// MARK: Ana pencere

struct AnaPencere: View {
    @ObservedObject var depo = Depo.shared
    @State var sayfa = 0
    @State var secili: Bolge?
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Picker("Sayfa", selection: $sayfa) { Text("Touchpad").tag(0); Text("Ayarlar").tag(1) }
                    .pickerStyle(.segmented).labelsHidden().fixedSize().focusEffectDisabled()
                HStack { Spacer(); Toggle("Kıyı açık", isOn: $depo.a.acik).toggleStyle(.switch).labelsHidden().help("Kıyı'yı aç / kapat") }
            }.padding(.horizontal, 18).frame(height: 52)
            switch sayfa {
            case 0:
                VStack(spacing: 20) {
                    Spacer(minLength: 0)
                    PadGorunumu(secili: $secili).frame(maxWidth: 660)
                    HStack(spacing: 12) {
                        Text(depo.a.tus == .yok ? "Kenarlar her zaman çalışır" : "Kenarlar yalnız bu tuş basılıyken çalışır")
                        Spacer()
                        Picker("Kontrol tuşu", selection: $depo.a.tus) { ForEach(Tus.allCases, id: \.self) { Text($0.ad) } }
                            .pickerStyle(.segmented).labelsHidden().fixedSize()
                    }.frame(maxWidth: 660)
                    Spacer(minLength: 0)
                }.padding(.horizontal, 40).padding(.bottom, 24)
            default: AyarSayfasi()
            }
        }.frame(width: 780, height: 640).background(Color(nsColor: .windowBackgroundColor)).ignoresSafeArea()
    }
}

struct Aciklamali: View {
    let ad: String, alt: String
    @Binding var acik: Bool
    var body: some View { Toggle(isOn: $acik) { Text(cev(ad)); Text(cev(alt)) } }
}

struct AyarSayfasi: View {
    @ObservedObject var depo = Depo.shared
    var body: some View {
        Form {
            Section("His") {
                LabeledContent("Kaydırma hızı") {
                    Slider(value: $depo.a.hassasiyet, in: 0.4...2.5) { EmptyView() } minimumValueLabel: { Text("Sakin") } maximumValueLabel: { Text("Hızlı") }.frame(width: 320)
                }
                Picker("Titreşim", selection: $depo.a.titresim) { ForEach(Titresim.allCases, id: \.self) { Text($0.ad) } }.pickerStyle(.segmented)
                Aciklamali(ad: "Hep ince ayar", alt: "Dörtte bir hızla ilerler. Kapalıyken ⇧⌥ basılı tutmak aynı işi görür.", acik: $depo.a.inceAyar)
                Toggle("Seviyeyi ekranda göster", isOn: $depo.a.gosterge)
                Toggle("Medya yönünü ters çevir", isOn: $depo.a.tersKaydir)
            }
            Section("Yanlışlıkla çalışırsa") {
                LabeledContent("Kenar genişliği") {
                    HStack { Slider(value: $depo.a.serit, in: 4...16, step: 1).frame(width: 260); Text("\(Int(depo.a.serit)) mm").monospacedDigit().frame(width: 50, alignment: .trailing) }
                }
                Picker("Yan kenarlarda başlangıç yeri", selection: $depo.a.bolum) {
                    Text("Her yer").tag(1.0); Text("Alt dörtte üç").tag(0.75); Text("Alt yarı").tag(0.5); Text("Alt çeyrek").tag(0.25)
                }
            }
            Section("Düğmeler") {
                Aciklamali(ad: "Düğmelerde tek dokunuş yetsin", alt: "Daha hızlı, ama yanlışlıkla açılma ihtimali artar.", acik: $depo.a.tekDokunus)
            }
            Section("Bu uygulamalarda dur") {
                ForEach(depo.a.durdur, id: \.self) { b in
                    HStack {
                        let u = NSWorkspace.shared.urlForApplication(withBundleIdentifier: b)
                        if let u { Image(nsImage: NSWorkspace.shared.icon(forFile: u.path)).resizable().frame(width: 20, height: 20) }
                        Text(u?.deletingPathExtension().lastPathComponent ?? b)
                        Spacer()
                        Button("Kaldır") { depo.a.durdur.removeAll { $0 == b } }
                    }
                }
                Button("Uygulama ekle…") {
                    if let u = uygulamaPaneli(cev("Kıyı bu uygulama öndeyken dursun")), let b = Bundle(url: u)?.bundleIdentifier, !depo.a.durdur.contains(b) { depo.a.durdur.append(b) }
                }
            }
            Section("Genel") {
                Toggle("Mac açılınca başlat", isOn: Binding(get: { depo.girisTeAc }, set: { depo.giris($0) }))
                Button("Bütün ayarları sıfırla", role: .destructive) { depo.a = Ayar() }
            }
        }.formStyle(.grouped)
    }
}

struct MenuPaneli: View {
    @ObservedObject var depo = Depo.shared
    @ObservedObject var motor = Motor.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Kıyı").font(.title3.weight(.semibold))
                Spacer()
                Toggle("Kıyı açık", isOn: $depo.a.acik).toggleStyle(.switch).labelsHidden()
            }
            PadGorunumu(secili: Binding(get: { nil }, set: { Pencere_.shared.ac($0) }), kucuk: true).frame(width: 288, height: 180)
            if let b = motor.on {
                Toggle("\(motor.onAd) içinde dur", isOn: Binding(get: { depo.a.durdur.contains(b) }, set: { d in
                    if d { depo.a.durdur.append(b) } else { depo.a.durdur.removeAll { $0 == b } } }))
            }
            HStack {
                Button("Düzenle…") { Pencere_.shared.ac(nil) }
                Spacer()
                Button("Çık") { NSApp.terminate(nil) }
            }
        }
        .padding(16).frame(width: 320)
    }
}

/// Ayar penceresinin sahibi.
final class Pencere_ {
    static let shared = Pencere_()
    private var w: NSWindow?
    func ac(_ b: Bolge?) {
        let v = NSHostingView(rootView: AnaPencere(secili: b))
        v.safeAreaRegions = []   // başlık çubuğu içeriğin üstünde, ek boşluk olmasın
        let w = w ?? {
            let w = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 780, height: 640), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
            w.title = "Kıyı"; w.titleVisibility = .hidden; w.titlebarAppearsTransparent = true; w.isMovableByWindowBackground = true; w.isReleasedWhenClosed = false; w.center()
            // Kapanınca içeriği bırak: görünmeyen pencere arka planda çizilmesin.
            NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: w, queue: .main) { n in
                DispatchQueue.main.async { (n.object as? NSWindow)?.contentView = nil; Motor.shared.gorunurlukDegisti() }
            }
            return w
        }()
        w.contentView = v; self.w = w
        NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil)
    }
}
