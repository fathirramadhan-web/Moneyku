# Moneyku

Aplikasi pencatat keuangan **Personal, Couple, dan Bisnis** yang dibangun dengan **Flutter** + **Rust FFI (`moneyku_core`)** serta maskot orisinal **Moku**.

## Fitur Utama
- **Multi-Mode Workspace**: `Personal`, `Couple` (ruang bersama pasangan & konfirmasi transaksi), dan `Bisnis` (organisasi, tim & peran, persetujuan transaksi, serta prive pemilik).
- **Beranda & Dompet**: Ringkasan saldo tercatat, modal rincian saldo & simulasi biaya transfer, kartu dompet (`Bank`, `E-Wallet`, `Tunai`, `Kartu Kredit`) dengan flip sparkline 30 hari, kelola urutan dompet, serta transfer antar dompet.
- **Transaksi & Catat Cepat (`+`)**: Pencatatan `Keluar` / `Masuk` / `Transfer` dengan numpad kalkulator aritmetika di Rust (`+ - × ÷`), batch kalimat, scanner teks struk (OCR parser), filter lengkap, multi-pilih, dan ekspor CSV.
- **Laporan 5 Subtab**: `Ringkasan`, `Kategori` (Donut + Atur Kategori), `Tren` 12 bulan, `Anggaran` (`Aman dibelanjakan per hari` & alokasi 50/30/20), dan `Kalender` (intensitas pengeluaran & tagihan jatuh tempo).
- **Target, Hutang & Patungan**: Target tabungan dengan pengaturan dana darurat (3×/6×) & kunci dana, pencatatan hutang/piutang dengan sinkronisasi dompet & pengingat WhatsApp, serta wizard split bill 3 langkah (Patungan).
- **Rutin, Cicilan, Aset & Gamifikasi Moku**: Pengelolaan langganan rutin, cicilan kartu kredit & simulator pinjaman bank, komposisi aset (Likuid, Investasi, Aset Tetap, Utang), Streak harian dengan evolusi maskot **Moku**, **Moku AI Assistant**, Profil 15 Lencana, dan Pengaturan tampilan (*Terang* / *Dua warna* / *Gelap*, tema aksen, PIN lock).

## Menjalankan & Build
```powershell
cargo test --offline
powershell -ExecutionPolicy Bypass -File scripts/build_rust_ffi.ps1
flutter test --no-pub
flutter run
```
