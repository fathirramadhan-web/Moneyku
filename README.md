<p align="center">
  <img src="assets/icon/moneyku_icon.png" width="84" alt="Moneyku Logo" />
</p>

<h1 align="center">Moneyku</h1>

<p align="center">
  Aplikasi pencatat keuangan offline-first lintas platform untuk mode <strong>Personal, Couple, dan Bisnis</strong>.<br />
  Dibangun sepenuhnya dengan <strong>Flutter</strong> + <strong>Rust FFI (<code>moneyku_core</code>)</strong> serta ditemani maskot orisinal <strong>Moku</strong>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Frontend-Flutter%203.x-02569B?style=flat-square&logo=flutter" alt="Flutter" />
  <img src="https://img.shields.io/badge/Core-Rust%20FFI-000000?style=flat-square&logo=rust" alt="Rust FFI" />
  <img src="https://img.shields.io/badge/Theme-Obsidian%20%C3%97%20Emerald-00E599?style=flat-square" alt="Theme" />
  <img src="https://img.shields.io/badge/Mascot-Moku%20(PNG%20%2B%20GIF)-10B981?style=flat-square" alt="Moku Mascot" />
</p>

---

## Ringkasan Proyek

**Moneyku** adalah aplikasi manajemen keuangan pribadi hingga bisnis skala kecil yang mengedepankan privasi penuh dan performa cepat. Seluruh logika bisnis—mulai dari perhitungan arus kas, metrik kesehatan finansial, konversi ekspresi kalkulator, penguraian struk teks OCR, hingga manajemen state Streak & No-Spend—dieksekusi secara lokal di dalam pustaka native **Rust (`moneyku_core`)** tanpa ketergantungan server eksternal.

Dari sisi antarmuka, Moneyku memodifikasi tata letak dual-tone dengan palet **Midnight Obsidian (`#071311`)** pada hero atas yang bertransisi ke **Elevated Sheet (`#FFFFFF`)** dan aksen **Emerald (`#00E599`)** yang dapat diganti tema (*Mint*, *Ocean*, *Amber*, *Violet*) serta mode tampilan (*Dua Warna*, *Terang*, *Gelap*).

---

## Screenshot Halaman

| Beranda | Dompet & Kartu Flip | Catat Numpad |
| :---: | :---: | :---: |
| <img src="screenshots/01_beranda.png" width="220" alt="Beranda" /> | <img src="screenshots/02_dompet.png" width="220" alt="Dompet" /> | <img src="screenshots/03_catat_numpad.png" width="220" alt="Catat Transaksi" /> |

| Laporan Keuangan | Streak & Maskot GIF Moku | Hari Tanpa Belanja |
| :---: | :---: | :---: |
| <img src="screenshots/04_laporan.png" width="220" alt="Laporan" /> | <img src="screenshots/05_streak_moku.png" width="220" alt="Streak Moku" /> | <img src="screenshots/06_no_spend.png" width="220" alt="Hari Tanpa Belanja" /> |

| Rak Lencana & Etalase | Bagikan Rapor / Streak | Moku AI Assistant |
| :---: | :---: | :---: |
| <img src="screenshots/07_lencana.png" width="220" alt="Lencana" /> | <img src="screenshots/08_bagikan_rapor.png" width="220" alt="Bagikan Rapor" /> | <img src="screenshots/09_moku_ai.png" width="220" alt="Moku AI" /> |

---

## Arsitektur Sistem

Moneyku menerapkan arsitektur dua lapis (**Flutter Presentation Layer** + **Rust Core Engine**) yang berkomunikasi secara sinkron melalui `dart:ffi`.

