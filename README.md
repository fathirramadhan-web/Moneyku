<p align="center">
  <img src="assets/icon/moneyku_icon.png" width="96" alt="Moneyku Logo" />
</p>

<h1 align="center">Moneyku</h1>

<p align="center">
  An offline-first, cross-platform personal, couple, and business finance tracker.<br />
  Built purely with <strong>Flutter</strong> + <strong>Rust FFI (<code>moneyku_core</code>)</strong> featuring the original mascot <strong>Moku</strong>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Frontend-Flutter%203.x-02569B?style=flat-square&logo=flutter" alt="Flutter" />
  <img src="https://img.shields.io/badge/Core-Rust%20FFI-000000?style=flat-square&logo=rust" alt="Rust FFI" />
  <img src="https://img.shields.io/badge/Theme-Obsidian%20%C3%97%20Emerald-00E599?style=flat-square" alt="Theme" />
  <img src="https://img.shields.io/badge/APK%20Size-%3C%2010%20MB%20(Split%20ABI)-10B981?style=flat-square" alt="Sub-10MB APK" />
</p>

---

## Project Overview

**Moneyku** is a privacy-focused finance manager spanning personal budgeting, shared couple expenses, and small-business bookkeeping. All core business logic—including cashflow aggregation, financial health scoring, calculator arithmetic evaluation, OCR text receipt parsing, and Streak / No-Spend state transitions—runs locally inside the native **Rust (`moneyku_core`)** library with zero external server dependency.

On the UI side, Moneyku adopts a modified dual-tone layout pairing a **Midnight Obsidian (`#071311`)** top hero backdrop with a clean **Elevated Sheet (`#FFFFFF`)** and **Emerald (`#00E599`)** accents, supporting configurable color themes (*Mint*, *Ocean*, *Amber*, *Violet*) and display modes (*Dual-Tone / Dua Warna*, *Light / Terang*, *Dark / Gelap*).

---

## Screen Gallery

| Home Dashboard | Wallets & Card Flip | Quick Record Numpad |
| :---: | :---: | :---: |
| <img src="screenshots/01_beranda.png" width="220" alt="Home Dashboard" /> | <img src="screenshots/02_dompet.png" width="220" alt="Wallets" /> | <img src="screenshots/03_catat_numpad.png" width="220" alt="Quick Record Numpad" /> |

| Financial Reports | Moku Streak & GIF Mascot | No-Spend Calendar |
| :---: | :---: | :---: |
| <img src="screenshots/04_laporan.png" width="220" alt="Financial Reports" /> | <img src="screenshots/05_streak_moku.png" width="220" alt="Streak Moku" /> | <img src="screenshots/06_no_spend.png" width="220" alt="No-Spend Calendar" /> |

| Badges Rack & Showcase | Share Report / Streak Card | Moku AI Assistant |
| :---: | :---: | :---: |
| <img src="screenshots/07_lencana.png" width="220" alt="Badges Rack" /> | <img src="screenshots/08_bagikan_rapor.png" width="220" alt="Share Report Poster" /> | <img src="screenshots/09_moku_ai.png" width="220" alt="Moku AI" /> |

---

## System Architecture

Moneyku follows a clean two-layer architecture (**Flutter Presentation Layer** + **Rust Core Engine**) communicating synchronously over `dart:ffi`.

```mermaid
flowchart LR
    UI["Flutter UI Layer<br/>(Pages, Sheets, Charts, Moku GIF)"]
    BRIDGE["RustBridge (dart:ffi)<br/>lib/bridge/rust_bridge.dart"]
    FFI["C ABI Entrypoints<br/>moneyku_init / moneyku_call / moneyku_free_string"]
    DISPATCH["Action Dispatcher<br/>src/actions.rs"]
    ENGINE["Finance & Streak Engine<br/>src/finance.rs · src/models.rs"]
    STORE["JSON Store (RwLock)<br/>data/moneyku.json"]

    UI -- "Action & JSON Payload" --> BRIDGE
    BRIDGE --> FFI
    FFI --> DISPATCH
    DISPATCH <--> ENGINE
    DISPATCH <--> STORE
    FFI -- "JSON Response (db + report)" --> BRIDGE
    BRIDGE --> UI
```

### Layer Breakdown

1. **Presentation & State Coordinator (`lib/`)**
   - `AppShell` and `MoneykuHome` ([`lib/main.dart`](lib/main.dart)) orchestrate navigation across 14 feature pages, active workspace mode (`personal` / `couple` / `business`), active billing month (`ym`), and optional PIN lock.
   - `MoneykuPalette` ([`lib/theme/glass_theme.dart`](lib/theme/glass_theme.dart)) powers adaptive dual-tone, light, and dark themes across 4 accent palettes alongside `MokuMascotImage` (supporting both `.png` and animated `.gif` rendering).
   - `RustBridge` ([`lib/bridge/rust_bridge.dart`](lib/bridge/rust_bridge.dart)) loads `libmoneyku_core.so` (Android) or `moneyku_core.dll` (Windows), calls `moneyku_init` and `moneyku_call`, and releases allocated C strings via `moneyku_free_string`.
