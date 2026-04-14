import { esc, fmtRp, mascotSvg, sparklineSvg } from "./components.js";

export function renderDebts(ctx) {
  const { state, mode, debtTab, selectedDebtId, showArchivedDebts } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const modeDebts = db.debts.filter((d) => d.mode === mode);
  const totalOwe = modeDebts.filter((d) => d.debt_type === "owed_by_me" && !d.is_paid).reduce((a, d) => a + d.remaining_amount, 0);
  const totalOwed = modeDebts.filter((d) => d.debt_type === "owed_to_me" && !d.is_paid).reduce((a, d) => a + d.remaining_amount, 0);

  const list = modeDebts.filter((d) => d.debt_type === debtTab && d.is_archived === showArchivedDebts);
  const sel = list.find((d) => d.id === selectedDebtId) || list[0];

  return `
    <div class="topbar">
      <h1 class="page-title">Hutang & Piutang</h1>
      <div class="topbar-right">
        <button class="pill-btn ${showArchivedDebts ? "active" : ""}" id="btn-toggle-arch-debt">🗄️ Arsip</button>
        <button class="pill-btn solid" id="btn-add-debt">+ Tambah Catatan</button>
      </div>
    </div>

    <div class="grid-dash" style="margin-top:0">
      <div>
        <div class="seg" style="margin-bottom:14px">
          <button class="${debtTab === "owed_by_me" ? "active" : ""}" data-debt-tab="owed_by_me">Saya berhutang</button>
          <button class="${debtTab === "owed_to_me" ? "active" : ""}" data-debt-tab="owed_to_me">Orang berhutang</button>
        </div>
        <div class="grid-2" style="margin-bottom:16px">
          <div class="glass-card"><div class="kicker">Total Hutang</div><div class="metric-big num neg" style="font-size:24px">${fmtRp(totalOwe, hidden)}</div></div>
          <div class="glass-card"><div class="kicker">Total Piutang</div><div class="metric-big num pos" style="font-size:24px">${fmtRp(totalOwed, hidden)}</div></div>
        </div>
        <div class="glass-card">
          ${
            list.length
              ? list
                  .map(
                    (d) => `<button class="tx-row" data-select-debt="${esc(d.id)}" style="width:100%;text-align:left;background:${
                      sel?.id === d.id ? "var(--glass-strong)" : "transparent"
                    }">
                      <span class="tx-icon">${esc(d.person_icon)}</span>
                      <div class="tx-meta">
                        <div class="tx-title">${esc(d.person_name)} ${d.is_paid ? '<span class="nav-badge">LUNAS</span>' : ""}</div>
                        <div class="tx-sub">${d.due_date ? `Jatuh tempo ${esc(d.due_date)} · ` : ""}Sisa ${fmtRp(d.remaining_amount, hidden)}</div>
                      </div>
                      <strong class="num">${fmtRp(d.amount, hidden)}</strong>
                    </button>`
                  )
                  .join("")
              : `<div style="padding:24px;text-align:center;color:var(--mute)">Belum ada catatan di tab ini.</div>`
          }
        </div>
      </div>

      <div class="glass-card">
        ${
          sel
            ? `
          <div class="kicker">${sel.debt_type === "owed_by_me" ? `Hutang ke ${esc(sel.person_name)}` : `Piutang dari ${esc(sel.person_name)}`}</div>
          <div class="metric-big num">${fmtRp(sel.remaining_amount, hidden)}</div>
          <div style="font-size:12px;color:var(--mute);margin-top:6px">Dari total ${fmtRp(sel.amount, hidden)} · ${esc(sel.description || "-")}</div>
          <div style="display:flex;gap:8px;margin-top:14px;flex-wrap:wrap">
            ${!sel.is_paid ? `<button class="pill-btn solid" data-pay-debt="${esc(sel.id)}">💸 Catat Pembayaran</button>` : ""}
            ${
              sel.debt_type === "owed_to_me" && !sel.is_paid
                ? `<a class="pill-btn" target="_blank" rel="noopener" href="https://wa.me/?text=${encodeURIComponent(`Halo ${sel.person_name}, mengingatkan tagihan Rp ${sel.remaining_amount.toLocaleString("id-ID")} ya.`)}">💬 Ingatkan WA</a>`
                : ""
            }
            <button class="pill-btn" data-arch-debt="${esc(sel.id)}">${sel.is_archived ? "Aktifkan" : "Arsipkan"}</button>
          </div>
          <div style="margin-top:18px;font-weight:700;font-size:13px">Riwayat Pembayaran (${sel.payments.length})</div>
          ${sel.payments
            .map(
              (p) => `<div style="display:flex;justify-content:space-between;padding:8px 0;border-bottom:1px solid var(--glass-border);font-size:13px">
                <span>${esc(p.date)} · ${esc(p.notes)}</span>
                <strong class="num pos">${fmtRp(p.amount, hidden)}</strong>
              </div>`
            )
            .join("")}
        `
            : `<div style="padding:32px;text-align:center;color:var(--mute)">Pilih hutang atau piutang untuk lihat detail.</div>`
        }
      </div>
    </div>
  `;
}

