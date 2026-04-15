import { api } from "./api.js";
import { esc, fmtRp, shiftYm, showToast } from "./components.js";
import { renderDashboard, renderTransactions, renderWallets } from "./pages_core.js";
import { renderBudget, renderCalendar, renderGoals, renderReports } from "./pages_planning.js";
import { renderAssets, renderDebts, renderPatungan, renderSavvy, renderStreak, renderSubscriptions } from "./pages_features.js";
import { renderApprovals, renderExplore, renderPrive, renderSettings, renderTeam } from "./pages_modes.js";

const ctx = {
  state: null,
  mode: localStorage.getItem("moneyku_mode") || "personal",
  ym: new Date().toISOString().slice(0, 7),
  route: window.location.pathname === "/" ? "/dashboard" : window.location.pathname,
  txFilter: "all",
  txPeriod: "month",
  txCatFilter: "all",
  txWalletFilter: "all",
  search: "",
  selectedWalletId: null,
  budgetTab: "expense",
  reportTab: "summary",
  selectedDate: new Date().toISOString().slice(0, 10),
  debtTab: "owed_by_me",
  selectedDebtId: null,
  showArchivedDebts: false,
  splitTab: "active",
  selectedSplitId: null,
  subTab: "all",
  modal: null, // null | "catat" | "wallet" | "goal" | "debt" | "split" | "recurring" | "installment" | "asset" | "inv" | "ocr" | "mode" | "notif"
  catatType: "expense",
  catatDate: new Date().toISOString().slice(0, 10),
  catatPrive: false,
  locked: false,
};

function navItemsForMode(mode) {
  const base = [
    ["/dashboard", "🏠", "Beranda", false],
    ["/wallets", "💳", "Dompet", false],
    ["/transactions", "↕️", "Transaksi", false],
    ["/reports", "📊", "Laporan", true],
    ["/budget", "🥧", "Anggaran & Kategori", false],
    ["/calendar", "📅", "Kalender", false],
  ];
  const secondary = [
    ["/goals", "🎯", "Target", false],
    ["/debts", "🤝", "Hutang & Piutang", false],
    ["/patungan", "👥", "Patungan", false],
    ["/subscriptions", "🔁", "Rutin & Cicilan", false],
    ["/assets", "💎", "Aset", false],
  ];
  if (mode === "couple") {
    secondary.unshift(["/couple/review", "✅", "Perlu Konfirmasi", false], ["/couple/team", "💑", "Ruang Couple", false]);
  } else if (mode === "business") {
    base.push(["/business/approvals", "✅", "Persetujuan", false]);
    secondary.unshift(["/business/prive", "🔁", "Prive", false], ["/business/team", "🏢", "Tim & Peran", false]);
  }
  return { base, secondary };
}

function navigate(path) {
  ctx.route = path;
  history.pushState({}, "", path);
  render();
}

async function refresh() {
  ctx.state = await api.getState(ctx.mode, ctx.ym);
  document.body.className = `theme-${ctx.state.db.settings.theme}`;
  if (ctx.state.db.settings.pin_enabled && sessionStorage.getItem("moneyku_pin_ok") !== "1") {
    ctx.locked = true;
  }
  render();
}

function renderSidebar() {
  const { db } = ctx.state;
  const hidden = db.settings.balance_hidden;
  const modeWallets = db.wallets.filter((w) => w.mode === ctx.mode && !w.exclude_from_balance);
  const totalBalance = modeWallets.reduce((a, w) => a + w.balance, 0);
  const { base, secondary } = navItemsForMode(ctx.mode);
  const modeLabel = ctx.mode === "couple" ? "Couple" : ctx.mode === "business" ? "Bisnis" : "Personal";

  const linkHtml = ([path, ic, label, ai]) =>
    `<button class="nav-item ${ctx.route === path ? "active" : ""}" data-nav="${path}">
      <span>${ic}</span>
      <span>${label}</span>
      ${ai ? `<span class="nav-badge">AI</span>` : ""}
    </button>`;

  return `
    <aside class="sidebar">
      <div class="brand-row">
        <button class="brand-logo" data-nav="/dashboard">
          <img src="/icon-192.png" alt="Moneyku" />
          <span>Moneyku.</span>
        </button>
        <button class="mode-pill" id="btn-mode-switch">${modeLabel} ⌄</button>
      </div>

      <div class="balance-box">
        <div class="balance-label">
          <span>Saldo tercatat (${modeLabel})</span>
          <button id="btn-hide-bal" title="Sembunyikan saldo">${hidden ? "🙈" : "👁️"}</button>
        </div>
        <div class="balance-val num">${fmtRp(totalBalance, hidden)}</div>
      </div>

      <div class="quick-actions">
        <button class="btn-primary-glass" id="btn-sidebar-catat">+ Catat <small style="opacity:.7">N</small></button>
        <button class="icon-btn" id="btn-sidebar-transfer" title="Transfer">⇄</button>
        <button class="icon-btn" data-nav="/savvy" title="Savvy AI">✨</button>
      </div>

      <div class="nav-group">${base.map(linkHtml).join("")}</div>
      <div class="nav-sep"></div>
      <div class="nav-group">${secondary.map(linkHtml).join("")}</div>

      <div class="sidebar-foot">
        <div class="avatar-badge">${esc(db.settings.full_name.slice(0, 1).toUpperCase())}</div>
        <div style="flex:1;min-width:0">
          <div style="font-size:13px;font-weight:700;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(db.settings.full_name)}</div>
          <div style="font-size:11px;color:var(--mute)">${esc(db.settings.plan)} · 🔥 ${db.streak.current_streak} hari</div>
        </div>
        <button class="icon-btn" style="width:34px;height:34px" data-nav="/streak" title="Streak">🔥</button>
        <button class="icon-btn" style="width:34px;height:34px" data-nav="/settings" title="Pengaturan">⚙️</button>
      </div>
    </aside>
  `;
}

