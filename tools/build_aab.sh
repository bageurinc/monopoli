#!/bin/sh
# Membangun AAB rilis untuk Play Store, ditandatangani dengan kunci upload.
# Kata sandinya diambil dari Keychain Mac dan tidak pernah ditampilkan.
set -e
cd "$(dirname "$0")/.."
key="$HOME/.android/petak-rintis-upload.p12"
service=com.gintekno.petakrintis.upload
preset=export_presets.cfg

code=$(sed -n 's/^version\/code=//p' $preset)
name=$(sed -n 's/^version\/name="\(.*\)"/\1/p' $preset)
out="build/petak-rintis-$name-$code.aab"
raw=build/belum-ditandatangani.aab

# Diperiksa dulu, sebelum build yang lama.
if [ -e "$out" ]; then
	echo "$out sudah ada. Naikkan version/code di $preset, atau pindahkan berkas itu." >&2
	exit 1
fi
[ -f "$key" ] || { echo "Kunci upload tidak ada: $key" >&2; exit 1; }
security find-generic-password -s $service -a upload > /dev/null 2>&1 || { echo "Kata sandi $service tidak ada di Keychain" >&2; exit 1; }

mkdir -p build
backup=$(mktemp)
cp $preset "$backup"
trap 'cp "$backup" $preset; rm -f "$backup" $raw' EXIT
trap 'exit 1' INT TERM

python3 tools/firebase/prepare.py
# Preset biasa menghasilkan APK; diubah hanya selama build ini.
sed -e '/^gradle_build\/export_format=/d' -e 's/^package\/signed=true/package\/signed=false/' \
	-e 's/^gradle_build\/use_gradle_build=true/&\
gradle_build\/export_format=1/' "$backup" > $preset
rm -f $raw
godot --headless --path . --export-release Android $raw
[ -s $raw ] || { echo "Build gagal, AAB tidak terbentuk" >&2; exit 1; }

KS_PASS=$(security find-generic-password -s $service -a upload -w)
export KS_PASS
jarsigner -keystore "$key" -storetype PKCS12 -storepass:env KS_PASS $raw upload
unset KS_PASS
jarsigner -verify $raw | grep -q "jar verified" || { echo "Tanda tangan tidak sah" >&2; exit 1; }
mv $raw "$out"
echo "Selesai: $out"
keytool -printcert -jarfile "$out" | grep SHA1
