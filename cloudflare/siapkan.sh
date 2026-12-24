#!/bin/sh
# Menyiapkan build/cloudflare dari hasil ekspor Web di build/web.
set -e
cd "$(dirname "$0")/.."
rm -rf build/cloudflare
cp -r build/web build/cloudflare
cp web/firebase-auth.js build/cloudflare/
gzip -9 -n build/cloudflare/index.wasm
# Berkas .import buatan Godot tidak ikut diunggah.
rm -f build/cloudflare/*.import