function renderMobileChrome() {
  const { db } = ctx.state;
  const hidden = db.settings.balance_hidden;
  const totalBalance = db.wallets.filter((w) => w.mode === ctx.mode && !w.exclude_from_balance).reduce((a, w) => a + w.balance, 0);
  return `
    <div class="mobile-header">
      <div style="display:flex;align-items:center;gap:10px">
        <img src="/icon-192.png" alt="Moneyku" style="width:30px;height:30px;border-radius:9px" />
        <div>
          <strong style="font-size:15px">Moneyku</strong>
          <div class="num" style="font-size:12px;color:var(--pos)">${fmtRp(totalBalance, hidden)}</div>
        </div>
      </div>
      <div style="display:flex;gap:8px">
        <button class="mode-pill" id="btn-mobile-mode">${ctx.mode}</button>
        <button class="icon-btn" style="width:36px;height:36px" data-nav="/savvy">✨</button>
      </div>
    </div>
    <nav class="mobile-dock">
      <button class="dock-btn ${ctx.route === "/dashboard" ? "active" : ""}" data-nav="/dashboard">🏠</button>
      <button class="dock-btn ${ctx.route === "/wallets" ? "active" : ""}" data-nav="/wallets">💳</button>
      <button class="dock-btn add" id="btn-mobile-catat">+</button>
      <button class="dock-btn ${ctx.route === "/reports" ? "active" : ""}" data-nav="/reports">📊</button>
      <button class="dock-btn ${ctx.route === "/more" ? "active" : ""}" data-nav="/more">⊞</button>
    </nav>
  `;
}

function renderCurrentPage() {
  switch (ctx.route) {
    case "/wallets": return renderWallets(ctx);
    case "/transactions": return renderTransactions(ctx);
    case "/budget": return renderBudget(ctx);
    case "/reports": return renderReports(ctx);
    case "/calendar": return renderCalendar(ctx);
    case "/goals": return renderGoals(ctx);
    case "/debts": return renderDebts(ctx);
    case "/patungan": return renderPatungan(ctx);
    case "/subscriptions": return renderSubscriptions(ctx);
    case "/assets": return renderAssets(ctx);
    case "/streak": return renderStreak(ctx);
    case "/savvy": return renderSavvy(ctx);
    case "/settings": return renderSettings(ctx);
    case "/more": return renderExplore(ctx);
    case "/couple/review":
    case "/business/approvals": return renderApprovals(ctx);
    case "/couple/team":
    case "/business/team": return renderTeam(ctx);
    case "/business/prive": return renderPrive(ctx);
    default: return renderDashboard(ctx);
  }
}

