import { esc, fmtRp, fmtSignedRp, mascotSvg } from "./components.js";

export function renderApprovals(ctx) {
  const { state, mode } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const pending = db.transactions.filter((t) => t.mode === mode && t.approval_status === "pending");
  const title = mode === "couple" ? "Perlu Dikonfirmasi Pasangan" : "Persetujuan Transaksi Bisnis";

  return `
    <div class="topbar">
      <h1 class="page-title">${title}</h1>
    </div>
    <div class="glass-card">
      ${
        pending.length
          ? pending
              .map(
                (t) => `<div class="tx-row" style="justify-content:space-between;flex-wrap:wrap">
                  <div style="display:flex;align-items:center;gap:12px">
                    <span class="tx-icon">⏳</span>
                    <div>
                      <div class="tx-title">${esc(t.description)}</div>
                      <div class="tx-sub">Diajukan oleh ${esc(t.submitted_by)} · ${esc(t.date)} · ${esc(t.notes || "-")}</div>
                    </div>
                  </div>
                  <div style="display:flex;align-items:center;gap:10px">
                    <strong class="num">${fmtSignedRp(t.amount, t.tx_type, hidden)}</strong>
                    <button class="pill-btn solid" data-approve-tx="${esc(t.id)}">✓ Setujui</button>
                    <button class="pill-btn" data-reject-tx="${esc(t.id)}">✕ Tolak</button>
                  </div>
                </div>`
              )
              .join("")
          : `<div style="padding:28px;text-align:center;color:var(--mute)">Semua transaksi sudah dikonfirmasi.</div>`
      }
    </div>
  `;
}

export function renderTeam(ctx) {
  const { state, mode } = ctx;
  const { db } = state;
  if (mode === "couple") {
    return `
      <div class="topbar"><h1 class="page-title">Ruang Couple · ${esc(db.couple.name)}</h1></div>
      <div class="grid-2">
        <div class="glass-card hero">
          <div class="kicker">Kode Undangan Pasangan</div>
          <div class="metric-big num" style="letter-spacing:0.12em">${esc(db.couple.invite_code)}</div>
          <div style="font-size:12px;color:var(--mute);margin-top:8px">Aktif hingga ${esc(db.couple.expires_at)}</div>
        </div>
        <div class="glass-card">
          <strong style="display:block;margin-bottom:10px">Anggota Ruang (${db.couple.members.length})</strong>
          ${db.couple.members
            .map(
              (m) => `<div class="tx-row">
                <span class="tx-icon">${esc(m.avatar)}</span>
                <div class="tx-meta">
                  <div class="tx-title">${esc(m.name)}</div>
                  <div class="tx-sub">${esc(m.role)}</div>
                </div>
              </div>`
            )
            .join("")}
        </div>
      </div>
    `;
  }

  return `
    <div class="topbar"><h1 class="page-title">Tim & Peran · ${esc(db.business.name)}</h1></div>
    <div class="grid-2">
      <div class="glass-card hero">
        <div class="kicker">Paket Organisasi</div>
        <div class="metric-big">${esc(db.business.tier)}</div>
        <div style="font-size:12px;color:var(--mute);margin-top:8px">Aktif s/d ${esc(db.business.expires_at)} · Mata uang ${esc(db.business.currency)}</div>
      </div>
      <div class="glass-card">
        <strong style="display:block;margin-bottom:10px">Anggota Tim (${db.business.members.length})</strong>
        ${db.business.members
          .map(
            (m) => `<div class="tx-row">
              <span class="tx-icon">👤</span>
              <div class="tx-meta">
                <div class="tx-title">${esc(m.name)}</div>
                <div class="tx-sub">${esc(m.email)}</div>
              </div>
              <span class="nav-badge">${esc(m.role)}</span>
            </div>`
          )
          .join("")}
      </div>
    </div>
  `;
}

export function renderPrive(ctx) {
  const { state } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const prives = db.transactions.filter((t) => t.mode === "business" && t.is_prive);
  return `
    <div class="topbar">
      <h1 class="page-title">Prive Pemilik</h1>
      <div class="topbar-right">
        <button class="pill-btn solid" id="btn-add-prive">+ Catat Prive</button>
      </div>
    </div>
    <div class="glass-card">
      ${
        prives.length
          ? prives
              .map(
                (t) => `<div class="tx-row">
                  <span class="tx-icon">🔁</span>
                  <div class="tx-meta"><div class="tx-title">${esc(t.description)}</div><div class="tx-sub">${esc(t.date)}</div></div>
                  <strong class="num neg">−${fmtRp(t.amount, hidden)}</strong>
                </div>`
              )
              .join("")
          : `<div style="padding:28px;text-align:center;color:var(--mute)">Belum ada penarikan prive pemilik bulan ini.</div>`
      }
    </div>
  `;
}