```mermaid
flowchart LR
    UI["Flutter UI Layer<br/>(Pages, Sheets, Charts, Moku GIF)"]
    BRIDGE["RustBridge (dart:ffi)<br/>lib/bridge/rust_bridge.dart"]
    FFI["C ABI Entrypoints<br/>moneyku_init / moneyku_call / moneyku_free_string"]
    DISPATCH["Action Dispatcher<br/>src/actions.rs"]
    ENGINE["Finance & Streak Engine<br/>src/finance.rs · src/models.rs"]
    STORE["JSON Store (RwLock)<br/>data/moneyku.json"]

    UI -- "Aksi & Payload JSON" --> BRIDGE
    BRIDGE --> FFI
    FFI --> DISPATCH
    DISPATCH <--> ENGINE
    DISPATCH <--> STORE
    FFI -- "Response JSON (db + report)" --> BRIDGE
    BRIDGE --> UI
```

### Pembagian Lapisan

1. **Presentation & State Coordinator (`lib/`)**
   - `AppShell` dan `MoneykuHome` ([`lib/main.dart`](lib/main.dart)) mengelola navigasi 14 halaman, filter mode workspace (`personal` / `couple` / `business`), siklus bulan aktif (`ym`), dan kunci PIN.
   - `MoneykuPalette` ([`lib/theme/glass_theme.dart`](lib/theme/glass_theme.dart)) menyediakan sistem tema adaptif (*Dua Warna*, *Terang*, *Gelap*) beserta 4 tema aksen warna dan widget maskot `MokuMascotImage` (mendukung `.png` dan `.gif`).
   - `RustBridge` ([`lib/bridge/rust_bridge.dart`](lib/bridge/rust_bridge.dart)) memuat `libmoneyku_core.so` (Android) atau `moneyku_core.dll` (Windows) dan memanggil `moneyku_init`, `moneyku_call`, lalu membebaskan pointer C-string lewat `moneyku_free_string`.
2. **Core Engine & Persistence (`src/`)**
   - [`src/ffi.rs`](src/ffi.rs): Mengekspor antarmuka C ABI (`moneyku_init`, `moneyku_call`, `moneyku_free_string`) dengan `OnceLock<AppState>` yang thread-safe.
   - [`src/actions.rs`](src/actions.rs): Menangani seluruh dispatch aksi (`get_state`, `create_tx`, `batch_create_tx`, `eval_math`, `toggle_no_spend`, `use_shield`, `set_badge_showcase`, `reset_streak`, `savvy_chat`, `savvy_ocr`, manajemen dompet/target/hutang/aset/patungan/bisnis/couple).
   - [`src/finance.rs`](src/finance.rs): Kalkulasi metrik `HealthReport` (skor kesehatan, grade `A–D`, tingkat tabungan, batas aman belanja harian, dana darurat, net worth), evaluator ekspresi matematika aman, parser struk belanja, dan balasan lokal **Moku AI**.
   - [`src/store.rs`](src/store.rs) & [`src/models.rs`](src/models.rs): Skema data terstruktur dan penyimpanan atomik ke berkas JSON lokal (`moneyku.json`) lengkap dengan seed awal untuk demonstrasi.

---

## Alur Aplikasi Utama

### 1. Alur Pencatatan Transaksi (`Catat` `+` & Multi-Workspace)
1. Pengguna menekan tombol `+` pada dock navigasi untuk membuka `CatatSheet` (`Keluar`, `Masuk`, `Transfer`).
2. Nominal dapat dihitung langsung dari numpad kalkulator bawaan (`eval_math` di Rust mendukung `+`, `-`, `×`, `÷`), input batch kalimat multi-baris, atau pemindaian teks struk (`savvy_ocr`).
3. Saat `create_tx` dipanggil:
   - Rust memperbarui saldo dompet sumber/tujuan secara atomik.
   - Jika transaksi bertipe `expense` pada tanggal tertentu, tanggal tersebut **otomatis dihapus** dari daftar `no_spend_dates` untuk menjaga keakuratan riwayat Hari Tanpa Belanja.
   - File `moneyku.json` disimpan, lalu Flutter memuat ulang `get_state` secara instan.

