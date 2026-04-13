import {
  cashflowBarsHtml,
  donutHtml,
  esc,
  fmtRp,
  shiftYm,
  txListHtml,
  ymLabel,
} from "./components.js";

export function renderBudget(ctx) {
  const { state, mode, ym, budgetTab } = ctx;
  const { db, report } = state;
  const hidden = db.settings.balance_hidden;
  const [y, m] = ym.split("-").map(Number);

  const cats = db.categories.filter((c) => c.tx_type === budgetTab && !c.parent_id);
  const txs = db.transactions.filter(
    (t) => t.mode === mode && t.tx_type === budgetTab && t.date.startsWith(ym)
  );
  const budgets = db.budgets.filter((b) => b.mode === mode && b.month === m && b.year === y);

  const totalBudget = budgets.reduce((a, b) => a + b.amount, 0);
  const spent = txs.reduce((a, t) => a + t.amount, 0);
  const remain = Math.max(0, totalBudget - spent);

  const groups = [
    ["needs", "Kebutuhan · 50%"],
    ["wants", "Keinginan · 30%"],
    ["savings", "Tabungan · 20%"],
  ];

  const renderGroupRows = (groupKey) => {
    const gc = cats.filter((c) => c.budget_group === groupKey || budgetTab === "income");
    if (!gc.length) return "";
    return gc
      .map((c) => {
        const b = budgets.find((x) => x.category_id === c.id);
        const limit = b ? b.amount : 0;
        const used = txs.filter((t) => t.category_id === c.id).reduce((a, t) => a + t.amount, 0);
        const pct = limit > 0 ? Math.min(100, Math.round((used / limit) * 100)) : 0;
        const over = limit > 0 && used > limit;
        const subs = db.categories.filter((s) => s.parent_id === c.id);
        return `<div style="padding:12px 0;border-bottom:1px solid var(--glass-border)">
          <div style="display:flex;align-items:center;gap:12px;justify-content:space-between;flex-wrap:wrap">
            <div style="display:flex;align-items:center;gap:10px">
              <span class="tx-icon">${esc(c.icon)}</span>
              <div>
                <strong>${esc(c.name)}</strong>
                <div style="font-size:12px;color:var(--mute)">${subs.length ? `${subs.length} subkategori · ` : ""}${limit > 0 ? `${pct}% dari ${fmtRp(limit, hidden)}` : "Belum ada batas"}</div>
              </div>
            </div>
            <div style="display:flex;align-items:center;gap:10px">
              <strong class="num ${over ? "neg" : ""}">${fmtRp(used, hidden)}</strong>
              ${
                budgetTab === "expense"
                  ? `<button class="pill-btn" data-edit-budget="${esc(c.id)}" data-cur="${limit}" data-grp="${esc(c.budget_group)}">✎ Batas</button>`
                  : ""
              }
            </div>
          </div>
          ${limit > 0 ? `<div class="progress-track"><div class="progress-fill ${over ? "over" : ""}" style="width:${pct}%"></div></div>` : ""}
          ${
            subs.length
              ? `<div style="margin-left:52px;margin-top:8px;display:flex;gap:8px;flex-wrap:wrap">
                  ${subs.map((s) => `<span class="pill-btn" style="font-size:11px;padding:4px 10px">${esc(s.icon)} ${esc(s.name)}</span>`).join("")}
                </div>`
              : ""
          }
        </div>`;
      })
      .join("");
  };

  return `
    <div class="topbar">
      <h1 class="page-title">Anggaran & Kategori</h1>
      <div class="topbar-right">
        <div class="seg">
          <button data-ym-delta="-1">‹</button>
          <button class="active">${esc(ymLabel(ym))}</button>
          <button data-ym-delta="1">›</button>
        </div>
        <button class="pill-btn" id="btn-copy-budget">📋 Salin bulan lalu</button>
        <button class="pill-btn solid" id="btn-add-cat">+ Tambah Kategori</button>
      </div>
    </div>

    <div class="grid-3" style="margin-bottom:16px">
      <div class="glass-card hero">
        <div class="kicker">Terpakai dari ${fmtRp(totalBudget, hidden)}</div>
        <div class="metric-big num">${fmtRp(spent, hidden)}</div>
        <div class="progress-track"><div class="progress-fill ${spent > totalBudget && totalBudget > 0 ? "over" : ""}" style="width:${totalBudget ? Math.min(100, Math.round((spent / totalBudget) * 100)) : 0}%"></div></div>
      </div>
      <div class="glass-card">
        <div class="kicker">Sisa Anggaran</div>
        <div class="metric-big num pos">${fmtRp(remain, hidden)}</div>
        <div style="margin-top:14px;font-size:12px;color:var(--mute)">Aman per hari ${fmtRp(report.daily_safe_spend, hidden)}</div>
      </div>
      <div class="glass-card">
        <div class="kicker">Estimasi Tabungan</div>
        <div class="metric-big num">${fmtRp(report.net_cashflow, hidden)}</div>
        <div style="margin-top:14px;font-size:12px;color:var(--mute)">${report.savings_rate_pct}% dari pemasukan</div>
      </div>
    </div>

    <div class="glass-card">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px">
        <div class="seg">
          <button class="${budgetTab === "expense" ? "active" : ""}" data-budget-tab="expense">Pengeluaran</button>
          <button class="${budgetTab === "income" ? "active" : ""}" data-budget-tab="income">Pemasukan</button>
        </div>
      </div>
      ${
        budgetTab === "expense"
          ? groups
              .map(([gk, title]) => {
                const body = renderGroupRows(gk);
                if (!body) return "";
                return `<div style="margin-top:14px">
                  <div style="font-size:12px;font-weight:700;color:var(--lime);text-transform:uppercase;letter-spacing:0.05em">${title}</div>
                  ${body}
                </div>`;
              })
              .join("")
          : renderGroupRows("income")
      }
    </div>
  `;
}