export function renderSettings(ctx) {
  const { state } = ctx;
  const s = state.db.settings;
  return `
    <div class="topbar">
      <h1 class="page-title">Pengaturan</h1>
    </div>
    <div class="grid-2">
      <div class="glass-card">
        <strong style="display:block;margin-bottom:14px">Akun & Profil</strong>
        <form id="settings-form" style="display:flex;flex-direction:column;gap:12px">
          <div class="field"><label>Nama Lengkap</label><input id="set-name" class="input-glass" value="${esc(s.full_name)}" /></div>
          <div class="field"><label>Email</label><input id="set-email" class="input-glass" value="${esc(s.email)}" /></div>
          <div class="grid-2">
            <div class="field"><label>Tema Glassmorphism</label>
              <select id="set-theme" class="input-glass">
                <option value="glass-dark" ${s.theme === "glass-dark" ? "selected" : ""}>Glass Dark</option>
                <option value="glass-light" ${s.theme === "glass-light" ? "selected" : ""}>Glass Light</option>
              </select>
            </div>
            <div class="field"><label>Tanggal Gajian (Siklus)</label>
              <input id="set-payday" type="number" min="1" max="31" class="input-glass" value="${s.payday}" />
            </div>
          </div>
          <div style="display:flex;gap:16px;flex-wrap:wrap;margin-top:4px;font-size:13px">
            <label><input type="checkbox" id="set-alert" ${s.budget_alert ? "checked" : ""} /> Peringatan lewat anggaran</label>
            <label><input type="checkbox" id="set-pin-on" ${s.pin_enabled ? "checked" : ""} /> Aktifkan Kunci PIN</label>
          </div>
          <div class="field"><label>Kode PIN (6 digit)</label><input id="set-pin-code" maxlength="6" class="input-glass" value="${esc(s.pin_code)}" /></div>
          <button type="submit" class="btn-primary-glass" style="margin-top:6px">💾 Simpan Pengaturan</button>
        </form>
      </div>

      <div class="glass-card" style="display:flex;flex-direction:column;gap:14px">
        <strong>Keamanan & Data</strong>
        <div class="glass-card hero">
          <div style="display:flex;justify-content:space-between;align-items:center">
            <div>
              <strong>Moneyku ${esc(s.plan)} Aktif</strong>
              <div style="font-size:12px;color:var(--mute)">Semua fitur Personal, Couple, Bisnis & Savvy AI aktif</div>
            </div>
            ${mascotSvg(state.report.savvy_level)}
          </div>
        </div>
        <a class="pill-btn" href="/api/export/csv" download>⬇ Ekspor Semua Transaksi (CSV)</a>
        ${s.pin_enabled ? `<button class="pill-btn" id="btn-lock-now">🔒 Kunci Aplikasi Sekarang</button>` : ""}
        <button class="pill-btn" id="btn-reset-demo" style="color:var(--neg)">↺ Reset Data Demo ke Awal</button>
      </div>
    </div>
  `;
}

export function renderExplore(ctx) {
  const { state, mode } = ctx;
  const { db, report } = state;
  const items = [
    ["/transactions", "↕️", "Transaksi"],
    ["/budget", "🥧", "Anggaran & Kategori"],
    ["/calendar", "📅", "Kalender"],
    ["/goals", "🎯", "Target"],
    ["/debts", "🤝", "Hutang & Piutang"],
    ["/patungan", "👥", "Patungan"],
    ["/subscriptions", "🔁", "Rutin & Cicilan"],
    ["/assets", "💎", "Aset"],
    ["/streak", "🔥", "Streak & Level"],
    ["/savvy", "✨", "Savvy AI"],
    ["/settings", "⚙️", "Pengaturan"],
  ];
  if (mode === "couple") items.unshift(["/couple/review", "✅", "Konfirmasi Pasangan"], ["/couple/team", "💑", "Ruang Couple"]);
  if (mode === "business") items.unshift(["/business/approvals", "✅", "Persetujuan"], ["/business/team", "🏢", "Tim & Peran"], ["/business/prive", "🔁", "Prive Pemilik"]);

  return `
    <div class="topbar"><h1 class="page-title">Jelajah Semua Fitur</h1></div>
    <div class="glass-card" style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px;margin-bottom:16px">
      <div style="display:flex;align-items:center;gap:12px">
        ${mascotSvg(report.savvy_level)}
        <div><strong>${esc(db.settings.full_name)}</strong><div style="font-size:12px;color:var(--mute)">${esc(db.settings.plan)} · 🔥 ${db.streak.current_streak} hari · ${esc(report.savvy_stage)}</div></div>
      </div>
      <button class="pill-btn solid" id="btn-open-mode-switch">Ganti Mode (${esc(mode)})</button>
    </div>
    <div class="grid-3">
      ${items
        .map(
          ([path, ic, label]) => `<button class="glass-card" data-nav="${path}" style="text-align:left;display:flex;align-items:center;gap:12px">
            <span class="tx-icon">${ic}</span>
            <strong>${label}</strong>
          </button>`
        )
        .join("")}
    </div>
  `;
}
