<p align="center"><img src="docs/icon.png" width="128" alt="Kıyı simgesi"></p>
<h1 align="center">Kıyı</h1>
<p align="center">MacBook touchpad'inin kenarlarını kaydırma çubuğuna ve düğmeye çevirir.<br>Ücretsiz, açık kaynak, izin istemez, internete bağlanmaz.</p>
<p align="center"><a href="README.md">English</a> · <b>Türkçe</b> · <a href="https://github.com/SedatTurk/kiyi/releases/latest"><b>İndir</b></a></p>

![Kıyı ana penceresi](docs/tr/main.png)

Kıyı, menü çubuğunda duran küçük bir uygulama. Mac Türkçeyse Türkçe, değilse İngilizce açılır. Parmağını touchpad'in kenarında kaydırınca ses ya da parlaklık değişir, üst kenara iki kez dokununca seçtiğin iş çalışır. Touchpad'in geri kalanı her zamanki gibi kullanılır.

## Ne yapar?

| Kenar | İlk ayar | Nasıl |
| --- | --- | --- |
| Sağ | Ses | Yukarı / aşağı kaydır |
| Sol | Ekran parlaklığı | Yukarı / aşağı kaydır |
| Alt | Çalan şarkıyı ya da videoyu sarma | Sağa / sola kaydır |
| Üst | Beş düğme: bütün pencereler, ekran görüntüsü, koyu/açık görünüm, klavye ışığı, sessiz | İki kez dokun |

Hepsi değiştirilebilir:

- **Kaydırma:** ses, parlaklık, klavye ışığı, mikrofon seviyesi, ileri/geri sarma, parça değiştirme, uygulama değiştirme ya da kapalı.
- **Düğmeler:** üst ve alt kenarda en çok altışar tane. Sessiz, mikrofonu kapatma, oynat/duraklat, önceki, sonraki, bütün pencereler, uygulamanın pencereleri, masaüstü, ekran görüntüsü, koyu görünüm, klavye ışığı, kilitleme, ekranı uyutma. Ayrıca **istediğin uygulamayı** ya da **siteyi açabilir**, **Kestirme çalıştırabilirsin**.
- **Tıkla değiştir, sürükle taşı.** Bir düğmeye ya da kenara tıklayınca yeni görevini seçersin, sürükleyince yerini değiştirirsin.
- **İsteğe bağlı tuş:** kenarlar yalnız `fn`, `⌥ option` ya da ikisinden biri basılıyken çalışsın.
- **His:** kaydırma hızı, titreşim gücü, ince ayar (`⇧⌥` basılı tut), ekranda seviye göstergesi.
- **Yanlışlıkla çalışmasın diye:** kenar genişliği ayarı, yan kenarlarda başlangıç yerini sınırlama, seçtiğin uygulamalarda durma. Kaydırma ancak kenarın *içinde* başlar, tek parmakla yapılır ve kenar boyunca giderse sayılır.

| Tıkla, görev seç | Sürükle, yerini değiştir |
| --- | --- |
| ![Görev seçme](docs/tr/assign.png) | ![Düğme sürükleme](docs/tr/drag.png) |

<details><summary>Ayarlar ekranı</summary>

![Ayarlar](docs/tr/settings.png)
</details>

## Gerekenler

- Apple silikonlu (M serisi) ve dahili touchpad'li bir Mac
- macOS 14 ya da üstü