export function renderReports(ctx) {
  const { state, mode, ym, reportTab } = ctx;
  const { db, report } = state;
  const hidden = db.settings.balance_hidden;

  // Build 6-month series
  const months = [];
  for (let i = 5; i >= 0; i--) {
    const targetYm = shiftYm(ym, -i);
    const label = targetYm.slice(5);
    const inc = db.transactions
      .filter((t) => t.mode === mode && t.tx_type === "income" && t.date.startsWith(targetYm))
      .reduce((a, t) => a + t.amount, 0);
    const exp = db.transactions
      .filter((t) => t.mode === mode && t.tx_type === "expense" && t.date.startsWith(targetYm))
      .reduce((a, t) => a + t.amount, 0);
    months.push({ label, income: inc, expense: exp });
  }

  // Category breakdown
  const catMap = new Map();
  for (const t of db.transactions) {
    if (t.mode === mode && t.tx_type === "expense" && t.date.startsWith(ym)) {
      const cid = t.category_id || "other";
      catMap.set(cid, (catMap.get(cid) || 0) + t.amount);
    }
  }
  const slices = [...catMap.entries()]
    .map(([cid, value]) => {
      const c = db.categories.find((x) => x.id === cid);
      return { label: c ? `${c.icon} ${c.name}` : "Lainnya", value, color: c?.color || "#94a3b8" };
    })
    .sort((a, b) => b.value - a.value);

  const note = db.monthly_notes.find((n) => n.ym === ym)?.content || "";

  return `
    <div class="topbar">
      <h1 class="page-title">Laporan</h1>
      <div class="topbar-right">
        <div class="seg">
          ${[["summary", "Ringkasan"], ["category", "Kategori"], ["trend", "Tren"]]
            .map(([k, l]) => `<button class="${reportTab === k ? "active" : ""}" data-report-tab="${k}">${l}</button>`)
            .join("")}
        </div>
        <a class="pill-btn" href="/api/export/csv" download>⬇ Ekspor data</a>
        <button class="pill-btn solid" data-nav="/savvy">✨ Tanya Savvy</button>
      </div>
    </div>

    <div class="grid-2" style="margin-bottom:16px">
      <div class="glass-card hero">
        <div style="display:flex;justify-content:space-between;align-items:center">
          <span class="kicker">Skor Kesehatan Finansial</span>
          <span class="nav-badge">${esc(report.grade)}</span>
        </div>
        <div class="metric-big num" style="font-size:44px">${report.score}<small style="font-size:16px;color:var(--mute)"> /100</small></div>
        <div class="progress-track"><div class="progress-fill" style="width:${report.score}%"></div></div>
        <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-top:14px;font-size:12px">
          <div><div class="kicker">Pemasukan</div><strong class="num pos">${fmtRp(report.monthly_income, hidden)}</strong></div>
          <div><div class="kicker">Pengeluaran</div><strong class="num neg">${fmtRp(report.monthly_expense, hidden)}</strong></div>
          <div><div class="kicker">Tabungan</div><strong class="num">${report.savings_rate_pct}%</strong></div>
        </div>
      </div>

      <div class="glass-card">
        <div style="display:flex;justify-content:space-between;align-items:center">
          <strong>Arus Kas 6 Bulan</strong>
          <span class="num pos" style="font-size:13px">${report.net_cashflow >= 0 ? "+" : ""}${fmtRp(report.net_cashflow, hidden)}</span>
        </div>
        ${cashflowBarsHtml(months)}
      </div>
    </div>

    <div class="grid-3">
      <div class="glass-card">
        <strong style="display:block;margin-bottom:12px">Pengeluaran per Kategori</strong>
        ${donutHtml(slices, fmtRp(report.monthly_expense, hidden), `${slices.length} kategori`)}
      </div>

      <div class="glass-card">
        <strong style="display:block;margin-bottom:10px">Insight Otomatis Rust Engine</strong>
        <div style="display:flex;flex-direction:column;gap:10px;font-size:13px">
          ${report.insights
            .map((ins) => `<div style="padding:10px 12px;border-radius:14px;background:var(--glass-soft);border:1px solid var(--glass-border)">💡 ${esc(ins)}</div>`)
            .join("")}
        </div>
      </div>

      <div class="glass-card">
        <strong style="display:block;margin-bottom:10px">Catatan Evaluasi ${esc(ymLabel(ym))}</strong>
        <textarea id="report-note-input" class="input-glass" rows="5" placeholder="Catat kejadian penting bulan ini...">${esc(note)}</textarea>
        <button class="pill-btn solid" id="btn-save-note" style="margin-top:10px">💾 Simpan Catatan</button>
      </div>
    </div>
  `;
}

