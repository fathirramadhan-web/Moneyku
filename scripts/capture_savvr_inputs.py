import os
import re
import subprocess
import time
import xml.etree.ElementTree as ET

ADB = r"D:\Program Files\Netease\MuMuPlayer\nx_device\15.0\shell\adb.exe"
SERIAL = "127.0.0.1:16384"
OUT = r"f:\Moneyku\docs\screenshots\mumu_inputs"
os.makedirs(OUT, exist_ok=True)


def adb(*args):
    return subprocess.run(
        [ADB, "-s", SERIAL] + list(args),
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )


def connect():
    subprocess.run([ADB, "connect", SERIAL], capture_output=True)


def tap(x, y, wait=1.5):
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(wait)


def swipe(x1, y1, x2, y2, ms=350, wait=1.0):
    adb("shell", "input", "swipe", str(x1), str(y1), str(x2), str(y2), str(ms))
    time.sleep(wait)


def type_text(s):
    safe = s.replace(" ", "%s")
    adb("shell", "input", "text", safe)
    time.sleep(0.6)


def close_kb():
    # Keycode 111 (ESC) closes soft keyboard cleanly without exiting web modal
    adb("shell", "input", "keyevent", "111")
    time.sleep(0.4)


def cap(name):
    p = os.path.join(OUT, name)
    adb("shell", "screencap", "-p", "/sdcard/s.png")
    adb("pull", "/sdcard/s.png", p)
    print("Captured", name)


def dump_nodes():
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    xp = os.path.join(OUT, "_ui.xml")
    adb("pull", "/sdcard/ui.xml", xp)
    if not os.path.exists(xp):
        return []
    tree = ET.parse(xp)
    res = []
    for n in tree.iter("node"):
        m = re.findall(r"\d+", n.attrib.get("bounds", ""))
        x1, y1, x2, y2 = map(int, m) if len(m) == 4 else (0, 0, 0, 0)
        res.append({
            "text": n.attrib.get("text", ""),
            "desc": n.attrib.get("content-desc", ""),
            "cls": n.attrib.get("class", "").split(".")[-1],
            "clk": n.attrib.get("clickable", "") == "true",
            "x1": x1, "y1": y1, "x2": x2, "y2": y2,
            "cx": (x1 + x2) // 2, "cy": (y1 + y2) // 2,
        })
    return res


def find_node(nodes, *queries, cls=None, min_y=0, max_y=1920):
    for q in queries:
        ql = q.lower()
        matches = []
        for n in nodes:
            if n["x2"] <= 0 or n["cy"] < min_y or n["cy"] > max_y:
                continue
            if cls and n["cls"] != cls:
                continue
            txt = (n["text"] + " " + n["desc"]).lower()
            if ql in txt:
                matches.append(n)
        clk = [m for m in matches if m["clk"]]
        if clk:
            return clk[0]
        if matches:
            return matches[0]
    return None


def relaunch_clean():
    adb("shell", "am", "force-stop", "com.android.documentsui")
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
    swipe(300, 320, 1050, 320, 150, 1.0)


def main():
    connect()
    relaunch_clean()

    # 1. Dompet -> + Tambah -> BCA -> scroll down to Saldo Awal -> fill 2500000 -> Simpan dompet
    tap(396, 1773, 1.8)  # Dompet dock
    tap(870, 136, 1.8)   # + Tambah
    tap(540, 940, 1.8)   # BCA
    swipe(540, 1500, 540, 600, 400, 1.2)
    nodes = dump_nodes()
    edits = [n for n in nodes if n["cls"] == "EditText" and n["x2"] > 0]
    print("Dompet2 edits:", [(e["text"], e["cy"]) for e in edits])
    if edits:
        tap(edits[-1]["cx"], edits[-1]["cy"], 0.8)
        type_text("2500000")
        close_kb()
    cap("02_tambah_dompet_filled.png")
    tap(540, 1790, 2.0)  # Simpan dompet
    cap("03_dompet_populated.png")

    # 2. + Catat Keluar -> 50000, "Kopi Susu", Makanan -> Simpan
    tap(576, 1773, 1.8)
    tap(410, 1420, 0.4)  # 5
    tap(410, 1790, 0.4)  # 0
    tap(640, 1790, 0.4)  # 000
    tap(450, 910, 0.8)   # Deskripsi
    type_text("Kopi Susu")
    close_kb()
    tap(200, 1085, 0.6)  # Makanan
    cap("04_catat_keluar_filled.png")
    tap(890, 1680, 2.0)  # Simpan

    # 3. + Catat Masuk -> 3500000, "Bonus", Gaji -> Simpan
    tap(576, 1773, 1.8)
    tap(640, 310, 0.8)   # Masuk
    tap(640, 1260, 0.4)  # 3
    tap(410, 1420, 0.4)  # 5
    tap(410, 1790, 0.4)  # 0
    tap(640, 1790, 0.4)  # 000
    tap(450, 910, 0.8)
    type_text("Bonus")
    close_kb()
    tap(200, 1085, 0.6)  # Gaji
    cap("05_catat_masuk_filled.png")
    tap(890, 1680, 2.0)  # Simpan

    # 4. Catat '...' Banyak transaksi? Tulis satu kalimat
    tap(576, 1773, 1.8)
    tap(890, 310, 1.0)
    tap(540, 480, 1.5)
    cap("06_catat_batch_kalimat.png")
    tap(102, 156, 1.2)
    tap(102, 156, 1.2)

    # 5. Transfer from Home (now we have 2 wallets!)
    tap(180, 1773, 1.8)  # Beranda
    tap(634, 1041, 2.0)  # Transfer pill
    cap("07_transfer_modal.png")
    # Enter 100000 on Transfer if numpad/form shows, screenshot & close
    tap(200, 1260, 0.4)  # 1
    tap(410, 1790, 0.4)  # 0
    tap(410, 1790, 0.4)  # 0
    tap(640, 1790, 0.4)  # 000
    cap("08_transfer_filled.png")
    tap(890, 1680, 2.0)  # Try Simpan transfer if same numpad, else close
    tap(102, 156, 1.2)

    # 6. Populated Home & Dompet
    tap(180, 1773, 1.8)
    cap("09_home_populated.png")
    swipe(540, 1550, 540, 500, 400, 1.2)
    cap("10_home_transaksi_populated.png")

    # 7. Populated Laporan (Ringkasan, Kategori donut, Tren, Anggaran add modal)
    tap(756, 1773, 1.8)
    cap("11_laporan_ringkasan_populated.png")
    tap(390, 290, 1.5)
    cap("12_laporan_kategori_populated.png")
    tap(570, 290, 1.5)
    cap("13_laporan_tren_populated.png")
    tap(760, 290, 1.5)  # Anggaran
    # Tap '+' add budget button in Anggaran (around x=755, y=1090)
    anodes = dump_nodes()
    print("Anggaran nodes sample:", [(n["text"], n["desc"], n["cx"], n["cy"]) for n in anodes if n["clk"]])
    plus = find_node(anodes, "Tambah", "Anggaran", min_y=900, max_y=1300)
    if plus:
        tap(plus["cx"], plus["cy"], 1.5)
    else:
        tap(755, 1090, 1.5)
    cap("14_anggaran_add_modal.png")


if __name__ == "__main__":
    main()