export function renderPatungan(ctx) {
  const { state, splitTab, selectedSplitId } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const activeSplits = db.splits.filter((s) => s.members.some((m) => !m.is_paid));
  const doneSplits = db.splits.filter((s) => s.members.every((m) => m.is_paid));
  const list = splitTab === "active" ? activeSplits : doneSplits;
  const sel = list.find((s) => s.id === selectedSplitId) || list[0];
  const pendingBack = activeSplits.reduce(
    (acc, s) => acc + s.members.filter((m) => !m.is_me && !m.is_paid).reduce((a, m) => a + m.amount, 0),
    0
  );

  return `
    <div class="topbar">
      <h1 class="page-title">Patungan</h1>
      <div class="topbar-right">
        <button class="pill-btn solid" id="btn-add-split">+ Patungan Baru</button>
      </div>
    </div>

    <div class="grid-dash" style="margin-top:0">
      <div>
        <div class="glass-card hero" style="margin-bottom:16px">
          <div class="kicker">Belum kembali ke kamu</div>
          <div class="metric-big num">${fmtRp(pendingBack, hidden)}</div>
          <div style="font-size:12px;color:var(--mute);margin-top:6px">dari ${activeSplits.length} patungan aktif</div>
        </div>
        <div class="seg" style="margin-bottom:12px">
          <button class="${splitTab === "active" ? "active" : ""}" data-split-tab="active">Aktif · ${activeSplits.length}</button>
          <button class="${splitTab === "done" ? "active" : ""}" data-split-tab="done">Selesai · ${doneSplits.length}</button>
        </div>
        <div style="display:flex;flex-direction:column;gap:12px">
          ${list
            .map((s) => {
              const paidCount = s.members.filter((m) => m.is_paid).length;
              return `<button class="glass-card" data-select-split="${esc(s.id)}" style="text-align:left;border-color:${
                sel?.id === s.id ? "var(--lime)" : "var(--glass-border)"
              }">
                <div style="display:flex;justify-content:space-between;align-items:center">
                  <strong>🍜 ${esc(s.label)}</strong>
                  <span class="nav-badge">${paidCount}/${s.members.length} lunas</span>
                </div>
                <div style="font-size:12px;color:var(--mute);margin-top:4px">${esc(s.date)} · Dibayar ${esc(s.payer)}</div>
                <div class="metric-big num" style="font-size:22px;margin-top:10px">${fmtRp(s.total, hidden)}</div>
              </button>`;
            })
            .join("")}
        </div>
      </div>

      <div class="glass-card">
        ${
          sel
            ? `
          <strong style="font-size:18px">${esc(sel.label)}</strong>
          <div style="font-size:12px;color:var(--mute);margin-top:4px">Total ${fmtRp(sel.total, hidden)} · Kode #${esc(sel.share_token)}</div>
          <div style="margin-top:16px;display:flex;flex-direction:column;gap:10px">
            ${sel.members
              .map(
                (m, idx) => `<div style="display:flex;align-items:center;justify-content:space-between;padding:10px 12px;border-radius:14px;background:var(--glass-soft)">
                  <div>
                    <strong>${esc(m.name)} ${m.is_me ? "(Kamu)" : ""}</strong>
                    <div class="num" style="font-size:12px;color:var(--mute)">${fmtRp(m.amount, hidden)}</div>
                  </div>
                  <button class="pill-btn ${m.is_paid ? "solid" : ""}" data-toggle-split="${esc(sel.id)}" data-idx="${idx}">
                    ${m.is_paid ? "✓ Lunas" : "Tandai Lunas"}
                  </button>
                </div>`
              )
              .join("")}
          </div>
        `
            : `<div style="padding:24px;text-align:center;color:var(--mute)">Pilih patungan untuk lihat rincian anggota.</div>`
        }
      </div>
    </div>
  `;
}

