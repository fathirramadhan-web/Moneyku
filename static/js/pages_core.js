import { api } from "./api.js";
import {
  cashflowBarsHtml,
  esc,
  fmtRp,
  mascotSvg,
  shiftYm,
  showToast,
  sparklineSvg,
  txListHtml,
  ymLabel,
} from "./components.js";

export function renderDashboard(ctx) {
  const { state, mode, ym, txFilter, search, openCatat } = ctx;
  const { db, report } = state;
  const hidden = db.settings.balance_hidden;

  const modeWallets = db.wallets.filter((w) => w.mode === mode);
  const modeTxs = db.transactions.filter(
    (t) => t.mode === mode && t.approval_status === "approved" && t.date.startsWith(ym)
  );
  const filteredTxs = modeTxs.filter((t) => {
    if (txFilter !== "all" && t.tx_type !== txFilter) return false;
    if (search && !`${t.description} ${t.notes}`.toLowerCase().includes(search.toLowerCase())) return false;
    return true;
  });

  const budgetPct = report.total_budget > 0 ? Math.min(100, Math.round((report.monthly_expense / report.total_budget) * 100)) : 0;
  const upcoming = db.recurrings.filter((r) => r.mode === mode && r.is_active).slice(0, 4);

  return `
    <div class="topbar">
      <div>
        <h1 class="page-title">${mode === "couple" ? esc(db.couple.name) : mode === "business" ? esc(db.business.name) : "Beranda"}</h1>
      </div>
      <div class="topbar-right">
        <div class="seg">
          <button data-ym-delta="-1">‹</button>
          <button class="active">${esc(ymLabel(ym))}</button>
          <button data-ym-delta="1">›</button>
        </div>
        <div class="search-glass">
          <span>🔍</span>
          <input id="dash-search" value="${esc(search)}" placeholder="Cari transaksi... (/)" />
        </div>
        <button class="pill-btn" data-nav="/streak">🔥 ${db.streak.current_streak} hari</button>
        <button class="icon-btn" id="btn-notif" title="Notifikasi">🔔</button>
      </div>
    </div>

    <div class="glass-card" style="display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:12px;margin-bottom:16px;padding:14px 18px">
      <div style="display:flex;align-items:center;gap:12px">
        ${mascotSvg(report.savvy_level)}
        <div>
          <div style="font-weight:700;font-size:15px">Rapor Keuangan · ${esc(report.savvy_stage)} (Lv.${report.savvy_level})</div>
          <div style="font-size:12px;color:var(--mute)">Skor kesehatan ${report.score}/100 (${esc(report.grade)}) · Kekayaan bersih ${fmtRp(report.net_worth, hidden)}</div>
        </div>
      </div>
      <button class="pill-btn solid" data-nav="/reports">Lihat Rapor →</button>
    </div>

    <div class="grid-3">
      <div class="glass-card hero">
        <div class="kicker">Pengeluaran ${esc(ymLabel(ym))}</div>
        <div class="metric-big num">${fmtRp(report.monthly_expense, hidden)}</div>
        <div class="progress-track"><div class="progress-fill ${budgetPct >= 100 ? "over" : ""}" style="width:${budgetPct}%"></div></div>
        <div style="display:flex;justify-content:space-between;margin-top:10px;font-size:12px;color:var(--mute)">
          <span>dari ${fmtRp(report.total_budget, hidden)}</span>
          <span class="pos">Aman ${fmtRp(report.daily_safe_spend, hidden)}/hari</span>
        </div>
      </div>
      <div class="glass-card">
        <div class="kicker">Pemasukan</div>
        <div class="metric-big num pos">+${fmtRp(report.monthly_income, hidden)}</div>
        <div style="margin-top:18px;font-size:12px;color:var(--mute)">${modeTxs.filter((t) => t.tx_type === "income").length} transaksi masuk</div>
      </div>
      <div class="glass-card">
        <div class="kicker">Arus Bersih</div>
        <div class="metric-big num ${report.net_cashflow >= 0 ? "pos" : "neg"}">${report.net_cashflow >= 0 ? "+" : ""}${fmtRp(report.net_cashflow, hidden)}</div>
        <div style="margin-top:18px;font-size:12px;color:var(--mute)">Tabungan ${report.savings_rate_pct}% dari pemasukan</div>
      </div>
    </div>

    <div class="grid-dash">
      <div class="glass-card">
        <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap">
          <strong style="font-size:17px">Transaksi terakhir</strong>
          <div class="seg">
            ${[["all", "Semua"], ["expense", "Keluar"], ["income", "Masuk"], ["transfer", "Transfer"]]
              .map(([k, l]) => `<button class="${txFilter === k ? "active" : ""}" data-tx-filter="${k}">${l}</button>`)
              .join("")}
          </div>
        </div>
        ${txListHtml(filteredTxs.slice(0, 8), db, hidden)}
        <div style="margin-top:10px;text-align:right">
          <button class="pill-btn" data-nav="/transactions">Lihat semua (${modeTxs.length}) →</button>
        </div>
      </div>

      <div style="display:flex;flex-direction:column;gap:16px">
        <div class="glass-card">
          <div style="display:flex;justify-content:space-between;align-items:center">
            <strong style="font-size:16px">Dompet</strong>
            <button class="pill-btn" data-nav="/wallets">Kelola</button>
          </div>
          <div class="wallet-stack">
            ${modeWallets
              .slice(0, 3)
              .map(
                (w, idx) => `<div class="wallet-mini-card" style="top:${idx * 42}px;background:linear-gradient(135deg,${w.color}cc,rgba(15,23,42,0.85))">
                  <span>${esc(w.icon)} ${esc(w.name)}</span>
                  <span class="num">${fmtRp(w.balance, hidden)}</span>
                </div>`
              )
              .join("")}
          </div>
        </div>

        <div class="glass-card">
          <div style="display:flex;justify-content:space-between;align-items:center">
            <strong style="font-size:16px">Jatuh tempo</strong>
            <button class="pill-btn" data-nav="/subscriptions">Rutin</button>
          </div>
          <div style="margin-top:10px;display:flex;flex-direction:column;gap:8px">
            ${
              upcoming.length
                ? upcoming
                    .map(
                      (r) => `<div style="display:flex;justify-content:space-between;font-size:13px">
                        <span>${esc(r.name)} <small style="color:var(--mute)">(${esc(r.next_date)})</small></span>
                        <strong class="num">${fmtRp(r.amount, hidden)}</strong>
                      </div>`
                    )
                    .join("")
                : `<div style="font-size:13px;color:var(--mute)">Tidak ada tagihan aktif.</div>`
            }
          </div>
        </div>
      </div>
    </div>
  `;
}