export function renderCalendar(ctx) {
  const { state, mode, ym, selectedDate, openCatat } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const [y, m] = ym.split("-").map(Number);
  const firstDay = new Date(y, m - 1, 1);
  const daysInMonth = new Date(y, m, 0).getDate();
  const offset = (firstDay.getDay() + 6) % 7; // Monday = 0

  const cells = [];
  for (let i = 0; i < offset; i++) cells.push(`<div class="cal-cell empty"></div>`);
  for (let d = 1; d <= daysInMonth; d++) {
    const ds = `${ym}-${String(d).padStart(2, "0")}`;
    const dayTxs = db.transactions.filter((t) => t.mode === mode && t.date === ds);
    const inc = dayTxs.filter((t) => t.tx_type === "income").reduce((a, t) => a + t.amount, 0);
    const exp = dayTxs.filter((t) => t.tx_type === "expense").reduce((a, t) => a + t.amount, 0);
    const active = ds === selectedDate;
    cells.push(`<button class="cal-cell ${active ? "active" : ""}" data-cal-day="${ds}">
      <strong class="num">${d}</strong>
      <div style="font-size:10px">
        ${inc > 0 ? `<div class="pos num">+${Math.round(inc / 1000)}rb</div>` : ""}
        ${exp > 0 ? `<div class="neg num">−${Math.round(exp / 1000)}rb</div>` : ""}
      </div>
    </button>`);
  }

  const selTxs = db.transactions.filter((t) => t.mode === mode && t.date === selectedDate);
  const selIn = selTxs.filter((t) => t.tx_type === "income").reduce((a, t) => a + t.amount, 0);
  const selOut = selTxs.filter((t) => t.tx_type === "expense").reduce((a, t) => a + t.amount, 0);

  return `
    <div class="topbar">
      <h1 class="page-title">Kalender</h1>
      <div class="topbar-right">
        <div class="seg">
          <button data-ym-delta="-1">‹</button>
          <button class="active">${esc(ymLabel(ym))}</button>
          <button data-ym-delta="1">›</button>
        </div>
      </div>
    </div>

    <div class="grid-dash" style="margin-top:0">
      <div class="glass-card">
        <div class="cal-grid">
          ${["Sen", "Sel", "Rab", "Kam", "Jum", "Sab", "Min"].map((d) => `<div class="cal-head">${d}</div>`).join("")}
          ${cells.join("")}
        </div>
      </div>

      <div class="glass-card">
        <strong style="font-size:17px">${esc(selectedDate)}</strong>
        <div class="grid-2" style="margin-top:12px">
          <div class="glass-card" style="padding:12px"><div class="kicker">Masuk</div><strong class="num pos">${fmtRp(selIn, hidden)}</strong></div>
          <div class="glass-card" style="padding:12px"><div class="kicker">Keluar</div><strong class="num neg">${fmtRp(selOut, hidden)}</strong></div>
        </div>
        <button class="btn-primary-glass" style="width:100%;margin-top:12px" id="btn-cal-add">+ Catat di ${esc(selectedDate)}</button>
        <div style="margin-top:14px">${txListHtml(selTxs, db, hidden)}</div>
      </div>
    </div>
  `;
}

