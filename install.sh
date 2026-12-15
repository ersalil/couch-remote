#!/bin/sh
# Couch Remote installer — https://github.com/ersalil/couch-remote
#   curl -fsSL .../install.sh | sh            run the Terminal version (nothing installed)
#   curl -fsSL .../install.sh | sh -s -- app  install the menu bar app into Applications
set -e
if [ "$(uname)" != "Darwin" ]; then echo "Couch Remote runs on macOS only."; exit 1; fi

REPO="https://github.com/ersalil/couch-remote/releases/latest/download"
DIR="$HOME/Library/Application Support/CouchRemote"
mkdir -p "$DIR"

fetch() { # file -> verified copy at $DIR/$1
  curl -fsSL "$REPO/$1" -o "$DIR/$1.tmp"
  EXPECTED=$(curl -fsSL "$REPO/$1.sha256" | awk '{print $1}')
  ACTUAL=$(shasum -a 256 "$DIR/$1.tmp" | awk '{print $1}')
  if [ "$EXPECTED" != "$ACTUAL" ]; then rm -f "$DIR/$1.tmp"; echo "❌ Download check failed. Please try again."; exit 1; fi
  mv "$DIR/$1.tmp" "$DIR/$1"
}

if [ "$1" = "app" ]; then
  echo "⬇️  Downloading Couch Remote app…"
  fetch CouchRemote.zip
  DEST="/Applications"; [ -w "$DEST" ] || DEST="$HOME/Applications"; mkdir -p "$DEST"
  pkill -x CouchRemote 2>/dev/null || true
  rm -rf "$DEST/Couch Remote.app"
  ditto -x -k "$DIR/CouchRemote.zip" "$DEST"
  rm -f "$DIR/CouchRemote.zip"
  echo "✅ Installed in $DEST. Look for the sofa icon in your menu bar."
  open "$DEST/Couch Remote.app"
  exit 0
fi

echo "⬇️  Downloading Couch Remote…"
fetch couch
chmod +x "$DIR/couch"
echo "✅ Ready. (Next time, run the same command again — it always gets the latest version.)"
exec "$DIR/couch" < /dev/tty