### 2. Alur Streak, Rapor Kesehatan, Hari Tanpa Belanja & Lencana
1. **Evolusi Maskot Moku (10 Level / 4 Tahap)**:
   - Setiap catatan harian meningkatkan streak dan menaikkan tahap evolusi Moku dari **Telur** (`Lv1–3`), **Bayi** (`Lv4–6`), **Ksatria** (`Lv7–9`), hingga **Raja** (`Lv10`) dengan karakter animasi `.gif` hidup dan dialog sesuai kondisi kesehatan finansial (`Segar`, `Biasa`, `Lemes`, `Sakit`).
2. **Rapor Kesehatan Bulanan**:
   - Skor dievaluasi dari 5 komponen berbobot: **Tabungan (30%)**, **Target (25%)**, **Anggaran (20%)**, **Utang (15%)**, dan **Dana Darurat (10%)** dengan standar **KKM 65** (nilai di bawah 65 ditandai merah) disertai **Catatan wali kelas** pada aspek yang paling perlu dirawat.
3. **Hari Tanpa Belanja (`NoSpend`) & Perisai Streak**:
   - Kalender bulanan membedakan status **Tanpa belanja** (final), **Sementara** (hari ini hingga pukul 24.00), **Ada catatan**, dan **Bolos**.
   - Mengetuk tanggal hari ini/kemarin menampilkan modal konfirmasi kelayakan (memastikan tidak ada pengeluaran tercatat pada hari tersebut) dengan opsi langsung mencatat transaksi bila lupa.
   - Jika terlewat sehari, pengguna dapat memakai **Perisai menjaga streak** (`use_shield`).
4. **15 Lencana Oktagon & Etalase Profil**:
   - Koleksi 15 lencana dibagi ke 3 rak (**Konsistensi**, **Spesial**, **Rapor**) dengan tingkatan koin perunggu, perak, dan emas.
   - Lencana yang terbuka dapat dipasang maksimal 3 slot pada **Etalase Profil** (`set_badge_showcase`) atau dipamerkan melalui modal **Bagikan**.
5. **Bagikan Rapor / Streak / Lencana**:
   - Menghasilkan pratinjau poster **Story (9:16)** atau **Feed (1:1)** lengkap dengan variasi tema *Gelap* / *Mint*, toggle visibilitas skor kesehatan, pilihan kalimat preset/kustom, QR code, serta ekspor PNG & salin ringkasan teks.

### 3. Alur Workspace Couple & Bisnis
- Melalui modal **Jelajah**, pengguna dapat berpindah mode tanpa berpindah akun:
  - **Mode Couple**: Mencatat pengeluaran bersama dan meninjau transaksi pasangan (`CoupleReviewPage`, `CoupleTeamPage`).
  - **Mode Bisnis**: Mengelola arus kas organisasi, tim & peran, alur persetujuan transaksi (`BusinessApprovalsPage`), serta pemisahan catatan **Prive** pemilik (`BusinessPrivePage`).

---

## Maskot Moku

| Tahap / Fungsi | Aset Statis (`.png`) | Aset Animasi (`.gif`) |
| :--- | :--- | :--- |
| **Telur (Lv 1–3)** | `assets/mascot/moku_egg.png` | `assets/mascot/moku_egg.gif` |
| **Bayi / Aktif (Lv 4–6)** | `assets/mascot/moku_happy.png` | `assets/mascot/moku_happy.gif` |
| **Ksatria & Raja (Lv 7–10)** | `assets/mascot/moku_master.png` | `assets/mascot/moku_master.gif` |
| **Moku AI Assistant** | `assets/mascot/moku_ai.png` | `assets/mascot/moku_ai.gif` |
| **Avatar Header & Pill** | `assets/mascot/moku_avatar.png` | — |

---

## Fitur Utama