export function renderSubscriptions(ctx) {
  const { state, mode, subTab } = ctx;
  const { db } = state;
  const hidden = db.settings.balance_hidden;
  const recs = db.recurrings.filter((r) => r.mode === mode);
  const insts = db.installments;

  const monthlyRecExp = recs.filter((r) => r.tx_type === "expense" && r.is_active).reduce((a, r) => a + r.amount, 0);
  const monthlyInst = insts.filter((i) => i.status === "active").reduce((a, i) => a + i.monthly_amount, 0);
  const monthlyRecInc = recs.filter((r) => r.tx_type === "income" && r.is_active).reduce((a, r) => a + r.amount, 0);

  const filteredRecs = recs.filter((r) => {
    if (subTab === "income") return r.tx_type === "income";
    if (subTab === "expense") return r.tx_type === "expense";
    if (subTab === "installment") return false;
    return true;
  });

  return `
    <div class="topbar">
      <h1 class="page-title">Rutin & Cicilan</h1>
      <div class="topbar-right">
        <button class="pill-btn" id="btn-add-installment">+ Cicilan</button>
        <button class="pill-btn solid" id="btn-add-recurring">+ Langganan Rutin</button>
      </div>
    </div>

    <div class="grid-3" style="margin-bottom:16px">
      <div class="glass-card"><div class="kicker">Pemasukan Rutin / Bln</div><div class="metric-big num pos">${fmtRp(monthlyRecInc, hidden)}</div></div>
      <div class="glass-card"><div class="kicker">Pengeluaran + Cicilan / Bln</div><div class="metric-big num neg">${fmtRp(monthlyRecExp + monthlyInst, hidden)}</div></div>
      <div class="glass-card"><div class="kicker">Bersih Bulanan</div><div class="metric-big num">${fmtRp(monthlyRecInc - monthlyRecExp - monthlyInst, hidden)}</div></div>
    </div>

    <div class="seg" style="margin-bottom:14px">
      ${[["all", "Semua"], ["expense", "Pengeluaran"], ["income", "Pemasukan"], ["installment", "Cicilan"]]
        .map(([k, l]) => `<button class="${subTab === k ? "active" : ""}" data-sub-tab="${k}">${l}</button>`)
        .join("")}
    </div>

    <div class="grid-2">
      ${
        subTab !== "installment"
          ? filteredRecs
              .map(
                (r) => `<div class="glass-card">
                  <div style="display:flex;justify-content:space-between;align-items:center">
                    <strong>🔁 ${esc(r.name)}</strong>
                    <button class="pill-btn ${r.is_active ? "solid" : ""}" data-toggle-rec="${esc(r.id)}">${r.is_active ? "Aktif" : "Dijeda"}</button>
                  </div>
                  <div class="metric-big num" style="font-size:24px">${fmtRp(r.amount, hidden)}</div>
                  <div style="font-size:12px;color:var(--mute);margin-top:6px">${esc(r.frequency)} · Berikutnya ${esc(r.next_date)}</div>
                </div>`
              )
              .join("")
          : ""
      }
      ${
        subTab === "all" || subTab === "installment"
          ? insts
              .map((inst) => {
                const pct = Math.round((inst.paid_months / Math.max(inst.total_months, 1)) * 100);
                return `<div class="glass-card hero">
                  <div style="display:flex;justify-content:space-between;align-items:center">
                    <strong>📱 ${esc(inst.name)}</strong>
                    <span class="nav-badge">${inst.paid_months}/${inst.total_months} bln</span>
                  </div>
                  <div class="metric-big num" style="font-size:24px">${fmtRp(inst.monthly_amount, hidden)}<small style="font-size:13px;color:var(--mute)"> /bln</small></div>
                  <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
                  <div style="display:flex;justify-content:space-between;align-items:center;margin-top:12px">
                    <span style="font-size:12px;color:var(--mute)">Total ${fmtRp(inst.total_amount, hidden)}</span>
                    ${inst.paid_months < inst.total_months ? `<button class="pill-btn solid" data-pay-inst="${esc(inst.id)}">Bayar 1 Bulan</button>` : `<span class="pos">✓ Lunas</span>`}
                  </div>
                </div>`;
              })
              .join("")
          : ""
      }
    </div>
  `;
}

