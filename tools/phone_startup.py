"""Soğuk açılışta ilk oynanabilir kareye kadar geçen süre (M6-13).

Her turda oyun kapatılır (`am force-stop`), günlük temizlenir ve oyun yeniden başlatılır
(`am start -W`). Süre telefonun kendi günlüğünden (`logcat -v epoch`) ölçülür; bilgisayarın saati
karışmaz:

- başlangıç: sistemin etkinliği başlattığı satır (ActivityTaskManager `START u0 ... <paket>`);
- bitiş: oyunun Godot günlüğündeki işaret satırı (debug_layer.gd `EVENT ...`).

İşaretler: `app_state_changed state=MENU|RUNNING` (menü ya da ilk açılışta tur; eski ve yeni
yapıda aynı, karşılaştırma bununla yapılır) ve varsa `menu_first_frame` / `run_first_frame`
(ekrana çizilen ilk kare). Yalnızca kendi paketimizin satırları okunur; başka uygulamaların
satırları ayıklanır, başlangıçtan önceki (önceki süreçten kalan) satırlar sayılmaz, hiçbir şey
diske yazılmaz. Telefona dokunmaz; tur yalnızca oyun ön plandayken
ve kilit ekranı yokken başlar.

Kullanım:
  python tools/phone_startup.py [--runs 5] [--wait 12] [--serial emulator-5554]
      → 0 ölçüldü, 2 ölçüm geçersiz (varsayılan cihaz Redmi; emülatörde mutlak süre gerçek
        cihaz sayılmaz, yalnızca iki yapının farkı okunur)
  python tools/phone_startup.py --self-test             → ayrıştırıcının kendi denemesi
"""

import argparse
import os
import statistics
import subprocess
import sys
import time

SERIAL = "ecde8b60"
PACKAGE = "com.besstudio.gravityhopper"
ACTIVITY = PACKAGE + "/com.godot.game.GodotAppLauncher"
# Kapatmadan sonra başlatıcının durulma süresi (sn).
SETTLE = 2.0
_serial = SERIAL
STATE_MARKER = "EVENT app_state_changed state="
FRAME_MARKERS = ("EVENT menu_first_frame", "EVENT run_first_frame")


def adb_path() -> str:
    return os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk", "platform-tools",
                        "adb.exe")


def adb(*args: str) -> str:
    return subprocess.run([adb_path(), "-s", _serial, *args], capture_output=True, text=True,
                          encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL).stdout


def game_in_front() -> bool:
    windows = adb("shell", "dumpsys", "window")
    focus = [line for line in windows.splitlines() if "mCurrentFocus" in line]
    return bool(focus) and PACKAGE in focus[0] and "isKeyguardShowing=true" not in windows


def parse(log: str) -> dict:
    """Günlükten zamanlar (sn, telefon saati). Başka paketlerin satırları atılır."""
    out = {"start": None, "state": None, "state_name": None, "frame": None, "intro_skipped": None}
    for line in log.splitlines():
        parts = line.split(None, 1)
        if len(parts) < 2:
            continue
        try:
            stamp = float(parts[0])
        except ValueError:
            continue
        text = parts[1]
        if "ActivityTaskManager" in text and "START u0" in text:
            if PACKAGE in text and out["start"] is None:
                out["start"] = stamp
            continue
        # Önceki süreçten kalan satırlar (logcat -c hemen boşaltmayabilir) sayılmaz.
        if out["start"] is None or stamp < out["start"]:
            continue
        if out["state"] is None and STATE_MARKER in text:
            name = text.split(STATE_MARKER, 1)[1].split()[0]
            if name in ("MENU", "RUNNING"):
                out["state"] = stamp
                out["state_name"] = name
        if out["frame"] is None and any(m in text for m in FRAME_MARKERS):
            out["frame"] = stamp
        if "EVENT studio_intro_finished" in text and out["intro_skipped"] is None:
            out["intro_skipped"] = "skipped=true" in text
    return out


def one_launch(wait: float) -> dict:
    adb("shell", "am", "force-stop", PACKAGE)
    time.sleep(SETTLE)
    adb("logcat", "-c")
    adb("shell", "am", "start", "-W", "-n", ACTIVITY)
    deadline = time.time() + wait
    result = parse("")
    while time.time() < deadline:
        time.sleep(0.5)
        result = parse(adb("logcat", "-d", "-v", "epoch", "-s", "ActivityTaskManager:I",
                           "godot:I"))
        if result["start"] is not None and result["state"] is not None and (
                result["frame"] is not None or time.time() > deadline - 1.0):
            break
    return result


def measure(runs: int, wait: float) -> int:
    states = []
    frames = []
    for n in range(1, runs + 1):
        if not game_in_front():
            print("OYUN ÖN PLANDA DEĞİL: tur %d yapılmadı" % n)
            return 2
        r = one_launch(wait)
        if r["start"] is None or r["state"] is None:
            print("tur %d GEÇERSİZ: başlangıç %s, işaret %s" % (n, r["start"], r["state"]))
            return 2
        state_s = r["state"] - r["start"]
        states.append(state_s)
        text = "tur %d: %s durumuna %.3f sn" % (n, r["state_name"], state_s)
        if r["frame"] is not None:
            frames.append(r["frame"] - r["start"])
            text += " · ilk kare %.3f sn" % frames[-1]
        if r["intro_skipped"] is not None:
            text += " · giriş geçildi=%s" % r["intro_skipped"]
        print(text)
        time.sleep(1.0)
    print("ORTANCA: durum %.3f sn (%s)" % (statistics.median(states),
                                         ", ".join("%.3f" % s for s in states)))
    if frames:
        print("ORTANCA: ilk kare %.3f sn (%d tur)" % (statistics.median(frames), len(frames)))
    return 0


def self_test() -> int:
    log = "\n".join([
        "999.000  8  8 I godot   : EVENT app_state_changed state=RUNNING t=5000",
        "1000.000  1  1 I ActivityTaskManager: START u0 {cmp=com.other.app/.Main} from uid 1",
        "1000.100  1  1 I ActivityTaskManager: START u0 {cmp=%s} from uid 2000" % ACTIVITY,
        "1001.000  9  9 I godot   : EVENT app_state_changed state=BOOT t=10",
        "1002.500  9  9 I godot   : EVENT studio_intro_finished skipped=false t=900",
        "1002.600  9  9 I godot   : EVENT app_state_changed state=MENU t=1000",
        "1002.620  9  9 I godot   : EVENT menu_first_frame t=1020",
    ])
    r = parse(log)
    ok = (abs(r["start"] - 1000.1) < 1e-6 and abs(r["state"] - 1002.6) < 1e-6
          and r["state_name"] == "MENU" and abs(r["frame"] - 1002.62) < 1e-6
          and r["intro_skipped"] is False)
    print("öz deneme: %s %s" % ("TAMAM" if ok else "HATA", r))
    return 0 if ok else 1


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--runs", type=int, default=5)
    parser.add_argument("--wait", type=float, default=12.0)
    parser.add_argument("--serial", default=SERIAL)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    global _serial
    _serial = args.serial
    if args.self_test:
        return self_test()
    subprocess.run([adb_path(), "start-server"], stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    try:
        return measure(args.runs, args.wait)
    except Exception as error:
        print("ÖLÇÜM GEÇERSİZ: %r" % error)
        return 2


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