- **Multi-Mode Workspace**: `Personal`, `Couple` (ruang bersama pasangan & persetujuan transaksi), dan `Bisnis` (organisasi, tim & peran, approval transaksi, serta prive pemilik).
- **Beranda & Dompet**: Ringkasan saldo tercatat, modal rincian saldo & simulasi biaya admin transfer, kartu dompet (`Bank`, `E-Wallet`, `Tunai`, `Kartu Kredit`) dengan flip sparkline 30 hari, kelola urutan dompet, dan transfer antar dompet.
- **Transaksi & Catat Cepat (`+`)**: `Keluar` / `Masuk` / `Transfer` dengan kalkulator Rust, batch kalimat, parser teks struk, filter pencarian lengkap, pilih banyak (batch delete), dan ekspor CSV.
- **Laporan 5 Subtab**: `Ringkasan`, `Kategori` (Donut Chart + Atur Kategori), `Tren` 12 bulan, `Anggaran` (*Aman dibelanjakan per hari* & rasio 50/30/20), dan `Kalender`.
- **Target, Hutang & Patungan**: Target tabungan dengan kalkulator dana darurat (3×/6×) & kunci dana, pencatatan hutang/piutang dengan sinkronisasi dompet & pengingat WhatsApp, serta wizard split bill **Patungan** 3 langkah.
- **Rutin, Cicilan & Aset**: Jadwal transaksi berulang, pelacak cicilan kredit & simulator pinjaman, serta rekap kekayaan bersih (Likuid, Investasi, Aset Tetap, Liabilitas).
- **Gamifikasi & Moku AI**: Halaman Streak & Evolusi Moku (`.gif`), Hari Tanpa Belanja, Rapor 5 komponen, 15 Lencana Oktagon + Etalase, Bagikan Kartu Poster PNG, serta chat keuangan & memori lokal **Moku AI**.

---

## Struktur Direktori

```text
F:\Moneyku
├── assets/
│   ├── icon/moneyku_icon.png      # Ikon aplikasi Moneyku
│   └── mascot/*.png, *.gif        # Aset statis & animasi GIF maskot Moku
├── lib/
│   ├── bridge/rust_bridge.dart    # Wrapper dart:ffi ke moneyku_core
│   ├── models/moneyku_models.dart # Model Dart (Wallet, Transaction, HealthReport, dll.)
│   ├── pages/                     # 14 halaman fitur (Dashboard, Streak, Reports, Goals, dll.)
│   ├── shell/app_shell.dart       # Floating dock & tata letak utama
│   ├── theme/glass_theme.dart     # Palet dual-tone, GlassCard, MokuMascotImage
│   ├── widgets/                   # CatatSheet, Charts, Jelajah, Lencana, TxWidgets
│   └── main.dart                  # Entry point & state coordinator
├── src/
│   ├── lib.rs                     # Root pustaka moneyku_core (cdylib / rlib)
│   ├── ffi.rs                     # Eksposur C ABI (moneyku_init, moneyku_call, moneyku_free_string)
│   ├── actions.rs                 # Dispatcher perintah JSON & mutasi state
│   ├── finance.rs                 # Health score, kalkulator aman, parser struk, Moku AI
│   ├── models.rs                  # Definisi struct serde domain keuangan
│   └── store.rs                   # Persistensi JSON lokal & initial seed
├── scripts/
│   └── build_rust_ffi.ps1         # Script compile moneyku_core.dll & Android libmoneyku_core.so
├── screenshots/                   # Screenshot antarmuka untuk dokumentasi
├── test/
│   └── widget_test.dart           # Unit & widget test Flutter
├── Cargo.toml
└── pubspec.yaml
```

---

## Menjalankan & Build

Pastikan **Flutter SDK**, **Rust Toolchain** (`cargo` + target `x86_64-linux-android` & `aarch64-linux-android`), serta **Android NDK** sudah terpasang.

```powershell
# 1. Jalankan unit test Rust core
cargo test --offline

# 2. Build shared library Rust FFI (.dll Windows + .so Android arm64-v8a & x86_64)
powershell -ExecutionPolicy Bypass -File scripts/build_rust_ffi.ps1

# 3. Analisis statis & unit/widget test Flutter
flutter analyze
flutter test --no-pub

# 4. Jalankan di perangkat/emulator atau build APK release
flutter run
flutter build apk --release --no-pub
```
