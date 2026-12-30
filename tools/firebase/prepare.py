"""Hubungkan template Gradle Godot 4.8 dengan plugin login dan pembaruan Petak Rintis."""
from pathlib import Path
import sys
import zipfile

root = Path(__file__).resolve().parents[2]
build = root / "android/build"
version = "4.8.stable"
if not build.exists():
    default = Path.home() / "Library/Application Support/Godot/export_templates" / version / "android_source.zip"
    with zipfile.ZipFile(sys.argv[1] if len(sys.argv) > 1 else default) as template:
        template.extractall(build)
    (build / "gradlew").chmod(0o755)
    (build.parent / ".build_version").write_text(version + "\n")

if (build.parent / ".build_version").read_text().strip() != version:
    sys.exit("Gunakan template Android Godot " + version)

gradle = build / "build.gradle"
hook = "apply from: '../../tools/firebase/auth.gradle'"
if hook not in gradle.read_text():
    with gradle.open("a") as f:
        f.write("\n" + hook + "\n")

manifest = build / "src/main/AndroidManifest.xml"
text = manifest.read_text()
for plugin in ("PetakAuth", "PetakUpdate"):
    metadata = f'<meta-data android:name="org.godotengine.plugin.v2.{plugin}" android:value="com.gintekno.petakrintis.{plugin}" />'
    if metadata not in text:
        if text.count("</application>") != 1:
            sys.exit("Manifest template Android tidak dikenali")
        text = text.replace("</application>", "    " + metadata + "\n    </application>")
manifest.write_text(text)
