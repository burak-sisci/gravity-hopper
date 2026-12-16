"""Soğuk açılışta beyaz kare ölçümü (M6-06, ADR-115).

Her turda oyun kapatılır (`am force-stop`) ve yeniden başlatılır (`am start -W`; sistem açılış
ekranının zemini çizilir, kabuktan başlatmada ikon görünmeyebilir: Redmi'deki HyperOS
`--splashscreen-icon` seçeneğini yardımda listeleyip tanımıyor). Açılış boyunca ekran `screenrecord --output-format=frames`
ile 270 × 600 ham RGB olarak borudan okunur (tools/phone_frames.py ile aynı biçim). Her kare
yalnızca sayıya çevrilir: neredeyse beyaz piksel payı, oyun zemini (#050A1A) payı ve başlatıcı
karesine benzerlik. **Hiçbir kare diske yazılmaz:** arada kısa süre ana ekran görünür, kullanıcının
ekranı saklanmaz. Telefona dokunmaz; kayıt yalnızca oyun ön plandayken ve kilit ekranı yokken başlar.

Beyaz kare: açılış başladıktan sonra, başlatıcı karesinden farklı olan ve piksellerinin
≥ %50'si neredeyse beyaz (en küçük kanal ≥ 217, yani 0,85) olan kare. Süreler karelerin
bilgisayara varış zamanından: ilk beyaz kareden beyazdan sonraki ilk kareye (beyaz evre) ve
`am start`'tan ilk oyun zemini karesine. screenrecord yalnızca ekran değişince kare verir ve boru
düzensiz akar; süreler yaklaşıktır. Tur geçersiz: kare yok, başlatıcı çok açık ya da oyun
açılmadı (`TotalTime` yok ya da hiç zemin karesi yok).

Kullanım:
  python tools/phone_launch.py [--runs 5] [--serial emulator-5556]   → 0 beyaz kare yok, 1 var, 2 ölçüm geçersiz
  python tools/phone_launch.py --self-test  → sınıflandırmanın kendi denemesi
"""

import argparse
import os
import struct
import subprocess
import sys
import threading
import time

SERIAL = "ecde8b60"
PACKAGE = "com.besstudio.gravityhopper"
ACTIVITY = PACKAGE + "/com.godot.game.GodotAppLauncher"
SIZE = (270, 600)
HEADER = struct.Struct("<IIII")
# Örnekleme adımı (piksel): 90 × 200 = 18 000 örnek / kare.
STEP = 3
# Neredeyse beyaz: en küçük kanal ≥ 217 (0,85). Beyaz kare: bu piksellerin payı ≥ 0,5.
WHITE_MIN = 217
WHITE_FRAME = 0.5
# Oyun zemini #050A1A (default_clear_color, boot_splash/bg_color, splash_screen/background_color) ve menü zemini
# #03050D: kanal başına ≤ 16 uzaklık. Zemin karesi: payı ≥ 0,6.
NAVY = (5, 10, 26)
NAVY_TOL = 16
NAVY_FRAME = 0.6
# Başlatıcı karesine benzerlik: örnek parlaklıklarının ortalama mutlak farkı (0–255) ≤ 6.
SAME_AS_LAUNCHER = 6.0
# Süreler (sn): kapatma sonrası başlatıcının durulması, açılıştan sonra kayıt süresi.
SETTLE = 2.0
AFTER_LAUNCH = 6.0


def adb_path() -> str:
    return os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk", "platform-tools",
                        "adb.exe")


def adb(*args: str) -> str:
    return subprocess.run([adb_path(), "-s", SERIAL, *args], capture_output=True, text=True,
                          encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL).stdout


def game_in_front() -> bool:
    windows = adb("shell", "dumpsys", "window")
    focus = [line for line in windows.splitlines() if "mCurrentFocus" in line]
    return bool(focus) and PACKAGE in focus[0] and "isKeyguardShowing=true" not in windows