function renderModal() {
  if (!ctx.modal) return "";
  const { db } = ctx.state;
  const modeWallets = db.wallets.filter((w) => w.mode === ctx.mode);

  if (ctx.modal === "catat") {
    const cats = db.categories.filter((c) => c.tx_type === (ctx.catatType === "income" ? "income" : "expense"));
    return `<div class="modal-backdrop" id="modal-bg">
      <div class="glass-drawer">
        <div style="display:flex;align-items:center;justify-content:space-between">
          <button class="icon-btn" id="btn-close-modal">✕</button>
          <strong>Catat Transaksi</strong>
          <div style="display:flex;gap:6px">
            <button class="icon-btn" id="btn-voice-dictate" title="Dikte Suara">🎤</button>
            <button class="icon-btn" id="btn-open-ocr" title="Scan Struk">📷</button>
          </div>
        </div>
        <div class="seg" style="width:100%;justify-content:space-between">
          ${[["expense", "Keluar"], ["income", "Masuk"], ["transfer", "Transfer"]]
            .map(([k, l]) => `<button style="flex:1" class="${ctx.catatType === k ? "active" : ""}" data-catat-type="${k}">${l}</button>`)
            .join("")}
        </div>
        <form id="catat-form" style="display:flex;flex-direction:column;gap:12px">
          <div class="field">
            <label>Nominal atau Ekspresi Matematika (mis. 45000+15000)</label>
            <input id="catat-expr" class="input-glass num" style="font-size:24px;font-weight:800;text-align:center" placeholder="0" required autofocus />
          </div>
          <div class="keypad-ops">
            ${["+", "-", "*", "/", "000"].map((op) => `<button type="button" data-op="${op}">${op}</button>`).join("")}
            <button type="button" id="btn-eval-expr">= Hitung</button>
          </div>
          <div class="field"><label>Deskripsi</label><input id="catat-desc" class="input-glass" placeholder="Makan siang, kopi, gaji..." /></div>
          ${
            ctx.catatType !== "transfer"
              ? `<div class="field"><label>Kategori</label>
                  <select id="catat-cat" class="input-glass">${cats.map((c) => `<option value="${esc(c.id)}">${esc(c.icon)} ${esc(c.name)}</option>`).join("")}</select>
                </div>`
              : ""
          }
          <div class="grid-2">
            <div class="field"><label>${ctx.catatType === "transfer" ? "Dari Dompet" : "Dompet"}</label>
              <select id="catat-wal" class="input-glass">${modeWallets.map((w) => `<option value="${esc(w.id)}">${esc(w.name)}</option>`).join("")}</select>
            </div>
            ${
              ctx.catatType === "transfer"
                ? `<div class="field"><label>Ke Dompet</label>
                    <select id="catat-to-wal" class="input-glass">${db.wallets.map((w) => `<option value="${esc(w.id)}">${esc(w.name)}</option>`).join("")}</select>
                  </div>`
                : `<div class="field"><label>Tanggal</label><input id="catat-date" type="date" class="input-glass" value="${esc(ctx.catatDate)}" /></div>`
            }
          </div>
          <div class="field"><label>Catatan (opsional)</label><input id="catat-notes" class="input-glass" placeholder="Catatan tambahan..." /></div>
          ${ctx.mode === "business" ? `<label style="font-size:13px"><input type="checkbox" id="catat-prive" ${ctx.catatPrive ? "checked" : ""} /> Tandai sebagai Prive Pemilik</label>` : ""}
          <div style="display:flex;gap:8px;margin-top:8px">
            <button type="button" class="pill-btn" id="btn-save-more" style="flex:1;justify-content:center">Simpan & lagi</button>
            <button type="submit" class="btn-primary-glass" style="flex:1">Simpan</button>
          </div>
        </form>
      </div>
    </div>`;
  }

  if (ctx.modal === "mode") {
    return `<div class="modal-backdrop center" id="modal-bg"><div class="glass-modal">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px">
        <strong style="font-size:18px">Ganti Mode Workspace</strong>
        <button class="icon-btn" id="btn-close-modal">✕</button>
      </div>
      <div style="display:flex;flex-direction:column;gap:10px">
        ${[
          ["personal", "👤", "Personal", "Keuangan pribadi lengkap"],
          ["couple", "💑", "Couple", `Ruang bersama · ${db.couple.name}`],
          ["business", "🏢", "Bisnis (BIZ)", `Organisasi · ${db.business.name}`],
        ]
          .map(
            ([m, ic, title, sub]) => `<button class="glass-card" data-switch-mode="${m}" style="text-align:left;display:flex;align-items:center;gap:12px;border-color:${
              ctx.mode === m ? "var(--lime)" : "var(--glass-border)"
            }">
              <span class="tx-icon">${ic}</span>
              <div style="flex:1"><strong>${title}</strong><div style="font-size:12px;color:var(--mute)">${esc(sub)}</div></div>
              ${ctx.mode === m ? `<span class="pos">✓</span>` : ""}
            </button>`
          )
          .join("")}
      </div>
    </div></div>`;
  }

  if (ctx.modal === "ocr") {
    return `<div class="modal-backdrop center" id="modal-bg"><div class="glass-modal">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
        <strong>📷 Scan / Tempel Teks Struk</strong>
        <button class="icon-btn" id="btn-close-modal">✕</button>
      </div>
      <form id="ocr-form" style="display:flex;flex-direction:column;gap:12px">
        <textarea id="ocr-text" class="input-glass" rows="5" placeholder="KOPI SENJA&#10;Es Kopi Susu 50.000&#10;Croissant 28.500&#10;TOTAL 86.350"></textarea>
        <button type="submit" class="btn-primary-glass">Ekstrak & Isi Form Catat</button>
      </form>
    </div></div>`;
  }

  if (ctx.modal === "notif") {
    return `<div class="modal-backdrop center" id="modal-bg"><div class="glass-modal">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
        <strong>🔔 Notifikasi</strong>
        <button class="icon-btn" id="btn-close-modal">✕</button>
      </div>
      ${db.notifications
        .map(
          (n) => `<div style="padding:10px;border-radius:12px;background:var(--glass-soft);margin-bottom:8px">
            <strong style="font-size:13px">${esc(n.title)}</strong>
            <div style="font-size:12px;color:var(--mute)">${esc(n.body)}</div>
          </div>`
        )
        .join("")}
      <button class="pill-btn solid" id="btn-read-notifs" style="width:100%;justify-content:center">Tandai Semua Dibaca</button>
    </div></div>`;
  }

  // Generic quick-create modal for wallet, goal, debt, split, recurring, installment, asset, inv
  const configs = {
    wallet: {
      title: "Tambah Dompet Baru",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama dompet (mis. SeaBank)" required />
               <select id="f-kind" class="input-glass"><option value="bank">Bank</option><option value="ewallet">E-Wallet</option><option value="cash">Tunai</option><option value="credit_card">Kartu Kredit</option></select>
               <input id="f-bal" type="number" class="input-glass" placeholder="Saldo awal (Rp)" required />`,
    },
    goal: {
      title: "Tambah Target Tabungan",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama target (mis. Beli Rumah)" required />
               <input id="f-icon" class="input-glass" value="🎯" placeholder="Emoji" />
               <input id="f-target" type="number" class="input-glass" placeholder="Target nominal (Rp)" required />
               <input id="f-date" type="date" class="input-glass" value="2027-12-31" />`,
    },
    debt: {
      title: "Catat Hutang / Piutang",
      fields: `<select id="f-dtype" class="input-glass"><option value="owed_by_me">Saya berhutang</option><option value="owed_to_me">Orang berhutang ke saya</option></select>
               <input id="f-name" class="input-glass" placeholder="Nama orang" required />
               <input id="f-amt" type="number" class="input-glass" placeholder="Nominal (Rp)" required />
               <input id="f-desc" class="input-glass" placeholder="Keterangan" />`,
    },
    split: {
      title: "Buat Patungan Baru",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama tagihan (mis. Bakmi GM)" required />
               <input id="f-amt" type="number" class="input-glass" placeholder="Total tagihan (Rp)" required />
               <input id="f-parts" class="input-glass" placeholder="Nama teman dipisah koma (Dina, Andi)" required />`,
    },
    recurring: {
      title: "Tambah Tagihan / Pemasukan Rutin",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama (mis. WiFi Rumah)" required />
               <select id="f-type" class="input-glass"><option value="expense">Pengeluaran</option><option value="income">Pemasukan</option></select>
               <input id="f-amt" type="number" class="input-glass" placeholder="Nominal (Rp)" required />
               <input id="f-date" type="date" class="input-glass" value="${ctx.catatDate}" />`,
    },
    installment: {
      title: "Tambah Cicilan",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama barang / pinjaman" required />
               <input id="f-amt" type="number" class="input-glass" placeholder="Total cicilan (Rp)" required />
               <input id="f-months" type="number" class="input-glass" placeholder="Tenor (bulan)" value="12" required />`,
    },
    asset: {
      title: "Tambah Aset Tetap",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama aset (mis. Emas Antam)" required />
               <select id="f-cat" class="input-glass"><option value="gold">Emas</option><option value="electronics">Elektronik</option><option value="property">Properti</option><option value="vehicle">Kendaraan</option></select>
               <input id="f-buy" type="number" class="input-glass" placeholder="Harga beli (Rp)" required />
               <input id="f-val" type="number" class="input-glass" placeholder="Nilai saat ini (Rp)" required />`,
    },
    inv: {
      title: "Tambah Investasi",
      fields: `<input id="f-name" class="input-glass" placeholder="Nama aset (mis. Telkom Indonesia)" required />
               <input id="f-sym" class="input-glass" placeholder="Kode ticker (mis. TLKM)" required />
               <select id="f-type" class="input-glass"><option value="stock">Saham</option><option value="crypto">Kripto</option><option value="mutual_fund">Reksa Dana</option></select>
               <input id="f-qty" type="number" step="any" class="input-glass" placeholder="Jumlah unit/lembar" required />
               <input id="f-avg" type="number" class="input-glass" placeholder="Harga beli rata-rata" required />
               <input id="f-cur" type="number" class="input-glass" placeholder="Harga pasar saat ini" required />`,
    },
  };
  const cfg = configs[ctx.modal];
  if (!cfg) return "";
  return `<div class="modal-backdrop center" id="modal-bg"><div class="glass-modal">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:14px">
      <strong>${cfg.title}</strong>
      <button class="icon-btn" id="btn-close-modal">✕</button>
    </div>
    <form id="generic-modal-form" style="display:flex;flex-direction:column;gap:10px">
      ${cfg.fields}
      <button type="submit" class="btn-primary-glass" style="margin-top:6px">Simpan</button>
    </form>
  </div></div>`;
}

