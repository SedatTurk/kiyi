#!/bin/zsh
# Derler, paketler, imzalar ve /Applications/Kıyı.app olarak kurar.  
# Kullanım: ./kur.sh            derle ve kur
#           ./kur.sh --kurma    yalnız derle (.build/Kıyı.app)
#           ./kur.sh --paket    dağıtım için kişisel kimlik içermeyen imzayla .build/Kiyi.zip üret
set -eo pipefail
cd "$(dirname "$0")"
swift build -c release --product Kenar 2>&1 | grep -E 'error:|warning: unre|Compiling|Build' | tail -20 || true
BIN="$(swift build -c release --show-bin-path)/Kenar"
A=".build/Kıyı.app"; rm -rf "$A"; mkdir -p $A/Contents/{MacOS,Resources} .build/Kenar.iconset
cp "$BIN" $A/Contents/MacOS/Kiyi
strip -S -x $A/Contents/MacOS/Kiyi   # derleyen kişinin klasör yolları pakette kalmasın
clang -fobjc-arc -dynamiclib -arch arm64 -arch arm64e -framework Foundation Yardimci/medya.m -o $A/Contents/Resources/medya.dylib
[[ -f .build/Kenar.icns && .build/Kenar.icns -nt Yardimci/simge.swift ]] || { swift Yardimci/simge.swift .build/Kenar.iconset; iconutil -c icns .build/Kenar.iconset -o .build/Kenar.icns; }
cp .build/Kenar.icns $A/Contents/Resources/
cp -R Diller/*.lproj $A/Contents/Resources/
cat > $A/Contents/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.sedat.kenar</string>
<key>CFBundleName</key><string>Kıyı</string>
<key>CFBundleDisplayName</key><string>Kıyı</string>
<key>CFBundleExecutable</key><string>Kiyi</string>
<key>CFBundleIconFile</key><string>Kenar</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string><string>tr</string></array>
<key>CFBundleShortVersionString</key><string>1.1.0</string>
<key>CFBundleVersion</key><string>2</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
P
# Varsa kendi geliştirici kimliğinle, yoksa ve paketlerken kimliksiz (ad hoc) imzala.
K=""
[[ "$1" == "--paket" ]] || K=$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}')
codesign --force -s "${K:--}" $A/Contents/Resources/medya.dylib
codesign --force -s "${K:--}" $A
[[ "$1" == "--kurma" ]] && exit 0
if [[ "$1" == "--paket" ]]; then
  rm -f .build/Kiyi.zip; ditto -c -k --norsrc --keepParent $A .build/Kiyi.zip
  shasum -a 256 .build/Kiyi.zip; exit 0
fi
pkill -x Kiyi && sleep 0.5 || true
mkdir -p /Applications
rm -rf /Applications/Kıyı.app; cp -R $A /Applications/Kıyı.app
echo "Kuruldu: /Applications/Kıyı.app"
