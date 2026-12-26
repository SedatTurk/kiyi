<p align="center"><img src="docs/icon.png" width="128" alt="Kıyı icon"></p>
<h1 align="center">Kıyı</h1>
<p align="center">Turn the edges of your MacBook trackpad into sliders and buttons.<br>Free, open source, no permissions, no network access.</p>
<p align="center"><b>English</b> · <a href="README.tr.md">Türkçe</a> · <a href="https://github.com/SedatTurk/kiyi/releases/latest"><b>Download</b></a></p>

![Kıyı main window](docs/main.png)

*Kıyı* is Turkish for "shore". It is a small menu bar app: slide a finger along the edge of the trackpad to change volume or brightness, double-tap the top edge to run an action, and use the rest of the trackpad as usual.

> **Language:** the app's interface is currently in Turkish only. The [short glossary](#interface-glossary) below covers what you need to find your way around.

## What it does

| Edge | Default | How |
| --- | --- | --- |
| Right | Volume | Slide up / down |
| Left | Screen brightness | Slide up / down |
| Bottom | Seek in the current song or video | Slide left / right |
| Top | Five buttons: all windows, screenshot, dark/light mode, keyboard light, mute | Double-tap |

Everything can be changed:

- **Slides:** volume, brightness, keyboard light, microphone level, seek, previous/next track, app switching, or off.
- **Buttons:** up to six each on the top and bottom edges. Mute, mic mute, play/pause, previous, next, all windows, the current app's windows, show desktop, screenshot, dark mode, keyboard light, lock, sleep display. You can also **open any app**, **open a website** or **run a Shortcut**.
- **Click to change, drag to move.** Click a button or edge to give it a new job; drag it to rearrange.
- **Modifier key (optional):** have the edges respond only while you hold `fn`, `⌥ option`, or either.
- **Feel:** slide speed, haptic strength, fine adjustment (hold `⇧⌥`), on-screen level indicator.
- **Avoiding accidents:** adjustable edge width, limit where side slides may start, pause in chosen apps. A slide counts only if it *starts* inside the edge, uses one finger and follows the edge.

| Click to assign | Drag to rearrange |
| --- | --- |
| ![Assigning an action](docs/assign.png) | ![Dragging a button](docs/drag.png) |

## Requirements

- A Mac with Apple silicon and a built-in trackpad
- macOS 14 or later

It has only been tested on **one machine: a MacBook Air M2 running macOS 27.3**. If you try it on something else, please [open an issue](https://github.com/SedatTurk/kiyi/issues) and say how it went.

## Install

### Download

1. Get `Kiyi.zip` from the [latest release](https://github.com/SedatTurk/kiyi/releases/latest) and unzip it.
2. Move **Kıyı** to your Applications folder and open it.
3. macOS will block it the first time, because the app is **not notarized by Apple** (that needs a paid developer certificate). If you are happy to trust it, go to **System Settings → Privacy & Security**, scroll down and choose **Open Anyway**.

If you would rather not bypass that warning, read the source and build it yourself:

### Build from source

Needs Xcode or its Command Line Tools.

```sh
git clone https://github.com/SedatTurk/kiyi.git
cd kiyi
./kur.sh
```

`kur.sh` builds the app and installs it to `/Applications/Kıyı.app`, replacing any copy already there. Use `./kur.sh --kurma` to build without installing.

### Uninstall

Turn off "Mac açılınca başlat" (start at login) if you enabled it, quit Kıyı from its menu bar icon and move it to the Trash. To remove its settings too: `defaults delete com.sedat.kenar`

## Privacy

- No Accessibility permission or any other system permission is requested by the app.
- No network code, analytics or accounts. A website button simply hands its address to your browser.
- Settings stay in the app's preferences on your Mac.

## Interface glossary

| Turkish | English |
| --- | --- |
| Touchpad / Ayarlar | Trackpad / Settings |
| Düğmeler / Kaydırma | Buttons / Slide |
| Düğme ekle | Add button |
| Uygulama aç / Site aç / Kestirme çalıştır | Open app / Open website / Run Shortcut |
| Ses / Parlaklık / Klavye ışığı | Volume / Brightness / Keyboard light |
| İleri / geri sar · Parça değiştir | Seek · Change track |
| Boş / Kapalı | Empty / Off |
| Her zaman | Always (no modifier key needed) |
| Kaydırma hızı / Titreşim | Slide speed / Haptics |
| Hep ince ayar | Always fine adjustment |
| Kenar genişliği | Edge width |
| Bu uygulamalarda dur | Pause in these apps |
| Mac açılınca başlat | Start at login |
| Bütün ayarları sıfırla | Reset all settings |
| Düzenle… / Çık | Edit… / Quit |

## How it works

Written in Swift and SwiftUI. Finger positions come from Apple's private `MultitouchSupport` framework; brightness, keyboard light and media control also use private frameworks. That is why it needs no permissions, why it cannot be on the App Store, and why **a future macOS update could break it**.

| Path | Contents |
| --- | --- |
| `Sources/KenarCore` | Gesture recognizer: pure logic, no system calls |
| `Sources/Kenar` | The app: trackpad input, actions, interface |
| `Yardimci` | Media helper and the script that draws the icon |
| `Tests` | Recognizer tests, run with `swift test` |

## Known limits

- No external monitor brightness and no Magic Mouse support.
- Buttons fit only on the top and bottom edges, not the sides.
- Intel Macs are not supported by the download and are untested.

## Made with Claude

This app was made with the help of [Claude](https://claude.com/claude-code), Anthropic's AI assistant. The idea, direction and feedback are Sedat's; the code, icon and these documents were written with Claude Code. It is an independent project, not affiliated with or endorsed by Anthropic or Apple.

## Contributing

Bug reports, translations (an English interface would be especially welcome) and pull requests are all appreciated.

## License

[MIT](LICENSE): free to use, change and share. Provided as is, without warranty.