function renderPinGate() {
  return `<div class="modal-backdrop center">
    <div class="glass-modal" style="text-align:center;max-width:360px">
      <img src="/icon-192.png" alt="Moneyku" style="width:64px;height:64px;border-radius:16px;margin-bottom:12px" />
      <h2 style="margin:0 0 6px">Kunci Aplikasi Moneyku</h2>
      <p style="font-size:13px;color:var(--mute);margin:0 0 16px">Masukkan PIN 6 digit untuk membuka data keuanganmu</p>
      <form id="pin-unlock-form" style="display:flex;flex-direction:column;gap:10px">
        <input id="pin-unlock-input" type="password" maxlength="6" class="input-glass num" style="text-align:center;font-size:24px;letter-spacing:0.3em" placeholder="••••••" autofocus required />
        <button type="submit" class="btn-primary-glass">Buka</button>
      </form>
    </div>
  </div>`;
}

function render() {
  const root = document.getElementById("app");
  if (!ctx.state) {
    root.innerHTML = `<div style="display:grid;place-items:center;min-height:100vh">Memuat Moneyku...</div>`;
    return;
  }
  if (ctx.locked) {
    root.innerHTML = renderPinGate();
    document.getElementById("pin-unlock-form")?.addEventListener("submit", (e) => {
      e.preventDefault();
      const val = document.getElementById("pin-unlock-input").value;
      if (val === ctx.state.db.settings.pin_code) {
        sessionStorage.setItem("moneyku_pin_ok", "1");
        ctx.locked = false;
        render();
      } else {
        showToast("PIN salah");
      }
    });
    return;
  }
  root.innerHTML = `
    <div class="shell">
      ${renderSidebar()}
      <main class="main-area">
        ${renderMobileChrome()}
        ${renderCurrentPage()}
      </main>
    </div>
    ${renderModal()}
  `;
  bindEvents();
}

