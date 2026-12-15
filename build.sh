#!/bin/bash
# Builds a universal (Apple silicon + Intel) binary: ./couch
set -e
cd "$(dirname "$0")"
mkdir -p dist
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target $arch-apple-macos12 Sources/*.swift -o dist/couch-$arch
done
lipo -create dist/couch-arm64 dist/couch-x86_64 -output dist/couch
codesign -s - -f dist/couch
rm dist/couch-arm64 dist/couch-x86_64
ls -lh dist/couch