2. **Core Engine & Persistence (`src/`)**
   - [`src/ffi.rs`](src/ffi.rs): Exposes thread-safe C ABI entrypoints (`moneyku_init`, `moneyku_call`, `moneyku_free_string`) backed by `OnceLock<AppState>`.
   - [`src/actions.rs`](src/actions.rs): Handles unified JSON action dispatch (`get_state`, `create_tx`, `batch_create_tx`, `eval_math`, `toggle_no_spend`, `use_shield`, `set_badge_showcase`, `reset_streak`, `moku_chat`, `moku_ocr`, plus wallet, goal, debt, asset, split-bill, couple, and business mutations).
   - [`src/finance.rs`](src/finance.rs): Computes `HealthReport` metrics (score, `A–D` grade, savings rate, daily safe spend, emergency fund coverage, net worth), safe arithmetic expression evaluation, receipt text parsing, and offline **Moku AI** replies.
   - [`src/store.rs`](src/store.rs) & [`src/models.rs`](src/models.rs): Defines serde domain models and atomic local JSON persistence (`moneyku.json`) with seeded sample data.

---

## Core Application Flows

### 1. Transaction Recording (`+` Sheet & Multi-Workspace Sync)
1. Tapping `+` in the floating dock opens `CatatSheet` with `Expense`, `Income`, and `Transfer` modes.
2. Amounts can be calculated directly in the built-in arithmetic numpad (`eval_math` in Rust supporting `+`, `-`, `×`, `÷`), entered via multi-line sentence batching, or extracted from receipt text (`moku_ocr`).
3. On `create_tx`:
   - Rust updates source/destination wallet balances atomically.
   - If the recorded transaction is an `expense` on a date previously marked No-Spend, that date is **automatically removed** from `no_spend_dates` to keep records honest.
   - State persists immediately to `moneyku.json`, and Flutter refreshes `get_state`.

### 2. Streak, Monthly Health Report, No-Spend Calendar & Badges
1. **Moku Mascot Evolution (10 Levels / 4 Stages)**:
   - Daily activity grows the streak and evolves Moku from **Egg** (`Lv1–3`), **Baby** (`Lv4–6`), **Knight** (`Lv7–9`), to **King** (`Lv10`) using animated `.gif` sprites and contextual speech bubbles reflecting current financial health (*Fresh*, *Okay*, *Tired*, *Sick*).
2. **Monthly Health Report**:
   - Evaluates 5 weighted pillars: **Savings (30%)**, **Goals (25%)**, **Budget (20%)**, **Debt (15%)**, and **Emergency Fund (10%)** against a passing threshold (**KKM 65**, highlighting scores below 65 in red) along with tailored **Homeroom Teacher Notes** highlighting the weakest pillar.
3. **No-Spend Days & Streak Shields**:
   - The monthly calendar distinguishes **No-Spend** (confirmed), **Provisional** (today until midnight), **Recorded**, and **Missed** days.
   - Tapping today or yesterday opens an eligibility checklist modal (verifying zero recorded expenses and empty pending queues) with a shortcut to record an expense directly if needed.
   - Users can consume a **Streak Shield** (`use_shield`) to protect their streak on missed days.
4. **15 Octagonal Badges & Profile Showcase**:
   - Features 15 pixel-art octagonal coin badges across 3 racks (**Consistency**, **Special**, **Report**) in bronze, silver, and gold tiers.
   - Unlocked badges can be pinned to a 3-slot **Profile Showcase** (`set_badge_showcase`) or shared directly.
5. **Share Card Generator (`Story 9:16` / `Feed 1:1`)**:
   - Renders a live pixel-styled poster card supporting **Streak**, **Report**, and **Badge** modes, *Dark* / *Mint* themes, a health-score visibility toggle, preset or custom captions, QR watermark, PNG image export, and clipboard copy.

### 3. Couple & Business Workspaces
- Through the **Explore (`Jelajah`)** sheet, users can switch workspaces without changing accounts:
  - **Couple Mode**: Shared partner ledger, approvals, and team members (`CoupleReviewPage`, `CoupleTeamPage`).
  - **Business Mode**: Organization cashflow, team roles, expense approval queues (`BusinessApprovalsPage`), and owner private withdrawals tracking (`BusinessPrivePage`).

---

## Moku Mascot Assets