export function renderWallets(ctx) {
  const { state, mode, selectedWalletId } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const wallets = db.wallets.filter((w) => w.mode === mode);
  const selected = wallets.find((w) => w.id === selectedWalletId) || wallets[0];
  const total = wallets.filter((w) => !w.exclude_from_balance).reduce((a, w) => a + w.balance, 0);
  const wTxs = selected ? db.transactions.filter((t) => t.wallet_id === selected.id || t.to_wallet_id === selected.id) : [];

  return `
    <div class="topbar">
      <h1 class="page-title">Dompet</h1>
      <div class="topbar-right">
        <button class="pill-btn solid" id="btn-add-wallet">+ Tambah Dompet</button>
      </div>
    </div>
    <div class="grid-dash" style="margin-top:0">
      <div>
        <div class="glass-card" style="margin-bottom:16px">
          <div class="kicker">${wallets.length} dompet · total saldo tercatat</div>
          <div class="metric-big num">${fmtRp(total, hidden)}</div>
        </div>
        <div class="grid-2">
          ${wallets
            .map(
              (w) => `<button class="glass-card" data-select-wallet="${esc(w.id)}" style="text-align:left;border-color:${
                selected?.id === w.id ? "var(--lime)" : "var(--glass-border)"
              };background:linear-gradient(135deg,${w.color}33,var(--glass))">
                <div style="display:flex;justify-content:space-between;align-items:center">
                  <span style="font-weight:700">${esc(w.icon)} ${esc(w.name)}</span>
                  <span class="pill-btn" style="padding:3px 9px;font-size:11px">${esc(w.kind)}</span>
                </div>
                <div class="metric-big num" style="font-size:24px;margin-top:14px">${fmtRp(w.balance, hidden)}</div>
                ${
                  w.credit_limit
                    ? `<div style="font-size:11px;color:var(--mute);margin-top:6px">Limit ${fmtRp(w.credit_limit, hidden)} · Jatuh tempo tgl ${w.due_date || 25}</div>`
                    : ""
                }
              </button>`
            )
            .join("")}
        </div>
      </div>

      <div class="glass-card">
        ${
          selected
            ? `
          <div style="display:flex;justify-content:space-between;align-items:center">
            <strong style="font-size:18px">${esc(selected.icon)} ${esc(selected.name)}</strong>
            <button class="icon-btn" data-del-wallet="${esc(selected.id)}" title="Hapus dompet">🗑️</button>
          </div>
          <div class="metric-big num">${fmtRp(selected.balance, hidden)}</div>
          ${sparklineSvg([selected.initial_balance, selected.initial_balance * 1.04, selected.balance * 0.92, selected.balance])}
          <div style="display:flex;gap:8px;margin-top:12px">
            <button class="pill-btn solid" id="btn-wallet-transfer">⇄ Transfer</button>
            <button class="pill-btn" data-adjust-wallet="${esc(selected.id)}">⚖️ Sesuaikan saldo</button>
          </div>
          <div style="margin-top:18px;font-weight:700;font-size:14px">Aktivitas ${esc(selected.name)}</div>
          ${txListHtml(wTxs.slice(0, 6), db, hidden)}
        `
            : `<div style="color:var(--mute)">Belum ada dompet.</div>`
        }
      </div>
    </div>
  `;
}

