export function esc(str) {
  return String(str ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;");
}

export function fmtRp(amount, hidden = false) {
  if (hidden) return "Rp ••••••";
  const n = Math.round(Number(amount) || 0);
  const abs = Math.abs(n).toLocaleString("id-ID");
  return n < 0 ? `-Rp ${abs}` : `Rp ${abs}`;
}

export function fmtSignedRp(amount, txType, hidden = false) {
  if (hidden) return "••••••";
  const abs = Math.abs(Math.round(Number(amount) || 0)).toLocaleString("id-ID");
  if (txType === "income") return `+Rp ${abs}`;
  if (txType === "expense") return `−Rp ${abs}`;
  return `Rp ${abs}`;
}

export function ymLabel(ym) {
  const [y, m] = ym.split("-").map(Number);
  const months = ["Januari", "Februari", "Maret", "April", "Mei", "Juni", "Juli", "Agustus", "September", "Oktober", "November", "Desember"];
  return `${months[(m - 1) % 12] || ""} ${y}`;
}

export function shiftYm(ym, delta) {
  const [y, m] = ym.split("-").map(Number);
  const d = new Date(y, m - 1 + delta, 1);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}`;
}

export function showToast(msg) {
  const root = document.getElementById("toast-root");
  if (!root) return;
  const el = document.createElement("div");
  el.className = "toast";
  el.textContent = msg;
  root.appendChild(el);
  setTimeout(() => el.remove(), 2800);
}

export function mascotSvg(level) {
  const stageColor = level >= 7 ? "#f59e0b" : level >= 4 ? "#06b6d4" : "#10b981";
  const crown = level >= 7 ? `<path d="M22 16L27 8L32 14L37 8L42 16Z" fill="#a3e635"/>` : "";
  return `<svg width="68" height="68" viewBox="0 0 64 64" fill="none">
    <defs>
      <linearGradient id="ms" x1="0" y1="0" x2="64" y2="64">
        <stop offset="0%" stop-color="${stageColor}" stop-opacity="0.35"/>
        <stop offset="100%" stop-color="#a3e635" stop-opacity="0.25"/>
      </linearGradient>
    </defs>
    <circle cx="32" cy="34" r="24" fill="url(#ms)" stroke="rgba(255,255,255,0.28)" stroke-width="2"/>
    ${crown}
    <path d="M21 26C21 20 26 16 32 16C38 16 43 20 43 26V39C43 44 38 48 32 48C26 48 21 44 21 39V26Z" fill="#0f172a" stroke="${stageColor}" stroke-width="2.5"/>
    <circle cx="27" cy="30" r="2.6" fill="#a3e635"/>
    <circle cx="37" cy="30" r="2.6" fill="#a3e635"/>
    <path d="M28 36C29.5 38 34.5 38 36 36" stroke="#34d399" stroke-width="2.2" stroke-linecap="round"/>
  </svg>`;
}

export function sparklineSvg(points, color = "#34d399") {
  if (!points.length) points = [10, 14, 12, 18, 16, 22, 26];
  const min = Math.min(...points);
  const max = Math.max(...points);
  const span = max - min || 1;
  const coords = points.map((v, i) => {
    const x = (i / Math.max(points.length - 1, 1)) * 300;
    const y = 48 - ((v - min) / span) * 40;
    return `${x.toFixed(1)},${y.toFixed(1)}`;
  });
  return `<svg viewBox="0 0 300 54" style="width:100%;height:56px;margin-top:8px">
    <polyline fill="none" stroke="${color}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round" points="${coords.join(" ")}"/>
  </svg>`;
}

export function cashflowBarsHtml(series) {
  const maxVal = Math.max(1, ...series.flatMap((s) => [s.income, s.expense]));
  return `<div style="display:flex;justify-content:space-between;align-items:flex-end;height:132px;gap:8px;margin-top:12px">
    ${series
      .map((s) => {
        const hi = Math.max(6, Math.round((s.income / maxVal) * 102));
        const he = Math.max(6, Math.round((s.expense / maxVal) * 102));
        return `<div style="flex:1;display:flex;flex-direction:column;align-items:center;gap:6px">
          <div style="display:flex;gap:4px;align-items:flex-end;height:104px">
            <span title="Masuk ${fmtRp(s.income)}" style="width:10px;height:${hi}px;border-radius:6px;background:rgba(52,211,153,0.85)"></span>
            <span title="Keluar ${fmtRp(s.expense)}" style="width:10px;height:${he}px;border-radius:6px;background:rgba(251,113,133,0.85)"></span>
          </div>
          <span style="font-size:11px;color:var(--mute)">${esc(s.label)}</span>
        </div>`;
      })
      .join("")}
  </div>`;
}

export function donutHtml(slices, centerLabel, centerSub) {
  const total = slices.reduce((a, s) => a + s.value, 0);
  if (!total) {
    return `<div style="display:grid;place-items:center;height:140px;color:var(--mute);font-size:13px">Belum ada data</div>`;
  }
  let acc = 0;
  const stops = slices.map((s) => {
    const start = (acc / total) * 360;
    acc += s.value;
    const end = (acc / total) * 360;
    return `${s.color} ${start.toFixed(1)}deg ${end.toFixed(1)}deg`;
  });
  return `<div style="display:flex;align-items:center;gap:18px;flex-wrap:wrap">
    <div style="width:128px;height:128px;border-radius:50%;background:conic-gradient(${stops.join(",")});display:grid;place-items:center;flex-shrink:0">
      <div style="width:88px;height:88px;border-radius:50%;background:var(--bg);display:grid;place-items:center;text-align:center;padding:6px">
        <div>
          <div class="num" style="font-size:12px;font-weight:800">${esc(centerLabel)}</div>
          <div style="font-size:10px;color:var(--mute)">${esc(centerSub)}</div>
        </div>
      </div>
    </div>
    <div style="flex:1;min-width:150px;display:flex;flex-direction:column;gap:7px">
      ${slices
        .slice(0, 5)
        .map(
          (s) => `<div style="display:flex;align-items:center;gap:8px;font-size:12px">
            <span style="width:9px;height:9px;border-radius:50%;background:${s.color};flex-shrink:0"></span>
            <span style="flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(s.label)}</span>
            <strong class="num">${Math.round((s.value / total) * 100)}%</strong>
          </div>`
        )
        .join("")}
    </div>
  </div>`;
}

export function txListHtml(txs, db, hidden = false, options = {}) {
  if (!txs.length) {
    return `<div style="padding:26px;text-align:center;color:var(--mute);font-size:13px">Belum ada transaksi di periode ini.</div>`;
  }
  const byDate = new Map();
  for (const tx of txs) {
    if (!byDate.has(tx.date)) byDate.set(tx.date, []);
    byDate.get(tx.date).push(tx);
  }
  const today = new Date().toISOString().slice(0, 10);
  return [...byDate.entries()]
    .map(([date, list]) => {
      const dayNet = list.reduce((acc, t) => {
        if (t.tx_type === "income") return acc + t.amount;
        if (t.tx_type === "expense") return acc - t.amount;
        return acc;
      }, 0);
      const label = date === today ? "Hari ini" : date;
      const rows = list
        .map((t) => {
          const cat = db.categories.find((c) => c.id === t.category_id);
          const wal = db.wallets.find((w) => w.id === t.wallet_id);
          const toWal = t.to_wallet_id ? db.wallets.find((w) => w.id === t.to_wallet_id) : null;
          const icon = t.tx_type === "transfer" ? "⇄" : cat?.icon || "💸";
          const sub =
            t.tx_type === "transfer"
              ? `Transfer · ${wal?.name || "-"} → ${toWal?.name || "-"}`
              : `${cat?.name || "Tanpa kategori"} · ${wal?.name || "-"}`;
          const cls = t.tx_type === "income" ? "pos" : t.tx_type === "expense" ? "neg" : "";
          return `<div class="tx-row">
            <div class="tx-icon">${icon}</div>
            <div class="tx-meta">
              <div class="tx-title">${esc(t.description)} ${t.is_prive ? '<span class="nav-badge">PRIVE</span>' : ""}</div>
              <div class="tx-sub">${esc(t.time)} · ${esc(sub)}</div>
            </div>
            <div class="tx-amt num ${cls}">${fmtSignedRp(t.amount, t.tx_type, hidden)}</div>
            ${options.allowDelete ? `<button class="icon-btn" style="width:32px;height:32px;font-size:12px" data-del-tx="${esc(t.id)}" title="Hapus">✕</button>` : ""}
          </div>`;
        })
        .join("");
      return `<div style="margin-top:10px">
        <div style="display:flex;justify-content:space-between;font-size:12px;color:var(--mute);padding:4px 10px">
          <span>${esc(label)}</span>
          <span class="num">${dayNet >= 0 ? "+" : ""}${fmtRp(dayNet, hidden)}</span>
        </div>
        ${rows}
      </div>`;
    })
    .join("");
}