| Stage / Role | Static Asset (`.png`) | Animated Asset (`.gif`) |
| :--- | :--- | :--- |
| **Egg (Lv 1–3)** | `assets/mascot/moku_egg.png` | `assets/mascot/moku_egg.gif` |
| **Baby / Active (Lv 4–6)** | `assets/mascot/moku_happy.png` | `assets/mascot/moku_happy.gif` |
| **Knight & King (Lv 7–10)** | `assets/mascot/moku_master.png` | `assets/mascot/moku_master.gif` |
| **Moku AI Assistant** | `assets/mascot/moku_ai.png` | `assets/mascot/moku_ai.gif` |
| **Header & Pill Avatar** | `assets/mascot/moku_avatar.png` | — |

---

## Key Features

- **Multi-Mode Workspace**: `Personal`, `Couple` (shared spaces & transaction confirmations), and `Business` (organization team, approval workflow, and owner prive ledger).
- **Home & Wallets**: Total recorded balance summary, balance breakdown modal, transfer fee simulator, multi-kind wallet cards (`Bank`, `E-Wallet`, `Cash`, `Credit Card`) with 30-day sparkline flip, wallet drag-reordering, and transfers.
- **Transactions & Quick Record (`+`)**: `Expense` / `Income` / `Transfer` recording with Rust arithmetic keypad, sentence batch entry, receipt text parser, multi-criteria filtering, batch delete, and CSV export.
- **5-Tab Financial Reports**: `Summary`, `Categories` (Donut chart + Category manager), 12-month `Trends`, `Budgets` (*Daily Safe Spend* & 50/30/20 allocation), and `Calendar`.
- **Goals, Debts & Split Bills (`Patungan`)**: Savings goals with emergency fund multiplier (3×/6×) & fund locking, debt/receivable tracking with wallet sync & WhatsApp reminders, and a 3-step split-bill wizard.
- **Recurring, Installments & Net Worth**: Scheduled recurring transactions, credit-card installments & loan simulator, and full asset breakdown (Liquid, Investments, Fixed Assets, Liabilities).
- **Gamification & Moku AI**: Animated GIF Moku evolution & Streak page, No-Spend checklist calendar, 5-part Health Report, 15 Octagonal Badges + Showcase, PNG Share Posters, and offline **Moku AI** chat & local memory.

---

## Directory Structure

```text
F:\Moneyku
├── assets/
│   ├── icon/moneyku_icon.png      # Moneyku redesigned squircle & launcher brand icon
│   └── mascot/*.png, *.gif        # Compressed Moku static PNG & animated GIF sprites
├── android/app/
│   ├── build.gradle.kts           # R8 shrinking, locale filter & legacy jniLibs compression
│   └── src/main/res/              # Adaptive & legacy Android launcher icons
├── lib/
│   ├── bridge/rust_bridge.dart    # dart:ffi wrapper to moneyku_core
│   ├── models/moneyku_models.dart # Dart domain models (Wallet, Transaction, HealthReport, etc.)
│   ├── pages/                     # 14 feature screens (Dashboard, Streak, Reports, Goals, etc.)
│   ├── shell/app_shell.dart       # Floating dock & navigation chrome
│   ├── theme/glass_theme.dart     # Dual-tone palette, GlassCard, MokuMascotImage
│   ├── widgets/                   # CatatSheet, Charts, Jelajah, Lencana, TxWidgets
│   └── main.dart                  # Application entrypoint & state coordinator
├── src/
│   ├── lib.rs                     # moneyku_core library root (cdylib / rlib)
│   ├── ffi.rs                     # C ABI exports (moneyku_init, moneyku_call, moneyku_free_string)
│   ├── actions.rs                 # JSON action dispatcher & state mutations
│   ├── finance.rs                 # Health engine, safe evaluator, OCR parser, Moku AI
│   ├── models.rs                  # Serde domain structs
│   └── store.rs                   # Atomic local JSON store & seed data
├── scripts/
│   └── build_rust_ffi.ps1         # Cross-compile & strip Windows .dll & Android .so libs
├── screenshots/                   # Documentation screenshots
├── test/
│   ├── e2e_test.dart              # End-to-end integration & layout tests
│   └── widget_test.dart           # Flutter unit & widget tests
├── Cargo.toml
└── pubspec.yaml
```

---

## Getting Started & Build

Ensure **Flutter SDK**, **Rust Toolchain** (`cargo` with `x86_64-linux-android` & `aarch64-linux-android` targets), and **Android NDK** are installed.

```powershell
# 1. Run Rust core unit tests
cargo test --offline

# 2. Build stripped & size-optimized Rust FFI shared libraries
powershell -ExecutionPolicy Bypass -File scripts/build_rust_ffi.ps1

# 3. Run Flutter static analysis, widget & E2E tests
flutter analyze
flutter test --no-pub

# 4. Build size-optimized split APKs (< 10 MB per ABI) for phone (arm64-v8a) & MuMu (x86_64)
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/app/outputs/symbols --no-pub
```