export function renderTransactions(ctx) {
  const { state, mode, ym, txFilter, search, txPeriod, txCatFilter, txWalletFilter } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const modeTxs = db.transactions.filter((t) => {
    if (t.mode !== mode) return false;
    if (txPeriod === "month" && !t.date.startsWith(ym)) return false;
    if (txPeriod === "today" && t.date !== new Date().toISOString().slice(0, 10)) return false;
    if (txFilter !== "all" && t.tx_type !== txFilter) return false;
    if (txCatFilter !== "all" && t.category_id !== txCatFilter) return false;
    if (txWalletFilter !== "all" && t.wallet_id !== txWalletFilter) return false;
    if (search && !`${t.description} ${t.notes}`.toLowerCase().includes(search.toLowerCase())) return false;
    return true;
  });

  const totalIn = modeTxs.filter((t) => t.tx_type === "income").reduce((a, t) => a + t.amount, 0);
  const totalOut = modeTxs.filter((t) => t.tx_type === "expense").reduce((a, t) => a + t.amount, 0);

  return `
    <div class="topbar">
      <h1 class="page-title">Transaksi <small style="font-size:14px;color:var(--mute)">${modeTxs.length} transaksi</small></h1>
      <div class="topbar-right">
        <div class="search-glass">
          <span>🔍</span>
          <input id="tx-search" value="${esc(search)}" placeholder="Cari deskripsi, catatan..." />
        </div>
        <a class="pill-btn" href="/api/export/csv" download>⬇ Ekspor CSV</a>
        <button class="pill-btn solid" id="btn-open-catat">+ Catat</button>
      </div>
    </div>

    <div class="glass-card" style="margin-bottom:16px;display:flex;flex-wrap:wrap;gap:10px;align-items:center;justify-content:space-between">
      <div class="seg">
        ${[["today", "Hari ini"], ["month", ymLabel(ym)], ["all", "Semua"]]
          .map(([k, l]) => `<button class="${txPeriod === k ? "active" : ""}" data-tx-period="${k}">${esc(l)}</button>`)
          .join("")}
      </div>
      <div class="seg">
        ${[["all", "Semua"], ["expense", "Keluar"], ["income", "Masuk"], ["transfer", "Transfer"]]
          .map(([k, l]) => `<button class="${txFilter === k ? "active" : ""}" data-tx-filter="${k}">${l}</button>`)
          .join("")}
      </div>
      <select id="tx-cat-filter" class="input-glass" style="width:auto">
        <option value="all">Semua Kategori</option>
        ${db.categories.map((c) => `<option value="${esc(c.id)}" ${txCatFilter === c.id ? "selected" : ""}>${esc(c.icon)} ${esc(c.name)}</option>`).join("")}
      </select>
      <select id="tx-wal-filter" class="input-glass" style="width:auto">
        <option value="all">Semua Dompet</option>
        ${db.wallets.filter((w) => w.mode === mode).map((w) => `<option value="${esc(w.id)}" ${txWalletFilter === w.id ? "selected" : ""}>${esc(w.name)}</option>`).join("")}
      </select>
      <div class="num" style="margin-left:auto;font-size:13px">
        <span class="pos">+${fmtRp(totalIn, hidden)}</span> · <span class="neg">−${fmtRp(totalOut, hidden)}</span>
      </div>
    </div>

    <div class="glass-card">
      ${txListHtml(modeTxs, db, hidden, { allowDelete: true })}
    </div>
  `;
}