def frame_stats(record: bytes) -> dict:
    """Kareyi sayılara çevirir: beyaz payı, zemin payı, örnek parlaklıkları (bellekte kalır)."""
    width, height, stride, _bpp = HEADER.unpack_from(record)
    pixels = memoryview(record)[HEADER.size:]
    white = navy = total = 0
    luma = []
    for y in range(0, height, STEP):
        row = y * stride
        for x in range(0, width, STEP):
            i = row + x * 3
            r, g, b = pixels[i], pixels[i + 1], pixels[i + 2]
            total += 1
            if min(r, g, b) >= WHITE_MIN:
                white += 1
            if abs(r - NAVY[0]) <= NAVY_TOL and abs(g - NAVY[1]) <= NAVY_TOL \
                    and abs(b - NAVY[2]) <= NAVY_TOL:
                navy += 1
            luma.append((r * 2126 + g * 7152 + b * 722) // 10000)
    return {"white": white / total, "navy": navy / total, "luma": luma}


def difference(a: list, b: list) -> float:
    return sum(abs(x - y) for x, y in zip(a, b)) / len(a)


def classify(stats: dict, launcher: dict) -> str:
    """L: başlatıcıyla aynı · W: beyaz kare · N: oyun zemini · M: geçiş / içerik."""
    if difference(stats["luma"], launcher["luma"]) <= SAME_AS_LAUNCHER:
        return "L"
    if stats["white"] >= WHITE_FRAME:
        return "W"
    if stats["navy"] >= NAVY_FRAME:
        return "N"
    return "M"


def white_span(times: list, classes: list) -> float:
    """İlk beyaz kareden, son beyazdan sonraki ilk kareye geçen süre (sn); beyaz yoksa 0."""
    marks = [i for i, c in enumerate(classes) if c == "W"]
    if not marks:
        return 0.0
    end = marks[-1] + 1
    stop = times[end] if end < len(times) else times[-1]
    return stop - times[marks[0]]


def runs_text(classes: list) -> str:
    out = []
    for c in classes:
        if out and out[-1][0] == c:
            out[-1][1] += 1
        else:
            out.append([c, 1])
    return " ".join("%s×%d" % (c, n) for c, n in out)


def record_launch() -> dict:
    """Bir soğuk açılış: kayıt → kapat → bekle → başlat → kayıt. Kareler yalnızca bellekte."""
    command = [adb_path(), "-s", SERIAL, "exec-out", "screenrecord", "--output-format=frames",
               "--size", "%dx%d" % SIZE, "--time-limit", str(int(SETTLE + AFTER_LAUNCH + 4)), "-"]
    proc = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    frames = []

    def reader() -> None:
        while True:
            head = proc.stdout.read(4)
            if len(head) < 4:
                return
            (length,) = struct.unpack("<I", head)
            record = proc.stdout.read(length)
            if len(record) < length:
                return
            frames.append((time.time(), record))

    thread = threading.Thread(target=reader, daemon=True)
    thread.start()
    time.sleep(1.0)
    adb("shell", "am", "force-stop", PACKAGE)
    time.sleep(SETTLE)
    t_launch = time.time()
    started = adb("shell", "am", "start", "-W", "-n", ACTIVITY)
    time.sleep(AFTER_LAUNCH)
    proc.kill()
    thread.join(timeout=5)
    total_ms = None
    for line in started.splitlines():
        if line.startswith("TotalTime:"):
            total_ms = int(line.split(":")[1])
    before = [rec for t, rec in frames if t < t_launch]
    after = [rec for t, rec in frames if t >= t_launch]
    times = [t for t, _rec in frames if t >= t_launch]
    result = {"total_ms": total_ms, "frames": len(frames), "after": len(after)}
    if not before or not after:
        result["invalid"] = "kare yok (önce %d, sonra %d)" % (len(before), len(after))
        return result
    launcher = frame_stats(before[-1])
    result["launcher_white"] = launcher["white"]
    if launcher["white"] >= WHITE_FRAME:
        # Ana ekran kendisi çok açıksa beyaz kare başlatıcıdan ayrılamaz.
        result["invalid"] = "başlatıcı karesi çok açık (%.2f)" % launcher["white"]
        return result
    stats = [frame_stats(rec) for rec in after]
    frames.clear()
    classes = [classify(s, launcher) for s in stats]
    result["classes"] = classes
    result["max_white"] = max(s["white"] for s in stats if classify(s, launcher) != "L") \
        if any(c != "L" for c in classes) else 0.0
    result["navy_frames"] = classes.count("N")
    result["white_s"] = white_span(times, classes)
    first_navy = next((times[i] for i, c in enumerate(classes) if c == "N"), None)
    result["navy_s"] = first_navy - t_launch if first_navy is not None else None
    if total_ms is None or first_navy is None:
        result["invalid"] = "oyun açılmadı (TotalTime %s, zemin karesi %d)" % (
            total_ms, result["navy_frames"])
    return result


def self_test() -> int:
    def frame(color: tuple) -> bytes:
        w, h = SIZE
        return HEADER.pack(w, h, w * 3, 3) + bytes(color) * (w * h)

    launcher = frame_stats(frame((90, 120, 160)))
    assert classify(frame_stats(frame((255, 255, 255))), launcher) == "W"
    assert classify(frame_stats(frame((240, 240, 235))), launcher) == "W"
    assert classify(frame_stats(frame((5, 10, 26))), launcher) == "N"
    assert classify(frame_stats(frame((3, 5, 13))), launcher) == "N"
    assert classify(frame_stats(frame((50, 81, 107))), launcher) == "M"
    assert classify(frame_stats(frame((92, 121, 160))), launcher) == "L"
    # Açık gri (en küçük kanal 200) beyaz sayılmaz.
    assert classify(frame_stats(frame((200, 210, 220))), launcher) == "M"
    assert runs_text(["L", "L", "N", "M"]) == "L×2 N×1 M×1"
    assert abs(white_span([0.0, 0.1, 0.3, 0.6, 0.7], ["L", "W", "W", "N", "N"]) - 0.5) < 1e-9
    assert white_span([0.0, 0.1], ["L", "N"]) == 0.0
    print("SELF-TEST TAMAM")
    return 0


def main() -> int:
    global SERIAL
    parser = argparse.ArgumentParser()
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--serial", default=SERIAL, help="adb seri no (varsayılan: Redmi)")
    args = parser.parse_args()
    SERIAL = args.serial
    if args.self_test:
        return self_test()
    # Sunucu borudan bağımsız başlasın (deploy.ps1'deki adb sunucusu tuzağı).
    subprocess.run([adb_path(), "start-server"], stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    try:
        return measure(args.runs)
    except Exception as error:  # adb ya da boru hatası: ölçüm geçersiz (1 "beyaz var" sanılmasın)
        print("ÖLÇÜM GEÇERSİZ: %r" % error)
        return 2


def measure(runs: int) -> int:
    white_runs = 0
    for n in range(1, runs + 1):
        if not game_in_front():
            print("OYUN ÖN PLANDA DEĞİL: tur %d yapılmadı" % n)
            return 2
        r = record_launch()
        if "invalid" in r:
            print("tur %d GEÇERSİZ: %s" % (n, r["invalid"]))
            return 2
        white = r["classes"].count("W")
        white_runs += white > 0
        print("tur %d: açılış %s ms · %d kare · beyaz %d (≈ %.2f sn) · zemin %d (ilki ≈ %.2f sn) · "
              "en yüksek beyaz payı %.3f (başlatıcı %.3f) · %s" % (
                  n, r["total_ms"], r["after"], white, r["white_s"], r["navy_frames"], r["navy_s"],
                  r["max_white"], r["launcher_white"], runs_text(r["classes"])))
        time.sleep(2.0)
    print("SONUÇ: %d/%d turda beyaz kare" % (white_runs, runs))
    return 1 if white_runs else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
