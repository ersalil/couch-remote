#!/bin/sh
# Couch Remote installer — https://github.com/ersalil/couch-remote
# Downloads one small program, checks it, and runs it. Nothing else is installed.
set -e
if [ "$(uname)" != "Darwin" ]; then echo "Couch Remote runs on macOS only."; exit 1; fi

REPO="https://github.com/ersalil/couch-remote/releases/latest/download"
DIR="$HOME/Library/Application Support/CouchRemote"
BIN="$DIR/couch"
mkdir -p "$DIR"

echo "⬇️  Downloading Couch Remote…"
curl -fsSL "$REPO/couch" -o "$BIN.tmp"
EXPECTED=$(curl -fsSL "$REPO/couch.sha256" | awk '{print $1}')
ACTUAL=$(shasum -a 256 "$BIN.tmp" | awk '{print $1}')
if [ "$EXPECTED" != "$ACTUAL" ]; then
  rm -f "$BIN.tmp"; echo "❌ Download check failed. Please try again."; exit 1
fi
chmod +x "$BIN.tmp"
mv "$BIN.tmp" "$BIN"
echo "✅ Ready. (Next time, run the same command again — it always gets the latest version.)"
exec "$BIN" < /dev/tty