export function renderGoals(ctx) {
  const { state, mode } = ctx;
  const { db, report } = state;
  const hidden = db.settings.balance_hidden;
  const goals = db.goals.filter((g) => g.mode === mode);
  const totalSaved = goals.reduce((a, g) => a + g.current_amount, 0);
  const locked = goals.reduce((a, g) => a + g.locked_amount, 0);
  const freeFund = Math.max(0, report.liquid_assets - locked);

  return `
    <div class="topbar">
      <h1 class="page-title">Target</h1>
      <div class="topbar-right">
        <button class="pill-btn solid" id="btn-add-goal">+ Tambah Target</button>
      </div>
    </div>

    <div class="glass-card hero" style="margin-bottom:16px">
      <div class="kicker">Total Ditabung pada Target</div>
      <div class="metric-big num">${fmtRp(totalSaved, hidden)}</div>
      <div class="grid-2" style="margin-top:16px">
        <div>
          <div class="kicker">Dana Darurat (Target 3× Pengeluaran)</div>
          <strong class="num">${fmtRp(report.emergency_fund_covered, hidden)}</strong>
          <small style="color:var(--mute)"> / ${fmtRp(report.emergency_fund_target, hidden)}</small>
        </div>
        <div>
          <div class="kicker">Dana Bebas Likuid</div>
          <strong class="num pos">${fmtRp(freeFund, hidden)}</strong>
        </div>
      </div>
    </div>

    <div class="grid-3">
      ${goals
        .map((g) => {
          const pct = Math.min(100, Math.round((g.current_amount / Math.max(g.target_amount, 1)) * 100));
          const done = g.current_amount >= g.target_amount;
          return `<div class="glass-card">
            <div style="display:flex;justify-content:space-between;align-items:center">
              <div style="display:flex;align-items:center;gap:10px">
                <span class="tx-icon">${esc(g.icon)}</span>
                <div>
                  <strong>${esc(g.name)}</strong>
                  <div style="font-size:11px;color:var(--mute)">Target ${esc(g.deadline)}</div>
                </div>
              </div>
              <span class="nav-badge">${done ? "✓ Tercapai" : `${pct}%`}</span>
            </div>
            <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
            <div style="display:flex;justify-content:space-between;margin-top:10px;font-size:12px">
              <strong class="num">${fmtRp(g.current_amount, hidden)}</strong>
              <span style="color:var(--mute)">dari ${fmtRp(g.target_amount, hidden)}</span>
            </div>
            <div style="display:flex;gap:8px;margin-top:12px">
              <button class="pill-btn solid" data-contrib-goal="${esc(g.id)}">+ Nabung</button>
              <button class="pill-btn" data-lock-goal="${esc(g.id)}">${g.locked_amount > 0 ? "🔓 Buka Kunci" : "🔒 Kunci"}</button>
            </div>
          </div>`;
        })
        .join("")}
    </div>
  `;
}
