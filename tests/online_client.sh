#!/bin/sh
# Dua pemain online dan satu bot sampai selesai: tests/online_client.sh ws://localhost:8787
set -e
cd "$(dirname "$0")/.."
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
play() { XDG_DATA_HOME="$dir/$1" timeout 280 godot --headless --path . -s tests/online_client.gd -- "$2" "$dir/kode" "$1"; }
play buat "${1:-ws://localhost:8787}" & host=$!
play gabung "${1:-ws://localhost:8787}"
wait $host
