import os
import re
import shutil
import subprocess
import time
import xml.etree.ElementTree as ET

ADB = r"D:\Program Files\Netease\MuMuPlayer\nx_device\15.0\shell\adb.exe"
SERIAL = "127.0.0.1:16384"
OUT_DIR = r"f:\Moneyku\docs\screenshots\mumu_clean"


def adb(*args):
    return subprocess.run(
        [ADB, "-s", SERIAL] + list(args),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def connect():
    subprocess.run([ADB, "connect", SERIAL], capture_output=True)


def tap(x, y, wait=1.5):
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(wait)


def swipe(x1, y1, x2, y2, ms=350, wait=1.2):
    adb("shell", "input", "swipe", str(x1), str(y1), str(x2), str(y2), str(ms))
    time.sleep(wait)


def ensure_savvr_alive():
    res = adb("shell", "dumpsys", "window")
    if "SameTaskWebApkActivity" not in res.stdout:
        adb("shell", "am", "force-stop", "com.unscroll.unscroll")
        adb(
            "shell", "am", "start",
            "-a", "android.intent.action.MAIN",
            "-c", "android.intent.category.LAUNCHER",
            "-n", "org.chromium.webapk.a03b113c25f368c80_v2/org.chromium.webapk.shell_apk.h2o.H2OOpaqueMainActivity",
        )
        time.sleep(4.0)


def dismiss_translate_if_visible():
    # Quick single check without hanging if Chrome banner is up
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    xml_path = os.path.join(OUT_DIR, "_tmp.xml")
    adb("pull", "/sdcard/ui.xml", xml_path)
    if not os.path.exists(xml_path):
        return
    try:
        txt = open(xml_path, encoding="utf-8", errors="ignore").read()
    except OSError:
        return
    if "Translate page?" in txt or "Page translated" in txt:
        # Swipe Chrome Translate floating banner right to dismiss cleanly
        if "Page translated" in txt:
            tap(845, 324, 1.0)
        swipe(300, 324, 1050, 324, 150, 1.0)


def cap(name):
    ensure_savvr_alive()
    dismiss_translate_if_visible()
    path = os.path.join(OUT_DIR, name)
    adb("shell", "screencap", "-p", "/sdcard/screen.png")
    adb("pull", "/sdcard/screen.png", path)
    print(f"Captured {name}")


def relaunch_fresh():
    adb("shell", "am", "force-stop", "com.unscroll.unscroll")
    adb("shell", "am", "force-stop", "com.android.chrome")
    time.sleep(0.5)
    adb(
        "shell", "am", "start",
        "-a", "android.intent.action.MAIN",
        "-c", "android.intent.category.LAUNCHER",
        "-n", "org.chromium.webapk.a03b113c25f368c80_v2/org.chromium.webapk.shell_apk.h2o.H2OOpaqueMainActivity",
    )
    time.sleep(5.0)
    # Wait up to 6s if Translate banner is present (auto-hides or swipe it)
    for _ in range(3):
        dismiss_translate_if_visible()


def go_home_clean():
    ensure_savvr_alive()
    # Try Beranda dock tab
    tap(180, 1773, 1.2)


def main():
    connect()
    if os.path.exists(OUT_DIR):
        shutil.rmtree(OUT_DIR)
    os.makedirs(OUT_DIR, exist_ok=True)

    relaunch_fresh()

    # 1. Home top & 2. Carousel & 3. Rincian Saldo & 4. Sheet scrolled
    cap("01_home_top.png")
    swipe(780, 1380, 120, 1380, 350, 1.0)
    cap("02_home_carousel.png")
    swipe(120, 1380, 780, 1380, 350, 1.0)

    tap(283, 825, 1.5)  # Rincian saldo tercatat
    cap("03_rincian_saldo.png")
    tap(965, 175, 1.2)  # Close modal X (Wait: X in Rincian modal is at 965,175 or 965,620? Let's tap upper-right X on modal `[850..1020, 120..260]`: in our earlier 04_catat_keluar showing Rincian saldo, X was around (965, 175))

    swipe(540, 1600, 540, 450, 400, 1.2)
    cap("04_home_sheet_scrolled.png")
    swipe(540, 500, 540, 1650, 400, 1.2)

    # 5. + Catat transaction drawer (NumPad view + scrolled view + Transfer view)
    tap(232, 1041, 1.8)
    cap("05_catat_transaksi.png")
    tap(900, 1460, 0.8)  # Tap ÷ × math keypad
    cap("06_catat_math.png")
    tap(102, 156, 1.2)  # Close X

    tap(634, 1041, 1.8)  # Transfer
    cap("07_transfer.png")
    tap(102, 156, 1.2)  # Close X

    # 8. Savvy AI, 9. Streak, 10. Notifikasi
    tap(816, 136, 1.8)
    cap("08_savvy_ai.png")
    tap(102, 140, 1.2)  # Back arrow

    tap(580, 136, 1.8)
    cap("09_streak.png")
    tap(102, 140, 1.2)  # Back arrow

    tap(960, 136, 1.6)
    cap("10_notifikasi.png")
    tap(960, 620, 1.2)  # Close Notifikasi sheet X

    # 11. Dompet + 12. Tambah Dompet
    tap(396, 1773, 1.8)
    cap("11_dompet.png")
    tap(870, 136, 1.5)  # + Tambah button
    cap("12_dompet_tambah.png")
    tap(960, 175, 1.2)  # Close X

    # 13-17. Laporan + all 5 subtabs (x coords along top tab bar y=290)
    tap(756, 1773, 1.8)
    cap("13_laporan_ringkasan.png")
    for fname, tx in [
        ("14_laporan_kategori.png", 390),
        ("15_laporan_tren.png", 570),
        ("16_laporan_anggaran.png", 760),
        ("17_laporan_kalender.png", 950),
    ]:
        tap(tx, 290, 1.5)
        cap(fname)

    # 18. Jelajah sheet + Mode Switcher + Bisnis + Couple + Profil
    tap(936, 1773, 1.6)
    cap("18_jelajah.png")

    tap(852, 745, 1.5)  # Ganti mode
    cap("19_mode_switcher.png")
    tap(540, 1500, 1.8)  # Bisnis
    cap("20_bisnis_setup.png")
    tap(102, 150, 1.4)  # Back/Close

    tap(936, 1773, 1.6)  # Reopen Jelajah
    tap(852, 745, 1.5)  # Ganti mode
    tap(540, 1730, 1.8)  # Couple
    cap("21_couple_setup.png")
    tap(95, 140, 1.4)  # Close X

    tap(936, 1773, 1.6)  # Reopen Jelajah
    tap(540, 520, 1.8)  # Profil (Fathir Ramadhan)
    cap("22_profil.png")
    tap(102, 140, 1.4)  # Back

    # 23-32. Every feature in Jelajah using exact bounds
    jelajah_cards = [
        ("23_target.png", 294, 1026),
        ("24_hutang_piutang.png", 786, 1026),
        ("25_patungan.png", 294, 1212),
        ("26_rutin_cicilan.png", 786, 1212),
        ("27_aset.png", 294, 1398),
        ("28_pengaturan.png", 294, 1674),
        ("30_langganan_pro.png", 786, 1674),
        ("31_referral.png", 294, 1850),
        ("32_bantuan.png", 786, 1850),
    ]
    for fname, cx, cy in jelajah_cards:
        tap(936, 1773, 1.5)  # Open Jelajah
        tap(cx, cy, 2.0)
        cap(fname)
        if fname == "28_pengaturan.png":
            swipe(540, 1500, 540, 500, 400, 1.0)
            cap("29_pengaturan_scrolled.png")
        tap(102, 140, 1.4)  # Back arrow at top-left

    # Clean up temporary xml files
    for tmp in ["_tmp.xml", "_jelajah_ui.xml", "_tmp_ui.xml", "_check_ui.xml", "_translate_menu.xml", "ui_catat.xml"]:
        tp = os.path.join(OUT_DIR, tmp)
        if os.path.exists(tp):
            os.remove(tp)
    print("COMPLETE CLEAN CAPTURE DONE!")


if __name__ == "__main__":
    main()
