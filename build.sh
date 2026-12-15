#!/bin/bash
# Builds everything into dist/:
#   couch                 Terminal tool (universal)
#   Couch Remote.app      menu bar app (universal)
#   CouchRemote.dmg       drag-to-Applications installer
#   CouchRemote.zip       zipped app (used by the Terminal app installer)
set -e
cd "$(dirname "$0")"
# Sign with the project's permanent key when this Mac has it (keeps macOS permissions across updates);
# anyone else building from source gets a basic ad-hoc signature.
SIGN_ID=$(security find-identity -p codesigning 2>/dev/null | awk '/"Couch Remote Code Signing"/{print $2; exit}')
SIGN_ID=${SIGN_ID:--}
[ "$SIGN_ID" = "-" ] && echo "note: signing ad-hoc (no Couch Remote key on this Mac)"
VERSION=$(sed -n 's/^let VERSION = "\(.*\)"/\1/p' Sources/Core.swift)
rm -rf dist && mkdir -p dist/tmp

build() { # name, entry
  for arch in arm64 x86_64; do
    swiftc -O -swift-version 5 -target $arch-apple-macos12 Sources/*.swift "$2" -o dist/tmp/$1-$arch
  done
  lipo -create dist/tmp/$1-arm64 dist/tmp/$1-x86_64 -output dist/tmp/$1
}

# 1. Terminal tool
build couch Sources/CLI/main.swift
cp dist/tmp/couch dist/couch
codesign -s "$SIGN_ID" -f -i io.github.ersalil.couchremote.cli dist/couch 2>/dev/null

# 2. App bundle
build CouchRemote Sources/App/main.swift
APP="dist/Couch Remote.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp dist/tmp/CouchRemote "$APP/Contents/MacOS/CouchRemote"
ICONSET=dist/tmp/AppIcon.iconset; mkdir -p $ICONSET
for s in 16 32 128 256 512; do
  sips -z $s $s assets/icon-1024.png --out $ICONSET/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) assets/icon-1024.png --out $ICONSET/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $ICONSET -o "$APP/Contents/Resources/AppIcon.icns"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Couch Remote</string>
  <key>CFBundleDisplayName</key><string>Couch Remote</string>
  <key>CFBundleIdentifier</key><string>io.github.ersalil.couchremote</string>
  <key>CFBundleExecutable</key><string>CouchRemote</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>MIT licensed · github.com/ersalil/couch-remote</string>
  <key>NSLocalNetworkUsageDescription</key><string>Couch Remote lets your phone on the same Wi-Fi control this Mac.</string>
</dict></plist>
PLIST
codesign -s "$SIGN_ID" -f --deep "$APP" 2>/dev/null
codesign -dr - "$APP" 2>&1 | grep -q "certificate root" && echo "signed with Couch Remote key" || true

# 3. DMG (app + Applications shortcut) and zip
STAGE=dist/tmp/dmg; mkdir -p $STAGE
cp -R "$APP" $STAGE/; ln -s /Applications $STAGE/Applications
hdiutil create -volname "Couch Remote" -srcfolder $STAGE -ov -format UDZO dist/CouchRemote.dmg >/dev/null
(cd dist && ditto -c -k --keepParent "Couch Remote.app" CouchRemote.zip)

# 4. checksums
(cd dist && shasum -a 256 couch > couch.sha256 && shasum -a 256 CouchRemote.zip > CouchRemote.zip.sha256)
rm -rf dist/tmp
echo "Couch Remote $VERSION"; ls -lh dist
