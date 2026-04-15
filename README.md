# Moneyku

Aplikasi pencatat keuangan **Personal, Couple, dan Bisnis** yang dibangun dengan **Rust (`axum` + `tokio` + `serde`)** dan antarmuka **Glassmorphism** responsif (Desktop & Mobile PWA).

## Fitur Utama
- **Multi-Mode Workspace**: `Personal`, `Couple` (ruang bersama pasangan & konfirmasi transaksi), dan `Business` (organisasi, tim & peran, persetujuan transaksi, serta prive pemilik).
- **Beranda & Dompet**: Ringkasan saldo tercatat, batas belanja aman harian, kartu dompet (`Bank`, `E-Wallet`, `Tunai`, `Kartu Kredit`), sparkline saldo, serta transfer antar dompet.
- **Transaksi & Catat Cepat (`N`)**: Pencatatan `Keluar` / `Masuk` / `Transfer`, kalkulator ekspresi aritmatika di Rust (`+ - * /`), dikte suara (Web Speech API), scanner teks struk (OCR parser), filter lengkap, dan ekspor CSV.
- **Anggaran, Laporan & Kalender**: Alokasi 50/30/20, skor kesehatan finansial (`/100`), grafik arus kas 6 bulan, breakdown kategori, insight otomatis Rust, catatan evaluasi bulanan, dan kalender arus kas harian.
- **Target, Hutang & Patungan**: Target tabungan dengan dana bebas & kunci dana, pencatatan hutang/piutang dengan pengingat WhatsApp & cicilan pembayaran, serta fitur split bill (Patungan).
- **Rutin, Cicilan, Aset & Gamifikasi**: Pengelolaan langganan rutin, progres cicilan bulanan, portofolio investasi & aset tetap (Net Worth), Streak harian dengan level evolusi Savvy & No-Spend tracker, serta **Savvy AI Assistant**.

## Menjalankan Secara Lokal
```bash
cargo test --offline
cargo run
```
Buka `http://127.0.0.1:3000` di browser.
