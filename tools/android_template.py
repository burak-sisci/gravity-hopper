"""Godot Android derleme şablonuna (android/build, depoda değil) projenin yamalarını uygular.

Yama: yayın yapısında R8 (minifyEnabled) + koruma kuralları (tools/android/gh-proguard-rules.pro).
Google SDK'larının Java kodunu ayıklar: armeabi-v7a cihaz boyutu 43,96 → 40,42 MB (2026-12-16, ADR-125).
Godot şablonu yeniden kurunca (--install-android-build-template) yama kaybolur; deploy.ps1 her
dışa aktarmadan önce bunu çağırır. İki kez çalışınca değişiklik yapmaz.

Kullanım: python -I tools/android_template.py
"""
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / "android" / "build"
RULES = ROOT / "tools" / "android" / "gh-proguard-rules.pro"
ANCHOR = "        release {\n            // Signing and zip-aligning"
PATCH = (
    "        release {\n"
    "            minifyEnabled true\n"
    "            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'),"
    " 'gh-proguard-rules.pro'\n"
    "            // Signing and zip-aligning"
)


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8")
    gradle = BUILD / "build.gradle"
    if not gradle.exists():
        print("ŞABLON YOK (android/build/build.gradle); önce dışa aktarma şablonu kurar")
        return 0
    shutil.copyfile(RULES, BUILD / RULES.name)
    text = gradle.read_text(encoding="utf-8")
    if "minifyEnabled true" in text:
        print("OK   şablon yaması zaten var (R8)")
        return 0
    if text.count(ANCHOR) != 1:
        print("HATA: build.gradle'da release bloğu bulunamadı (Godot şablonu değişmiş olabilir)")
        return 1
    gradle.write_text(text.replace(ANCHOR, PATCH), encoding="utf-8", newline="\n")
    print("OK   şablona R8 yaması uygulandı")
    return 0


if __name__ == "__main__":
    sys.exit(main())