export function renderAssets(ctx) {
  const { state, mode } = ctx;
  const { db, report } = state;
  const hidden = db.settings.balance_hidden;
  const invs = db.investments.filter((i) => i.mode === mode);
  const fas = db.fixed_assets.filter((f) => f.mode === mode);

  return `
    <div class="topbar">
      <h1 class="page-title">Aset & Kekayaan Bersih</h1>
      <div class="topbar-right">
        <button class="pill-btn" id="btn-add-inv">+ Investasi</button>
        <button class="pill-btn solid" id="btn-add-asset">+ Aset Tetap</button>
      </div>
    </div>

    <div class="glass-card hero" style="margin-bottom:16px">
      <div class="kicker">Kekayaan Bersih (Net Worth)</div>
      <div class="metric-big num">${fmtRp(report.net_worth, hidden)}</div>
      ${sparklineSvg([report.net_worth * 0.78, report.net_worth * 0.84, report.net_worth * 0.91, report.net_worth * 0.96, report.net_worth], "#a3e635")}
      <div class="grid-3" style="margin-top:14px">
        <div><div class="kicker">💧 Likuid</div><strong class="num">${fmtRp(report.liquid_assets, hidden)}</strong></div>
        <div><div class="kicker">📈 Investasi</div><strong class="num pos">${fmtRp(report.investment_assets, hidden)}</strong></div>
        <div><div class="kicker">🏠 Aset Tetap − Kewajiban</div><strong class="num">${fmtRp(report.fixed_assets_value - report.liabilities, hidden)}</strong></div>
      </div>
    </div>

    <div class="grid-2">
      <div class="glass-card">
        <strong style="display:block;margin-bottom:12px">Portofolio Investasi (Saham & Kripto)</strong>
        ${invs
          .map((i) => {
            const val = Math.round(i.quantity * i.current_price);
            const cost = Math.round(i.quantity * i.avg_buy_price);
            const pnl = val - cost;
            return `<div class="tx-row">
              <div class="tx-icon">${i.asset_type === "crypto" ? "₿" : "📊"}</div>
              <div class="tx-meta">
                <div class="tx-title">${esc(i.name)} (${esc(i.symbol)})</div>
                <div class="tx-sub">${i.quantity} unit · Avg ${fmtRp(i.avg_buy_price, hidden)}</div>
              </div>
              <div class="tx-amt num" style="text-align:right">
                <div>${fmtRp(val, hidden)}</div>
                <small class="${pnl >= 0 ? "pos" : "neg"}">${pnl >= 0 ? "+" : ""}${fmtRp(pnl, hidden)}</small>
              </div>
            </div>`;
          })
          .join("")}
      </div>

      <div class="glass-card">
        <strong style="display:block;margin-bottom:12px">Aset Tetap & Emas</strong>
        ${fas
          .map(
            (f) => `<div class="tx-row">
              <div class="tx-icon">${f.category === "gold" ? "🪙" : "💻"}</div>
              <div class="tx-meta">
                <div class="tx-title">${esc(f.name)}</div>
                <div class="tx-sub">Beli ${esc(f.purchase_date)} · Harga beli ${fmtRp(f.purchase_price, hidden)}</div>
              </div>
              <div class="tx-amt num pos">${fmtRp(f.current_value, hidden)}</div>
            </div>`
          )
          .join("")}
      </div>
    </div>
  `;
}