function bindEvents() {
  document.querySelectorAll("[data-nav]").forEach((el) =>
    el.addEventListener("click", () => navigate(el.dataset.nav))
  );
  document.querySelectorAll("[data-ym-delta]").forEach((el) =>
    el.addEventListener("click", () => {
      ctx.ym = shiftYm(ctx.ym, Number(el.dataset.ymDelta));
      refresh();
    })
  );

  // Quick opens
  ["btn-sidebar-catat", "btn-mobile-catat", "btn-open-catat", "btn-cal-add"].forEach((id) =>
    document.getElementById(id)?.addEventListener("click", () => {
      ctx.catatType = "expense";
      ctx.catatPrive = false;
      if (id === "btn-cal-add") ctx.catatDate = ctx.selectedDate;
      ctx.modal = "catat";
      render();
    })
  );
  document.getElementById("btn-sidebar-transfer")?.addEventListener("click", () => {
    ctx.catatType = "transfer";
    ctx.modal = "catat";
    render();
  });
  document.getElementById("btn-add-prive")?.addEventListener("click", () => {
    ctx.catatType = "expense";
    ctx.catatPrive = true;
    ctx.modal = "catat";
    render();
  });

  ["btn-mode-switch", "btn-mobile-mode", "btn-open-mode-switch"].forEach((id) =>
    document.getElementById(id)?.addEventListener("click", () => {
      ctx.modal = "mode";
      render();
    })
  );
  document.getElementById("btn-notif")?.addEventListener("click", () => {
    ctx.modal = "notif";
    render();
  });
  document.getElementById("btn-hide-bal")?.addEventListener("click", async () => {
    const s = { ...ctx.state.db.settings, balance_hidden: !ctx.state.db.settings.balance_hidden };
    await api.updateSettings(s);
    refresh();
  });

  // Search inputs
  ["dash-search", "tx-search"].forEach((id) => {
    const inp = document.getElementById(id);
    if (!inp) return;
    inp.addEventListener("input", (e) => {
      ctx.search = e.target.value;
      render();
      const restored = document.getElementById(id);
      if (restored) {
        restored.focus();
        restored.setSelectionRange(ctx.search.length, ctx.search.length);
      }
    });
  });

  // Tabs & filters
  document.querySelectorAll("[data-tx-filter]").forEach((el) =>
    el.addEventListener("click", () => { ctx.txFilter = el.dataset.txFilter; render(); })
  );
  document.querySelectorAll("[data-tx-period]").forEach((el) =>
    el.addEventListener("click", () => { ctx.txPeriod = el.dataset.txPeriod; render(); })
  );
  document.getElementById("tx-cat-filter")?.addEventListener("change", (e) => { ctx.txCatFilter = e.target.value; render(); });
  document.getElementById("tx-wal-filter")?.addEventListener("change", (e) => { ctx.txWalletFilter = e.target.value; render(); });
  document.querySelectorAll("[data-select-wallet]").forEach((el) =>
    el.addEventListener("click", () => { ctx.selectedWalletId = el.dataset.selectWallet; render(); })
  );
  document.querySelectorAll("[data-budget-tab]").forEach((el) =>
    el.addEventListener("click", () => { ctx.budgetTab = el.dataset.budgetTab; render(); })
  );
  document.querySelectorAll("[data-report-tab]").forEach((el) =>
    el.addEventListener("click", () => { ctx.reportTab = el.dataset.reportTab; render(); })
  );
  document.querySelectorAll("[data-cal-day]").forEach((el) =>
    el.addEventListener("click", () => { ctx.selectedDate = el.dataset.calDay; render(); })
  );
  document.querySelectorAll("[data-debt-tab]").forEach((el) =>
    el.addEventListener("click", () => { ctx.debtTab = el.dataset.debtTab; render(); })
  );
  document.querySelectorAll("[data-select-debt]").forEach((el) =>
    el.addEventListener("click", () => { ctx.selectedDebtId = el.dataset.selectDebt; render(); })
  );
  document.getElementById("btn-toggle-arch-debt")?.addEventListener("click", () => { ctx.showArchivedDebts = !ctx.showArchivedDebts; render(); });
  document.querySelectorAll("[data-split-tab]").forEach((el) =>
    el.addEventListener("click", () => { ctx.splitTab = el.dataset.splitTab; render(); })
  );
  document.querySelectorAll("[data-select-split]").forEach((el) =>
    el.addEventListener("click", () => { ctx.selectedSplitId = el.dataset.selectSplit; render(); })
  );
  document.querySelectorAll("[data-sub-tab]").forEach((el) =>
    el.addEventListener("click", () => { ctx.subTab = el.dataset.subTab; render(); })
  );

  // Modal opens
  const modalMap = {
    "btn-add-wallet": "wallet",
    "btn-add-goal": "goal",
    "btn-add-debt": "debt",
    "btn-add-split": "split",
    "btn-add-recurring": "recurring",
    "btn-add-installment": "installment",
    "btn-add-asset": "asset",
    "btn-add-inv": "inv",
    "btn-open-ocr": "ocr",
    "btn-ocr-modal": "ocr",
  };
  for (const [id, m] of Object.entries(modalMap)) {
    document.getElementById(id)?.addEventListener("click", () => { ctx.modal = m; render(); });
  }
  document.getElementById("btn-wallet-transfer")?.addEventListener("click", () => { ctx.catatType = "transfer"; ctx.modal = "catat"; render(); });
  document.getElementById("btn-close-modal")?.addEventListener("click", () => { ctx.modal = null; render(); });
  document.getElementById("modal-bg")?.addEventListener("click", (e) => {
    if (e.target.id === "modal-bg") { ctx.modal = null; render(); }
  });

  // Switch workspace mode
  document.querySelectorAll("[data-switch-mode]").forEach((el) =>
    el.addEventListener("click", () => {
      ctx.mode = el.dataset.switchMode;
      localStorage.setItem("moneyku_mode", ctx.mode);
      ctx.modal = null;
      ctx.route = "/dashboard";
      refresh();
      showToast(`Mode beralih ke ${ctx.mode}`);
    })
  );

  // Catat drawer events
  document.querySelectorAll("[data-catat-type]").forEach((el) =>
    el.addEventListener("click", () => { ctx.catatType = el.dataset.catatType; render(); })
  );
  document.querySelectorAll("[data-op]").forEach((el) =>
    el.addEventListener("click", () => {
      const inp = document.getElementById("catat-expr");
      if (inp) { inp.value += el.dataset.op; inp.focus(); }
    })
  );
  document.getElementById("btn-eval-expr")?.addEventListener("click", async () => {
    const inp = document.getElementById("catat-expr");
    if (!inp) return;
    const res = await api.evalMath(inp.value);
    if (res.ok) inp.value = String(res.value);
    else showToast(res.error || "Ekspresi tidak valid");
  });
  document.getElementById("btn-voice-dictate")?.addEventListener("click", () => {
    const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if (!SR) return showToast("Browser tidak mendukung Web Speech API");
    const rec = new SR();
    rec.lang = "id-ID";
    rec.onresult = (ev) => {
      const text = ev.results[0][0].transcript;
      const numMatch = text.match(/\d[\d.]*/);
      if (numMatch) document.getElementById("catat-expr").value = numMatch[0].replace(/\./g, "");
      document.getElementById("catat-desc").value = text;
      showToast(`Dikte: "${text}"`);
    };
    rec.start();
  });

  const submitCatat = async (keepOpen) => {
    const expr = document.getElementById("catat-expr").value;
    const evalRes = await api.evalMath(expr);
    if (!evalRes.ok || evalRes.value <= 0) return showToast("Nominal harus lebih dari 0");
    await api.createTx({
      tx_type: ctx.catatType,
      amount: evalRes.value,
      description: document.getElementById("catat-desc").value,
      category_id: document.getElementById("catat-cat")?.value || null,
      wallet_id: document.getElementById("catat-wal").value,
      to_wallet_id: document.getElementById("catat-to-wal")?.value || null,
      date: document.getElementById("catat-date")?.value || ctx.catatDate,
      notes: document.getElementById("catat-notes").value,
      mode: ctx.mode,
      is_prive: Boolean(document.getElementById("catat-prive")?.checked),
    });
    showToast("Transaksi tersimpan!");
    if (!keepOpen) ctx.modal = null;
    refresh();
  };
  document.getElementById("catat-form")?.addEventListener("submit", (e) => { e.preventDefault(); submitCatat(false); });
  document.getElementById("btn-save-more")?.addEventListener("click", () => submitCatat(true));

  // OCR form
  document.getElementById("ocr-form")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    const raw = document.getElementById("ocr-text").value;
    const res = await api.savvyOcr(raw);
    ctx.catatType = "expense";
    ctx.modal = "catat";
    render();
    document.getElementById("catat-expr").value = String(res.amount || 0);
    document.getElementById("catat-desc").value = res.merchant;
    if (document.getElementById("catat-cat")) document.getElementById("catat-cat").value = res.suggested_category_id;
    showToast("Struk terbaca! Periksa lalu klik Simpan.");
  });

  // Generic create modals
  document.getElementById("generic-modal-form")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    const m = ctx.modal;
    if (m === "wallet") {
      await api.createWallet({
        name: document.getElementById("f-name").value,
        kind: document.getElementById("f-kind").value,
        balance: Number(document.getElementById("f-bal").value),
        mode: ctx.mode,
      });
    } else if (m === "goal") {
      await api.createGoal({
        name: document.getElementById("f-name").value,
        icon: document.getElementById("f-icon").value || "🎯",
        target_amount: Number(document.getElementById("f-target").value),
        deadline: document.getElementById("f-date").value,
        mode: ctx.mode,
      });
    } else if (m === "debt") {
      await api.createDebt({
        debt_type: document.getElementById("f-dtype").value,
        person_name: document.getElementById("f-name").value,
        amount: Number(document.getElementById("f-amt").value),
        description: document.getElementById("f-desc").value,
        mode: ctx.mode,
      });
    } else if (m === "split") {
      await api.createSplit({
        label: document.getElementById("f-name").value,
        total: Number(document.getElementById("f-amt").value),
        participants: document.getElementById("f-parts").value.split(","),
      });
    } else if (m === "recurring") {
      await api.createRecurring({
        name: document.getElementById("f-name").value,
        tx_type: document.getElementById("f-type").value,
        amount: Number(document.getElementById("f-amt").value),
        frequency: "monthly",
        next_date: document.getElementById("f-date").value,
        mode: ctx.mode,
      });
    } else if (m === "installment") {
      await api.createInstallment({
        name: document.getElementById("f-name").value,
        total_amount: Number(document.getElementById("f-amt").value),
        total_months: Number(document.getElementById("f-months").value),
      });
    } else if (m === "asset") {
      await api.createAsset({
        name: document.getElementById("f-name").value,
        category: document.getElementById("f-cat").value,
        purchase_price: Number(document.getElementById("f-buy").value),
        current_value: Number(document.getElementById("f-val").value),
        mode: ctx.mode,
      });
    } else if (m === "inv") {
      await api.createInvestment({
        name: document.getElementById("f-name").value,
        symbol: document.getElementById("f-sym").value,
        asset_type: document.getElementById("f-type").value,
        quantity: Number(document.getElementById("f-qty").value),
        avg_buy_price: Number(document.getElementById("f-avg").value),
        current_price: Number(document.getElementById("f-cur").value),
        mode: ctx.mode,
      });
    }
    ctx.modal = null;
    showToast("Berhasil disimpan!");
    refresh();
  });

  // Mutations across pages
  document.querySelectorAll("[data-del-tx]").forEach((el) =>
    el.addEventListener("click", async () => { await api.deleteTx(el.dataset.delTx); showToast("Transaksi dihapus"); refresh(); })
  );
  document.querySelectorAll("[data-del-wallet]").forEach((el) =>
    el.addEventListener("click", async () => { await api.deleteWallet(el.dataset.delWallet); showToast("Dompet dihapus"); refresh(); })
  );
  document.querySelectorAll("[data-adjust-wallet]").forEach((el) =>
    el.addEventListener("click", async () => {
      const val = prompt("Masukkan saldo baru (Rp):");
      if (val !== null && !isNaN(Number(val))) {
        await api.updateWallet(el.dataset.adjustWallet, { balance: Number(val) });
        showToast("Saldo disesuaikan");
        refresh();
      }
    })
  );
  document.querySelectorAll("[data-edit-budget]").forEach((el) =>
    el.addEventListener("click", async () => {
      const val = prompt("Batas anggaran bulanan (Rp):", el.dataset.cur);
      if (val !== null && !isNaN(Number(val))) {
        const [y, m] = ctx.ym.split("-").map(Number);
        await api.upsertBudget({ category_id: el.dataset.editBudget, amount: Number(val), month: m, year: y, group: el.dataset.grp, mode: ctx.mode });
        showToast("Anggaran diperbarui");
        refresh();
      }
    })
  );
  document.getElementById("btn-copy-budget")?.addEventListener("click", async () => {
    const [y, m] = ctx.ym.split("-").map(Number);
    await api.copyPrevBudgets({ month: m, year: y, mode: ctx.mode });
    showToast("Anggaran disalin!");
    refresh();
  });
  document.getElementById("btn-add-cat")?.addEventListener("click", async () => {
    const name = prompt("Nama kategori baru:");
    if (name) {
      await api.createCategory({ name, tx_type: ctx.budgetTab, icon: "🏷️" });
      showToast("Kategori ditambahkan");
      refresh();
    }
  });
  document.getElementById("btn-save-note")?.addEventListener("click", async () => {
    await api.saveNote(ctx.ym, document.getElementById("report-note-input").value);
    showToast("Catatan evaluasi disimpan!");
  });
  document.querySelectorAll("[data-contrib-goal]").forEach((el) =>
    el.addEventListener("click", async () => {
      const amt = prompt("Tambah tabungan ke target (Rp):", "500000");
      if (amt && Number(amt) > 0) {
        await api.contributeGoal(el.dataset.contribGoal, Number(amt));
        showToast("Tabungan target bertambah!");
        refresh();
      }
    })
  );
  document.querySelectorAll("[data-lock-goal]").forEach((el) =>
    el.addEventListener("click", async () => { await api.toggleGoalLock(el.dataset.lockGoal); refresh(); })
  );
  document.querySelectorAll("[data-pay-debt]").forEach((el) =>
    el.addEventListener("click", async () => {
      const amt = prompt("Nominal pembayaran (Rp):", "100000");
      if (amt && Number(amt) > 0) {
        await api.payDebt(el.dataset.payDebt, { amount: Number(amt) });
        showToast("Pembayaran dicatat!");
        refresh();
      }
    })
  );
  document.querySelectorAll("[data-arch-debt]").forEach((el) =>
    el.addEventListener("click", async () => { await api.archiveDebt(el.dataset.archDebt); refresh(); })
  );
  document.querySelectorAll("[data-toggle-split]").forEach((el) =>
    el.addEventListener("click", async () => { await api.toggleSplitMember(el.dataset.toggleSplit, Number(el.dataset.idx)); refresh(); })
  );
  document.querySelectorAll("[data-toggle-rec]").forEach((el) =>
    el.addEventListener("click", async () => { await api.toggleRecurring(el.dataset.toggleRec); refresh(); })
  );
  document.querySelectorAll("[data-pay-inst]").forEach((el) =>
    el.addEventListener("click", async () => { await api.payInstallment(el.dataset.payInst); showToast("Cicilan dibayar 1 bulan!"); refresh(); })
  );
  document.getElementById("btn-use-shield")?.addEventListener("click", async () => {
    const r = await api.useShield();
    showToast(r.ok ? "Perisai digunakan! Streak +1" : "Perisai habis");
    refresh();
  });
  document.getElementById("btn-toggle-nospend")?.addEventListener("click", async () => {
    await api.toggleNoSpend(new Date().toISOString().slice(0, 10));
    refresh();
  });
  document.getElementById("savvy-chat-form")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    const msg = document.getElementById("savvy-input").value;
    await api.savvyChat(msg);
    refresh();
  });
  document.querySelectorAll("[data-savvy-prompt]").forEach((el) =>
    el.addEventListener("click", async () => { await api.savvyChat(el.dataset.savvyPrompt); refresh(); })
  );
  document.getElementById("savvy-mem-form")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    await api.addMemory(document.getElementById("mem-input").value);
    refresh();
  });
  document.querySelectorAll("[data-del-mem]").forEach((el) =>
    el.addEventListener("click", async () => { await api.deleteMemory(el.dataset.delMem); refresh(); })
  );
  document.querySelectorAll("[data-approve-tx]").forEach((el) =>
    el.addEventListener("click", async () => { await api.approveTx(el.dataset.approveTx); showToast("Disetujui!"); refresh(); })
  );
  document.querySelectorAll("[data-reject-tx]").forEach((el) =>
    el.addEventListener("click", async () => { await api.rejectTx(el.dataset.rejectTx); showToast("Ditolak"); refresh(); })
  );
  document.getElementById("btn-read-notifs")?.addEventListener("click", async () => {
    await api.readNotifications();
    ctx.modal = null;
    refresh();
  });
  document.getElementById("settings-form")?.addEventListener("submit", async (e) => {
    e.preventDefault();
    const cur = ctx.state.db.settings;
    await api.updateSettings({
      ...cur,
      full_name: document.getElementById("set-name").value,
      email: document.getElementById("set-email").value,
      theme: document.getElementById("set-theme").value,
      payday: Number(document.getElementById("set-payday").value) || 25,
      budget_alert: document.getElementById("set-alert").checked,
      pin_enabled: document.getElementById("set-pin-on").checked,
      pin_code: document.getElementById("set-pin-code").value || "123456",
    });
    showToast("Pengaturan disimpan!");
    refresh();
  });
  document.getElementById("btn-lock-now")?.addEventListener("click", () => {
    sessionStorage.removeItem("moneyku_pin_ok");
    ctx.locked = true;
    render();
  });
  document.getElementById("btn-reset-demo")?.addEventListener("click", async () => {
    await api.resetAll();
    showToast("Data demo direset!");
    refresh();
  });
}

// Global keyboard shortcuts (N = Catat, / = Search, Escape = Close)
window.addEventListener("keydown", (e) => {
  if (["INPUT", "TEXTAREA", "SELECT"].includes(document.activeElement?.tagName)) return;
  if (e.key === "n" || e.key === "N") {
    e.preventDefault();
    ctx.catatType = "expense";
    ctx.modal = "catat";
    render();
  } else if (e.key === "/") {
    e.preventDefault();
    document.getElementById("dash-search")?.focus() || document.getElementById("tx-search")?.focus();
  } else if (e.key === "Escape" && ctx.modal) {
    ctx.modal = null;
    render();
  }
});
window.addEventListener("popstate", () => {
  ctx.route = window.location.pathname === "/" ? "/dashboard" : window.location.pathname;
  render();
});

refresh();