Şimdiye kadar yalnız **tek bir bilgisayarda, macOS 27.3 yüklü MacBook Air M2'de** denendi. Başka bir Mac'te denersen nasıl çalıştığını [buraya yaz](https://github.com/SedatTurk/kiyi/issues).

## Kurulum

### İndirerek

1. [Son sürümden](https://github.com/SedatTurk/kiyi/releases/latest) `Kiyi.zip` dosyasını indir ve aç.
2. **Kıyı**'yı Uygulamalar klasörüne taşı ve çalıştır.
3. Mac ilk açılışta engeller, çünkü uygulama **Apple tarafından onaylanmış (notarized) değil**; bunun için ücretli geliştirici sertifikası gerekiyor. Güveniyorsan **Sistem Ayarları → Gizlilik ve Güvenlik** sayfasında aşağı in ve **Yine de Aç**'ı seç.

Bu uyarıyı geçmek istemezsen kodu inceleyip kendin derleyebilirsin:

### Kaynaktan derleyerek

Xcode ya da Komut Satırı Araçları gerekir.

```sh
git clone https://github.com/SedatTurk/kiyi.git
cd kiyi
./kur.sh
```

`kur.sh` uygulamayı derler ve `/Applications/Kıyı.app` olarak kurar, orada eski bir kopya varsa yerine geçer. Kurmadan yalnız derlemek için: `./kur.sh --kurma`

### Kaldırma

Açtıysan "Mac açılınca başlat" ayarını kapat, menü çubuğundan Kıyı'dan çık ve uygulamayı Çöp Sepeti'ne at. Ayarlarını da silmek için: `defaults delete com.sedat.kenar`

## Gizlilik

- Uygulama Erişilebilirlik izni ya da başka bir sistem izni istemez.
- İçinde internete bağlanan kod, istatistik toplama ya da hesap yok. Site düğmesi adresi yalnızca tarayıcına verir.
- Ayarların kendi Mac'inde kalır.

## Pil

Kıyı bütün gün açık kalsın diye yapıldı: touchpad'e dokunmadığın sürece bir şey yapmaz, dokunuşun kenar hareketine dönüşmeyeceği belli olunca da onu izlemeyi bırakır. MacBook Air M2'de, macOS'in uygulama başına bildirdiği değerlerle, her durum 20 saniye ölçüldü:

| Durum | İşlemci | Güç |
| --- | --- | --- |
| Boşta | %0,1 | 0,4 mW |
| Sürekli imleç gezdirme (benzetim) | %0,2 | 0,8 mW |
| Aynısı, ayar penceresi açıkken | %0,7 | 6,5 mW |

Senin Mac'inde farklı çıkabilir. Değerler yalnız Kıyı'nın kendi sürecini kapsar, macOS'in onun için yaptığı işi değil.

## Nasıl çalışıyor?

Swift ve SwiftUI ile yazıldı. Parmak konumları Apple'ın herkese açık olmayan `MultitouchSupport` altyapısından geliyor; parlaklık, klavye ışığı ve medya denetimi de benzer altyapıları kullanıyor. İzin istememesinin, App Store'da olamamasının ve **ileride bir macOS güncellemesiyle bozulabilecek** olmasının sebebi bu.

| Yer | İçinde ne var |
| --- | --- |
| `Sources/KenarCore` | Hareket algılama: sisteme dokunmayan saf mantık |
| `Sources/Kenar` | Uygulama: touchpad, görevler, arayüz |
| `Diller` | Çeviriler |
| `Yardimci` | Medya yardımcısı ve simgeyi çizen betik |
| `Tests` | Algılama testleri, `swift test` ile çalışır |

## Bilinen sınırlar

- Harici monitör parlaklığı ve Magic Mouse desteği yok.
- Düğmeler yalnız üst ve alt kenara konabiliyor, yanlara değil.
- İndirilen sürüm Intel Mac'lerde çalışmaz; Intel'de hiç denenmedi.

## Claude ile yapıldı

Bu uygulama Anthropic'in yapay zekâ asistanı [Claude](https://claude.com/claude-code)'dan yardım alınarak yapıldı. Fikir, yönlendirme ve geri bildirimler Sedat'a ait; kod, simge ve bu belgeler Claude Code ile hazırlandı. Bağımsız bir projedir, Anthropic ya da Apple ile bir bağı yoktur.

## Katkı

Hata bildirimi, çeviri ve kod katkılarına açık. Yeni dil eklemek için `Diller/en.lproj` klasörünü kendi dil kodunla kopyala, sağ taraftaki yazıları çevir ve kodu `kur.sh` içindeki `CFBundleLocalizations` listesine ekle.

## Lisans

[MIT](LICENSE): ücretsiz kullanabilir, değiştirebilir ve paylaşabilirsin. Olduğu gibi sunulur, garanti verilmez.