export function renderStreak(ctx) {
  const { state } = ctx;
  const { db, report } = state;
  const st = db.streak;
  const stages = [
    ["Telur", "Lv 1–3", 1],
    ["Bayi", "Lv 4–6", 4],
    ["Ksatria", "Lv 7–9", 7],
    ["Raja", "Lv 10", 10],
  ];
  const today = new Date().toISOString().slice(0, 10);
  const isTodayNoSpend = st.no_spend_dates.includes(today);

  return `
    <div class="topbar">
      <h1 class="page-title">Streak & Level Savvy</h1>
    </div>

    <div class="grid-2">
      <div class="glass-card hero">
        <div style="display:flex;justify-content:space-between;align-items:center">
          <div>
            <div style="font-size:52px;font-weight:800;line-height:1" class="num">${st.current_streak} <span class="nav-badge" style="font-size:12px;vertical-align:middle">HARI STREAK</span></div>
            <div style="margin-top:12px;font-size:14px">Tahap: <strong>Lv.${report.savvy_level} · ${esc(report.savvy_stage)}</strong></div>
            <div style="font-size:13px;color:var(--mute);margin-top:4px">Perisai tersedia: ${st.shields_available} · Terpanjang: ${st.longest_streak} hari · ${st.xp} XP</div>
          </div>
          ${mascotSvg(report.savvy_level)}
        </div>
        <div style="display:flex;gap:8px;margin-top:18px">
          <button class="pill-btn solid" id="btn-use-shield">🛡️ Gunakan Perisai</button>
          <button class="pill-btn ${isTodayNoSpend ? "solid" : ""}" id="btn-toggle-nospend">${isTodayNoSpend ? "✓ Hari Ini Tanpa Belanja" : "✨ Tandai Hari Tanpa Belanja"}</button>
        </div>
      </div>

      <div class="glass-card">
        <strong style="display:block;margin-bottom:14px">Jalur Evolusi Savvy</strong>
        <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:10px;text-align:center">
          ${stages
            .map(([name, rng, minLv]) => {
              const unlocked = report.savvy_level >= minLv;
              return `<div class="glass-card" style="padding:12px;opacity:${unlocked ? 1 : 0.42}">
                <div style="margin:0 auto">${mascotSvg(minLv)}</div>
                <strong style="font-size:13px">${name}</strong>
                <div style="font-size:11px;color:var(--mute)">${rng}</div>
              </div>`;
            })
            .join("")}
        </div>
        <div style="margin-top:16px">
          <strong style="font-size:13px">Lencana Terbuka (${st.unlocked_badges.length})</strong>
          <div style="display:flex;gap:8px;flex-wrap:wrap;margin-top:8px">
            ${st.unlocked_badges.map((b) => `<span class="nav-badge">🏅 ${esc(b)}</span>`).join("")}
          </div>
        </div>
      </div>
    </div>
  `;
}

export function renderSavvy(ctx) {
  const { state } = ctx;
  const { db } = state;

  return `
    <div class="topbar">
      <h1 class="page-title">Savvy AI Assistant</h1>
      <div class="topbar-right">
        <button class="pill-btn" id="btn-ocr-modal">📷 Scan / Tempel Struk</button>
      </div>
    </div>

    <div class="grid-dash" style="margin-top:0">
      <div class="glass-card" style="display:flex;flex-direction:column;min-height:520px">
        <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:14px">
          ${["Bulan ini aku boros di mana?", "Berapa batas aman belanja harian?", "Berapa total kekayaan bersihku?"]
            .map((q) => `<button class="pill-btn" data-savvy-prompt="${esc(q)}">✨ ${esc(q)}</button>`)
            .join("")}
        </div>
        <div style="flex:1;display:flex;flex-direction:column;gap:12px;overflow-y:auto;padding-right:4px">
          ${db.savvy_messages
            .map(
              (m) => `<div style="align-self:${m.role === "user" ? "flex-end" : "flex-start"};max-width:80%;padding:12px 16px;border-radius:18px;background:${
                m.role === "user" ? "linear-gradient(135deg,#10b981,#06b6d4)" : "var(--glass-strong)"
              };color:${m.role === "user" ? "#05140e" : "var(--fg)"};font-size:14px;line-height:1.5">
                <div>${esc(m.content)}</div>
                <div style="font-size:10px;opacity:0.65;margin-top:4px">${esc(m.timestamp)}</div>
              </div>`
            )
            .join("")}
        </div>
        <form id="savvy-chat-form" style="display:flex;gap:8px;margin-top:14px">
          <input id="savvy-input" class="input-glass" placeholder="Tanya soal keuanganmu..." required />
          <button type="submit" class="btn-primary-glass" style="flex:0 0 auto;padding:0 20px">Kirim</button>
        </form>
      </div>

      <div class="glass-card">
        <strong style="display:block;margin-bottom:10px">Memori Savvy</strong>
        <div style="font-size:12px;color:var(--mute);margin-bottom:12px">Fakta yang diingat Savvy untuk saran personal:</div>
        <div style="display:flex;flex-direction:column;gap:8px">
          ${db.savvy_memories
            .map(
              (mem) => `<div style="display:flex;justify-content:space-between;align-items:center;gap:8px;padding:10px;border-radius:12px;background:var(--glass-soft);font-size:13px">
                <span>${esc(mem.content)}</span>
                <button class="icon-btn" style="width:28px;height:28px;font-size:11px" data-del-mem="${esc(mem.id)}">✕</button>
              </div>`
            )
            .join("")}
        </div>
        <form id="savvy-mem-form" style="display:flex;gap:6px;margin-top:12px">
          <input id="mem-input" class="input-glass" placeholder="Tambah memori baru..." required />
          <button type="submit" class="pill-btn solid">+</button>
        </form>
      </div>
    </div>
  `;
}
