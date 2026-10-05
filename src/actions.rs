use crate::finance::{compute_health_report, eval_math_expr, generate_moku_reply, parse_receipt_text};
use crate::models::*;
use crate::store::{default_seed, AppState};
use chrono::{Local, NaiveDate};
use serde::Deserialize;
use serde_json::{json, Value};
use uuid::Uuid;

pub fn parse_mode(s: Option<&str>) -> WorkspaceMode {
    match s.unwrap_or("personal") {
        "couple" => WorkspaceMode::Couple,
        "business" => WorkspaceMode::Business,
        _ => WorkspaceMode::Personal,
    }
}

pub fn apply_wallet_delta(wallets: &mut [Wallet], wallet_id: &str, delta: i64) {
    if let Some(w) = wallets.iter_mut().find(|w| w.id == wallet_id) {
        w.balance += delta;
    }
}

fn apply_tx_wallet_effect(wallets: &mut [Wallet], tx: &Transaction, sign: i64) {
    match tx.tx_type.as_str() {
        "expense" => apply_wallet_delta(wallets, &tx.wallet_id, -tx.amount * sign),
        "income" => apply_wallet_delta(wallets, &tx.wallet_id, tx.amount * sign),
        "transfer" => {
            apply_wallet_delta(wallets, &tx.wallet_id, -(tx.amount + tx.admin_fee) * sign);
            if let Some(ref to_id) = tx.to_wallet_id {
                apply_wallet_delta(wallets, to_id, tx.amount * sign);
            }
        }
        _ => {}
    }
}

fn delete_tx_inner(db: &mut AppDatabase, id: &str) {
    if let Some(pos) = db.transactions.iter().position(|t| t.id == id) {
        let tx = db.transactions.remove(pos);
        if tx.approval_status == "approved" {
            apply_tx_wallet_effect(&mut db.wallets, &tx, -1);
        }
    }
}

#[derive(Deserialize)]
pub struct CreateTxReq {
    pub tx_type: String,
    pub amount: i64,
    pub date: Option<String>,
    pub time: Option<String>,
    pub description: Option<String>,
    pub category_id: Option<String>,
    pub wallet_id: String,
    pub to_wallet_id: Option<String>,
    pub admin_fee: Option<i64>,
    pub notes: Option<String>,
    pub mode: Option<WorkspaceMode>,
    pub is_prive: Option<bool>,
    #[serde(default)]
    pub approval_status: Option<String>,
}

pub fn insert_transaction_inner(db: &mut AppDatabase, req: CreateTxReq) -> Transaction {
    let id = format!("tx-{}", &Uuid::new_v4().to_string()[..8]);
    let date = req
        .date
        .unwrap_or_else(|| Local::now().format("%Y-%m-%d").to_string());
    let time = req
        .time
        .unwrap_or_else(|| Local::now().format("%H:%M").to_string());
    let mode = req.mode.unwrap_or(WorkspaceMode::Personal);
    let admin_fee = req.admin_fee.unwrap_or(0);
    let approval_status = req
        .approval_status
        .filter(|s| s == "pending" || s == "rejected" || s == "approved")
        .unwrap_or_else(|| "approved".into());

    let tx = Transaction {
        id,
        tx_type: req.tx_type,
        amount: req.amount,
        date,
        time,
        description: req
            .description
            .filter(|s| !s.trim().is_empty())
            .unwrap_or_else(|| "Transaksi".into()),
        category_id: req.category_id,
        wallet_id: req.wallet_id,
        to_wallet_id: req.to_wallet_id,
        admin_fee,
        notes: req.notes.unwrap_or_default(),
        mode,
        approval_status,
        submitted_by: db.settings.full_name.clone(),
        is_prive: req.is_prive.unwrap_or(false),
        split_id: None,
    };

    if tx.approval_status == "approved" {
        apply_tx_wallet_effect(&mut db.wallets, &tx, 1);
        db.streak.xp += 15;
        record_streak_activity(&mut db.streak, &tx.date);
    }

    db.transactions.insert(0, tx.clone());
    revoke_no_spend_if_personal_expense(db, &tx);
    tx
}

fn record_streak_activity(streak: &mut StreakState, date_str: &str) {
    let Ok(dt) = NaiveDate::parse_from_str(date_str, "%Y-%m-%d") else {
        return;
    };
    let today = Local::now().date_naive();
    if dt > today + chrono::Duration::days(1) {
        return;
    }
    match streak
        .last_active_date
        .as_deref()
        .and_then(|s| NaiveDate::parse_from_str(s, "%Y-%m-%d").ok())
    {
        None => {
            streak.current_streak = 1;
            streak.total_days += 1;
            streak.last_active_date = Some(date_str.to_string());
        }
        Some(_) if streak.current_streak == 0 => {
            streak.current_streak = 1;
            streak.total_days += 1;
            streak.last_active_date = Some(date_str.to_string());
        }
        Some(prev) if dt == prev => return,
        Some(prev) if dt < prev => return,
        Some(prev) if dt == prev + chrono::Duration::days(1) => {
            streak.current_streak += 1;
            streak.total_days += 1;
            streak.last_active_date = Some(date_str.to_string());
        }
        Some(_) => {
            streak.current_streak = 1;
            streak.total_days += 1;
            streak.last_active_date = Some(date_str.to_string());
        }
    }
    if streak.current_streak > streak.longest_streak {
        streak.longest_streak = streak.current_streak;
    }
}

fn revoke_no_spend_if_personal_expense(db: &mut AppDatabase, tx: &Transaction) {
    if tx.tx_type == "expense"
        && tx.mode == WorkspaceMode::Personal
        && tx.approval_status == "approved"
    {
        db.streak.no_spend_dates.retain(|d| d != &tx.date);
    }
}

fn csv_cell(raw: &str) -> String {
    let clean = raw.replace("\r\n", " ").replace(['\r', '\n'], " ");
    if clean.contains(',') || clean.contains('"') {
        format!("\"{}\"", clean.replace('"', "\"\""))
    } else {
        clean
    }
}

pub fn build_csv_with_options(
    db: &AppDatabase,
    scope: &str,
    negative_expense: bool,
    mode: Option<WorkspaceMode>,
) -> String {
    let mut csv =
        String::from("Tanggal,Waktu,Mode,Tipe,Deskripsi,Kategori,Dompet,Nominal,Catatan\n");
    for tx in &db.transactions {
        if let Some(m) = &mode {
            if &tx.mode != m {
                continue;
            }
        }
        let cat_name = tx
            .category_id
            .as_ref()
            .and_then(|cid| db.categories.iter().find(|c| &c.id == cid))
            .map(|c| c.name.as_str())
            .unwrap_or("-");
        let wallet_name = db
            .wallets
            .iter()
            .find(|w| w.id == tx.wallet_id)
            .map(|w| w.name.as_str())
            .unwrap_or("-");
        let nominal = if negative_expense && tx.tx_type == "expense" {
            -tx.amount
        } else {
            tx.amount
        };
        csv.push_str(&format!(
            "{},{},{:?},{},{},{},{},{},{}\n",
            csv_cell(&tx.date),
            csv_cell(&tx.time),
            tx.mode,
            csv_cell(&tx.tx_type),
            csv_cell(&tx.description),
            csv_cell(cat_name),
            csv_cell(wallet_name),
            nominal,
            csv_cell(&tx.notes)
        ));
    }

    if scope == "all" {
        csv.push_str("\n[Dompet]\nID,Nama,Mode,Jenis,Saldo,MataUang\n");
        for w in &db.wallets {
            if let Some(m) = &mode {
                if &w.mode != m {
                    continue;
                }
            }
            csv.push_str(&format!(
                "{},{},{:?},{:?},{},{}\n",
                csv_cell(&w.id),
                csv_cell(&w.name),
                w.mode,
                w.kind,
                w.balance,
                csv_cell(&w.currency)
            ));
        }

        csv.push_str("\n[Kategori]\nID,Nama,Tipe,Grup\n");
        for c in &db.categories {
            csv.push_str(&format!(
                "{},{},{},{}\n",
                csv_cell(&c.id),
                csv_cell(&c.name),
                csv_cell(&c.tx_type),
                csv_cell(&c.budget_group)
            ));
        }

        csv.push_str("\n[Anggaran]\nID,Mode,Kategori,Bulan,Tahun,Nominal\n");
        for b in &db.budgets {
            if let Some(m) = &mode {
                if &b.mode != m {
                    continue;
                }
            }
            let cname = db
                .categories
                .iter()
                .find(|c| c.id == b.category_id)
                .map(|c| c.name.as_str())
                .unwrap_or(b.category_id.as_str());
            csv.push_str(&format!(
                "{},{:?},{},{},{},{}\n",
                csv_cell(&b.id),
                b.mode,
                csv_cell(cname),
                b.month,
                b.year,
                b.amount
            ));
        }

        csv.push_str("\n[Target]\nID,Mode,Nama,Terkumpul,Target,Tenggat\n");
        for g in &db.goals {
            if let Some(m) = &mode {
                if &g.mode != m {
                    continue;
                }
            }
            csv.push_str(&format!(
                "{},{:?},{},{},{},{}\n",
                csv_cell(&g.id),
                g.mode,
                csv_cell(&g.name),
                g.current_amount,
                g.target_amount,
                csv_cell(&g.deadline)
            ));
        }

        csv.push_str("\n[Hutang]\nID,Mode,Tipe,Pihak,Total,Sisa,Lunas\n");
        for d in &db.debts {
            if let Some(m) = &mode {
                if &d.mode != m {
                    continue;
                }
            }
            csv.push_str(&format!(
                "{},{:?},{},{},{},{},{}\n",
                csv_cell(&d.id),
                d.mode,
                csv_cell(&d.debt_type),
                csv_cell(&d.person_name),
                d.amount,
                d.remaining_amount,
                d.is_paid
            ));
        }
    }

    csv
}

pub fn build_csv(db: &AppDatabase) -> String {
    build_csv_with_options(db, "all", true, None)
}

/// Unified JSON command dispatcher used by the Flutter FFI bridge and tests.
pub fn dispatch_action(state: &AppState, action: &str, payload: &str) -> Result<Value, String> {
    let val: Value = if payload.trim().is_empty() {
        json!({})
    } else {
        serde_json::from_str(payload).map_err(|e| format!("Invalid JSON: {e}"))?
    };

    match action {
        "get_state" => {
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let ym = val
                .get("ym")
                .and_then(|v| v.as_str())
                .map(String::from)
                .unwrap_or_else(|| Local::now().format("%Y-%m").to_string());
            let db = state.db.read().unwrap().clone();
            let report = compute_health_report(&db, &mode, &ym, 15);
            Ok(json!({ "db": db, "report": report, "mode": mode, "ym": ym }))
        }
        "eval_math" => {
            let expr = val.get("expr").and_then(|v| v.as_str()).unwrap_or("");
            match eval_math_expr(expr) {
                Ok(v) => Ok(json!({ "ok": true, "value": v })),
                Err(e) => Ok(json!({ "ok": false, "error": e })),
            }
        }
        "create_tx" => {
            let req: CreateTxReq = serde_json::from_value(val).map_err(|e| e.to_string())?;
            let tx = {
                let mut db = state.db.write().unwrap();
                insert_transaction_inner(&mut db, req)
            };
            state.save();
            Ok(serde_json::to_value(tx).unwrap())
        }
        "delete_tx" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                delete_tx_inner(&mut db, id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "batch_delete_tx" => {
            let ids: Vec<String> = val
                .get("ids")
                .and_then(|v| v.as_array())
                .map(|arr| arr.iter().filter_map(|x| x.as_str().map(String::from)).collect())
                .unwrap_or_default();
            {
                let mut db = state.db.write().unwrap();
                for id in &ids {
                    delete_tx_inner(&mut db, id);
                }
            }
            state.save();
            Ok(json!({ "ok": true, "deleted": ids.len() }))
        }
        "update_tx" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let next_amount = match val.get("amount") {
                Some(v) if !v.is_null() => {
                    let a = v.as_i64().unwrap_or(0);
                    if a <= 0 {
                        return Err("Nominal transaksi harus lebih dari 0".into());
                    }
                    Some(a)
                }
                _ => None,
            };
            let next_desc = match val.get("description") {
                Some(v) if !v.is_null() => {
                    let d = v.as_str().map(|s| s.trim()).unwrap_or("");
                    if d.is_empty() {
                        return Err("Deskripsi tidak boleh kosong".into());
                    }
                    Some(d.to_string())
                }
                _ => None,
            };
            {
                let mut db = state.db.write().unwrap();
                if let Some(pos) = db.transactions.iter().position(|t| t.id == id) {
                    let old = db.transactions[pos].clone();
                    if old.approval_status == "approved" {
                        apply_tx_wallet_effect(&mut db.wallets, &old, -1);
                    }
                    let tx = &mut db.transactions[pos];
                    if let Some(v) = val.get("tx_type").and_then(|x| x.as_str()) {
                        tx.tx_type = v.to_string();
                    }
                    if let Some(a) = next_amount {
                        tx.amount = a;
                    }
                    if let Some(v) = val.get("date").and_then(|x| x.as_str()) {
                        tx.date = v.to_string();
                    }
                    if let Some(d) = next_desc {
                        tx.description = d;
                    }
                    if let Some(v) = val.get("notes").and_then(|x| x.as_str()) {
                        tx.notes = v.to_string();
                    }
                    if let Some(v) = val.get("category_id").and_then(|x| x.as_str()) {
                        tx.category_id = Some(v.to_string());
                    }
                    if let Some(v) = val.get("wallet_id").and_then(|x| x.as_str()) {
                        tx.wallet_id = v.to_string();
                    }
                    let updated = tx.clone();
                    if updated.approval_status == "approved" {
                        apply_tx_wallet_effect(&mut db.wallets, &updated, 1);
                    }
                    revoke_no_spend_if_personal_expense(&mut db, &updated);
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "batch_create_tx" => {
            let text = val.get("text").and_then(|v| v.as_str()).unwrap_or("");
            let wallet_id = val
                .get("wallet_id")
                .and_then(|v| v.as_str())
                .unwrap_or("w-bca")
                .to_string();
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let date = val
                .get("date")
                .and_then(|v| v.as_str())
                .map(String::from)
                .unwrap_or_else(|| Local::now().format("%Y-%m-%d").to_string());
            let mut created = Vec::new();
            {
                let mut db = state.db.write().unwrap();
                for chunk in text.split([',', '\n', ';']) {
                    let s = chunk.trim();
                    if s.is_empty() {
                        continue;
                    }
                    let lower = s.to_lowercase();
                    let mut amount: i64 = 0;
                    let mut desc_parts = Vec::new();
                    for tok in s.split_whitespace() {
                        let tlow = tok.to_lowercase().replace("rp", "").replace('.', "").replace(',', "");
                        let parsed = if let Some(num) = tlow.strip_suffix("rb").or_else(|| tlow.strip_suffix('k')) {
                            num.parse::<i64>().ok().map(|v| v * 1_000)
                        } else if let Some(num) = tlow.strip_suffix("jt") {
                            num.parse::<f64>().ok().map(|v| (v * 1_000_000.0).round() as i64)
                        } else {
                            tlow.parse::<i64>().ok().filter(|v| *v >= 100)
                        };
                        if let Some(a) = parsed {
                            amount = a;
                        } else {
                            desc_parts.push(tok);
                        }
                    }
                    if amount > 0 {
                        let tx_type = if lower.contains("gaji") || lower.contains("bonus") || lower.contains("terima") || lower.contains("masuk") {
                            "income"
                        } else {
                            "expense"
                        };
                        let cat_id = if tx_type == "income" {
                            "cat-salary"
                        } else if lower.contains("kopi") || lower.contains("makan") || lower.contains("bakmi") || lower.contains("nasi") {
                            "cat-food"
                        } else if lower.contains("ojek") || lower.contains("gojek") || lower.contains("grab") || lower.contains("parkir") || lower.contains("bensin") {
                            "cat-transport"
                        } else if lower.contains("listrik") || lower.contains("internet") || lower.contains("pulsa") {
                            "cat-bills"
                        } else {
                            "cat-shop"
                        };
                        let desc = if desc_parts.is_empty() {
                            "Transaksi".to_string()
                        } else {
                            desc_parts.join(" ")
                        };
                        let tx = insert_transaction_inner(
                            &mut db,
                            CreateTxReq {
                                tx_type: tx_type.into(),
                                amount,
                                date: Some(date.clone()),
                                time: None,
                                description: Some(desc),
                                category_id: Some(cat_id.into()),
                                wallet_id: wallet_id.clone(),
                                to_wallet_id: None,
                                admin_fee: None,
                                notes: Some("Batch kalimat".into()),
                                mode: Some(mode.clone()),
                                is_prive: None,
                                approval_status: None,
                            },
                        );
                        created.push(tx);
                    }
                }
            }
            state.save();
            Ok(json!({ "count": created.len(), "items": created }))
        }
        "approve_tx" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(idx) = db.transactions.iter().position(|t| t.id == id) {
                    if db.transactions[idx].approval_status == "pending" {
                        db.transactions[idx].approval_status = "approved".into();
                        let tx = db.transactions[idx].clone();
                        apply_tx_wallet_effect(&mut db.wallets, &tx, 1);
                        db.streak.xp += 15;
                        record_streak_activity(&mut db.streak, &tx.date);
                        revoke_no_spend_if_personal_expense(&mut db, &tx);
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "reject_tx" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(idx) = db.transactions.iter().position(|t| t.id == id) {
                    if db.transactions[idx].approval_status == "approved" {
                        let tx = db.transactions[idx].clone();
                        apply_tx_wallet_effect(&mut db.wallets, &tx, -1);
                    }
                    db.transactions[idx].approval_status = "rejected".into();
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_wallet" => {
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama dompet tidak boleh kosong".to_string())?
                .to_string();
            let kind: WalletKind = serde_json::from_value(val.get("kind").cloned().unwrap_or(json!("bank"))).unwrap_or(WalletKind::Bank);
            let balance = val.get("balance").and_then(|v| v.as_i64()).unwrap_or(0);
            let mode = serde_json::from_value(val.get("mode").cloned().unwrap_or(json!("personal"))).unwrap_or(WorkspaceMode::Personal);
            let w = Wallet {
                id: format!("w-{}", &Uuid::new_v4().to_string()[..8]),
                name,
                exclude_from_balance: kind == WalletKind::CreditCard,
                icon: match kind {
                    WalletKind::Bank => "bank",
                    WalletKind::Ewallet => "ewallet",
                    WalletKind::Cash => "cash",
                    WalletKind::CreditCard => "credit_card",
                }.into(),
                color: val.get("color").and_then(|v| v.as_str()).unwrap_or("#10B981").to_string(),
                kind,
                balance,
                initial_balance: balance,
                currency: "IDR".into(),
                credit_limit: val.get("credit_limit").and_then(|v| v.as_i64()),
                billing_date: Some(15),
                due_date: Some(25),
                mode,
            };
            {
                let mut db = state.db.write().unwrap();
                db.wallets.push(w.clone());
            }
            state.save();
            Ok(serde_json::to_value(w).unwrap())
        }
        "update_wallet" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let next_name = match val.get("name") {
                Some(v) if !v.is_null() => {
                    let n = v.as_str().map(|s| s.trim()).unwrap_or("");
                    if n.is_empty() {
                        return Err("Nama dompet tidak boleh kosong".into());
                    }
                    Some(n.to_string())
                }
                _ => None,
            };
            {
                let mut db = state.db.write().unwrap();
                if let Some(w) = db.wallets.iter_mut().find(|w| w.id == id) {
                    if let Some(name) = next_name {
                        w.name = name;
                    }
                    if let Some(balance) = val.get("balance").and_then(|v| v.as_i64()) {
                        w.balance = balance;
                    }
                    if let Some(color) = val.get("color").and_then(|v| v.as_str()) {
                        w.color = color.to_string();
                    }
                    if let Some(excl) = val.get("exclude_from_balance").and_then(|v| v.as_bool()) {
                        w.exclude_from_balance = excl;
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "toggle_wallet_exclude" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(w) = db.wallets.iter_mut().find(|w| w.id == id) {
                    w.exclude_from_balance = !w.exclude_from_balance;
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "reorder_wallets" => {
            let ids: Vec<String> = val
                .get("ids")
                .and_then(|v| v.as_array())
                .map(|arr| arr.iter().filter_map(|x| x.as_str().map(String::from)).collect())
                .unwrap_or_default();
            {
                let mut db = state.db.write().unwrap();
                let mut reordered = Vec::with_capacity(db.wallets.len());
                for id in &ids {
                    if let Some(pos) = db.wallets.iter().position(|w| &w.id == id) {
                        reordered.push(db.wallets.remove(pos));
                    }
                }
                reordered.extend(db.wallets.drain(..));
                db.wallets = reordered;
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "delete_wallet" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.wallets.retain(|w| w.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "delete_category" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.categories.retain(|c| c.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_category" => {
            let cat = Category {
                id: format!("cat-{}", &Uuid::new_v4().to_string()[..8]),
                name: val.get("name").and_then(|v| v.as_str()).unwrap_or("Kategori").to_string(),
                tx_type: val.get("tx_type").and_then(|v| v.as_str()).unwrap_or("expense").to_string(),
                icon: val.get("icon").and_then(|v| v.as_str()).unwrap_or("tag").to_string(),
                color: val.get("color").and_then(|v| v.as_str()).unwrap_or("#10B981").to_string(),
                budget_group: val.get("budget_group").and_then(|v| v.as_str()).unwrap_or("wants").to_string(),
                parent_id: val.get("parent_id").and_then(|v| v.as_str()).map(String::from),
            };
            {
                let mut db = state.db.write().unwrap();
                db.categories.push(cat.clone());
            }
            state.save();
            Ok(serde_json::to_value(cat).unwrap())
        }
        "upsert_budget" => {
            let category_id = val.get("category_id").and_then(|v| v.as_str()).unwrap_or("").to_string();
            let amount = val.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
            let month = val.get("month").and_then(|v| v.as_u64()).unwrap_or(1) as u32;
            let year = val.get("year").and_then(|v| v.as_i64()).unwrap_or(2026) as i32;
            let group = val.get("group").and_then(|v| v.as_str()).unwrap_or("needs").to_string();
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            {
                let mut db = state.db.write().unwrap();
                if let Some(b) = db.budgets.iter_mut().find(|b| b.category_id == category_id && b.month == month && b.year == year && b.mode == mode) {
                    b.amount = amount;
                } else {
                    db.budgets.push(Budget {
                        id: format!("b-{}", &Uuid::new_v4().to_string()[..8]),
                        category_id,
                        amount,
                        month,
                        year,
                        group,
                        mode,
                    });
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "copy_prev_budgets" => {
            let month = val.get("month").and_then(|v| v.as_u64()).unwrap_or(1) as u32;
            let year = val.get("year").and_then(|v| v.as_i64()).unwrap_or(2026) as i32;
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            {
                let mut db = state.db.write().unwrap();
                let existing: Vec<String> = db.budgets.iter().filter(|b| b.month == month && b.year == year && b.mode == mode).map(|b| b.category_id.clone()).collect();
                let mut add = Vec::new();
                for cat in &db.categories {
                    if cat.tx_type == "expense" && cat.parent_id.is_none() && !existing.contains(&cat.id) {
                        add.push(Budget {
                            id: format!("b-{}", &Uuid::new_v4().to_string()[..8]),
                            category_id: cat.id.clone(),
                            amount: 500_000,
                            month,
                            year,
                            group: cat.budget_group.clone(),
                            mode: mode.clone(),
                        });
                    }
                }
                db.budgets.extend(add);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_goal" => {
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama target tidak boleh kosong".to_string())?
                .to_string();
            let target_amount = val.get("target_amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if target_amount <= 0 {
                return Err("Nominal target harus lebih dari 0".into());
            }
            let goal = Goal {
                id: format!("g-{}", &Uuid::new_v4().to_string()[..8]),
                name,
                icon: val.get("icon").and_then(|v| v.as_str()).unwrap_or("target").to_string(),
                color: val.get("color").and_then(|v| v.as_str()).unwrap_or("#10B981").to_string(),
                target_amount,
                current_amount: val.get("current_amount").and_then(|v| v.as_i64()).unwrap_or(0).max(0),
                locked_amount: 0,
                deadline: val.get("deadline").and_then(|v| v.as_str()).unwrap_or("2027-12-31").to_string(),
                wallet_id: None,
                mode: parse_mode(val.get("mode").and_then(|v| v.as_str())),
            };
            {
                let mut db = state.db.write().unwrap();
                db.goals.push(goal.clone());
            }
            state.save();
            Ok(serde_json::to_value(goal).unwrap())
        }
        "contribute_goal" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let amount = val.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if amount <= 0 {
                return Err("Nominal setoran harus lebih dari 0".into());
            }
            {
                let mut db = state.db.write().unwrap();
                if let Some(g) = db.goals.iter_mut().find(|g| g.id == id) {
                    g.current_amount = (g.current_amount + amount).min(g.target_amount);
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "toggle_goal_lock" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(g) = db.goals.iter_mut().find(|g| g.id == id) {
                    g.locked_amount = if g.locked_amount > 0 { 0 } else { g.current_amount };
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_debt" => {
            let amt = val.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if amt <= 0 {
                return Err("Nominal hutang/piutang harus lebih dari 0".into());
            }
            let person_name = val
                .get("person_name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama pihak tidak boleh kosong".to_string())?
                .to_string();
            let adjust_wallet = val.get("adjust_wallet").and_then(|v| v.as_bool()).unwrap_or(false);
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let debt = Debt {
                id: format!("d-{}", &Uuid::new_v4().to_string()[..8]),
                debt_type: val.get("debt_type").and_then(|v| v.as_str()).unwrap_or("owed_by_me").to_string(),
                person_name,
                person_icon: val.get("person_icon").and_then(|v| v.as_str()).unwrap_or("person").to_string(),
                amount: amt,
                remaining_amount: amt,
                due_date: val.get("due_date").and_then(|v| v.as_str()).map(String::from),
                description: val.get("description").and_then(|v| v.as_str()).unwrap_or("").to_string(),
                is_paid: false,
                is_archived: false,
                wallet_id: val
                    .get("wallet_id")
                    .and_then(|v| v.as_str())
                    .map(|s| s.trim().to_string())
                    .filter(|s| !s.is_empty()),
                split_id: None,
                payments: vec![],
                mode,
            };
            {
                let mut db = state.db.write().unwrap();
                if adjust_wallet {
                    if let Some(wid) = debt.wallet_id.as_ref().filter(|w| !w.is_empty()) {
                        let delta = if debt.debt_type == "owed_by_me" { amt } else { -amt };
                        apply_wallet_delta(&mut db.wallets, wid, delta);
                    }
                }
                db.debts.insert(0, debt.clone());
            }
            state.save();
            Ok(serde_json::to_value(debt).unwrap())
        }
        "pay_debt" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let amount = val.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if amount <= 0 {
                return Err("Nominal pembayaran harus lebih dari 0".into());
            }
            {
                let mut db = state.db.write().unwrap();
                let today = Local::now().format("%Y-%m-%d").to_string();
                let mut delta_info = None;
                if let Some(d) = db.debts.iter_mut().find(|d| d.id == id) {
                    let pay = amount.min(d.remaining_amount).max(0);
                    if pay <= 0 {
                        return Err("Hutang/piutang sudah lunas".into());
                    }
                    d.remaining_amount -= pay;
                    if d.remaining_amount == 0 {
                        d.is_paid = true;
                    }
                    let wid = d.wallet_id.clone().unwrap_or_default();
                    d.payments.push(DebtPayment {
                        id: format!("dp-{}", &Uuid::new_v4().to_string()[..8]),
                        amount: pay,
                        date: today,
                        wallet_id: wid.clone(),
                        notes: "Pembayaran".into(),
                    });
                    if !wid.is_empty() {
                        let signed = if d.debt_type == "owed_by_me" { -pay } else { pay };
                        delta_info = Some((wid, signed));
                    }
                }
                if let Some((wid, signed)) = delta_info {
                    apply_wallet_delta(&mut db.wallets, &wid, signed);
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "archive_debt" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(d) = db.debts.iter_mut().find(|d| d.id == id) {
                    d.is_archived = !d.is_archived;
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_split" => {
            let label = val
                .get("label")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Judul patungan tidak boleh kosong".to_string())?
                .to_string();
            let items: Vec<SplitItem> = val
                .get("items")
                .and_then(|v| v.as_array())
                .map(|arr| {
                    arr.iter()
                        .filter_map(|x| {
                            let name = x.get("name").and_then(|v| v.as_str())?.trim();
                            let amount = x.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
                            if name.is_empty() || amount <= 0 {
                                None
                            } else {
                                Some(SplitItem {
                                    name: name.to_string(),
                                    amount,
                                })
                            }
                        })
                        .collect()
                })
                .unwrap_or_default();
            let raw_total = val.get("total").and_then(|v| v.as_i64()).unwrap_or(0);
            let total = if raw_total > 0 {
                raw_total
            } else {
                items.iter().map(|i| i.amount).sum()
            };
            if total <= 0 {
                return Err("Total patungan harus lebih dari 0".into());
            }
            let parts: Vec<String> = val
                .get("participants")
                .and_then(|v| v.as_array())
                .map(|arr| {
                    arr.iter()
                        .filter_map(|x| x.as_str().map(|s| s.trim().to_string()))
                        .filter(|s| !s.is_empty())
                        .collect()
                })
                .unwrap_or_default();
            if parts.is_empty() {
                return Err("Minimal 1 teman patungan diperlukan".into());
            }
            let count = (parts.len() + 1).max(1) as i64;
            let share = total / count;
            let payer = state.db.read().unwrap().settings.full_name.clone();
            let mut members = vec![SplitMember { name: payer.clone(), amount: share, is_me: true, is_paid: true }];
            for p in parts {
                members.push(SplitMember { name: p, amount: share, is_me: false, is_paid: false });
            }
            let split = SplitBill {
                id: format!("sp-{}", &Uuid::new_v4().to_string()[..8]),
                label,
                date: Local::now().format("%Y-%m-%d").to_string(),
                total,
                payer,
                category_id: "cat-food".into(),
                share_token: Uuid::new_v4().to_string()[..8].to_string(),
                members,
                items,
            };
            {
                let mut db = state.db.write().unwrap();
                db.splits.insert(0, split.clone());
            }
            state.save();
            Ok(serde_json::to_value(split).unwrap())
        }
        "toggle_split_member" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let index = val.get("index").and_then(|v| v.as_u64()).unwrap_or(0) as usize;
            {
                let mut db = state.db.write().unwrap();
                if let Some(sp) = db.splits.iter_mut().find(|s| s.id == id) {
                    if let Some(m) = sp.members.get_mut(index) {
                        m.is_paid = !m.is_paid;
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_recurring" => {
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama rutin tidak boleh kosong".to_string())?
                .to_string();
            let amount = val.get("amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if amount <= 0 {
                return Err("Nominal rutin harus lebih dari 0".into());
            }
            let r = {
                let mut db = state.db.write().unwrap();
                let requested_wallet = val
                    .get("wallet_id")
                    .and_then(|v| v.as_str())
                    .map(|s| s.trim())
                    .filter(|s| !s.is_empty());
                let wallet_id = requested_wallet
                    .map(|s| s.to_string())
                    .or_else(|| {
                        db.wallets
                            .iter()
                            .find(|w| w.mode == mode)
                            .map(|w| w.id.clone())
                    })
                    .unwrap_or_else(|| "w-bca".into());
                let rec = Recurring {
                    id: format!("rec-{}", &Uuid::new_v4().to_string()[..8]),
                    name,
                    amount,
                    tx_type: val.get("tx_type").and_then(|v| v.as_str()).unwrap_or("expense").to_string(),
                    frequency: val.get("frequency").and_then(|v| v.as_str()).unwrap_or("monthly").to_string(),
                    next_date: val.get("next_date").and_then(|v| v.as_str()).unwrap_or("2026-12-25").to_string(),
                    category_id: val.get("category_id").and_then(|v| v.as_str()).unwrap_or("cat-bills").into(),
                    wallet_id,
                    is_active: true,
                    mode,
                };
                db.recurrings.push(rec.clone());
                rec
            };
            state.save();
            Ok(serde_json::to_value(r).unwrap())
        }
        "toggle_recurring" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                if let Some(r) = db.recurrings.iter_mut().find(|r| r.id == id) {
                    r.is_active = !r.is_active;
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_installment" => {
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama cicilan tidak boleh kosong".to_string())?
                .to_string();
            let total = val.get("total_amount").and_then(|v| v.as_i64()).unwrap_or(0);
            if total <= 0 {
                return Err("Nominal cicilan harus lebih dari 0".into());
            }
            let months = val.get("total_months").and_then(|v| v.as_u64()).unwrap_or(12).max(1) as u32;
            let inst = {
                let mut db = state.db.write().unwrap();
                let requested_wallet = val
                    .get("wallet_id")
                    .and_then(|v| v.as_str())
                    .map(|s| s.trim())
                    .filter(|s| !s.is_empty());
                let wallet_id = requested_wallet
                    .map(|s| s.to_string())
                    .or_else(|| {
                        db.wallets
                            .iter()
                            .find(|w| w.mode == mode && w.kind == WalletKind::CreditCard)
                            .or_else(|| db.wallets.iter().find(|w| w.mode == mode))
                            .map(|w| w.id.clone())
                    })
                    .unwrap_or_default();
                let item = Installment {
                    id: format!("inst-{}", &Uuid::new_v4().to_string()[..8]),
                    name,
                    total_amount: total,
                    monthly_amount: total / months as i64,
                    total_months: months,
                    paid_months: 0,
                    start_date: Local::now().format("%Y-%m-%d").to_string(),
                    wallet_id,
                    status: "active".into(),
                    mode,
                };
                db.installments.push(item.clone());
                item
            };
            state.save();
            Ok(serde_json::to_value(inst).unwrap())
        }
        "pay_installment" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            let requested_wallet = val
                .get("wallet_id")
                .and_then(|v| v.as_str())
                .map(|s| s.trim().to_string())
                .filter(|s| !s.is_empty());
            {
                let mut db = state.db.write().unwrap();
                let mut pay_info = None;
                if let Some(inst) = db.installments.iter_mut().find(|i| i.id == id) {
                    if inst.paid_months < inst.total_months {
                        inst.paid_months += 1;
                        if inst.paid_months >= inst.total_months {
                            inst.status = "completed".into();
                        }
                        let wid = requested_wallet.unwrap_or_else(|| inst.wallet_id.clone());
                        pay_info = Some((wid, inst.monthly_amount, inst.mode.clone()));
                    }
                }
                if let Some((wid, amt, mode)) = pay_info {
                    let target_wid = if db.wallets.iter().any(|w| w.id == wid) {
                        Some(wid)
                    } else {
                        db.wallets
                            .iter()
                            .find(|w| w.mode == mode)
                            .map(|w| w.id.clone())
                    };
                    if let Some(twid) = target_wid {
                        apply_wallet_delta(&mut db.wallets, &twid, -amt);
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "create_asset" => {
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama aset tidak boleh kosong".to_string())?
                .to_string();
            let current_value = val.get("current_value").and_then(|v| v.as_i64()).unwrap_or(0);
            if current_value <= 0 {
                return Err("Nilai aset harus lebih dari 0".into());
            }
            let fa = FixedAsset {
                id: format!("fa-{}", &Uuid::new_v4().to_string()[..8]),
                name,
                category: val.get("category").and_then(|v| v.as_str()).unwrap_or("gold").to_string(),
                purchase_price: val.get("purchase_price").and_then(|v| v.as_i64()).unwrap_or(current_value).max(0),
                current_value,
                purchase_date: Local::now().format("%Y-%m-%d").to_string(),
                is_sold: false,
                mode: parse_mode(val.get("mode").and_then(|v| v.as_str())),
            };
            {
                let mut db = state.db.write().unwrap();
                db.fixed_assets.push(fa.clone());
            }
            state.save();
            Ok(serde_json::to_value(fa).unwrap())
        }
        "create_investment" => {
            let name = val
                .get("name")
                .and_then(|v| v.as_str())
                .map(|s| s.trim())
                .filter(|s| !s.is_empty())
                .ok_or_else(|| "Nama investasi tidak boleh kosong".to_string())?
                .to_string();
            let quantity = val.get("quantity").and_then(|v| v.as_f64()).unwrap_or(0.0);
            let current_price = val.get("current_price").and_then(|v| v.as_i64()).unwrap_or(0);
            if quantity <= 0.0 || current_price <= 0 {
                return Err("Jumlah unit dan harga investasi harus lebih dari 0".into());
            }
            let inv = Investment {
                id: format!("inv-{}", &Uuid::new_v4().to_string()[..8]),
                name,
                symbol: val.get("symbol").and_then(|v| v.as_str()).unwrap_or("BBCA").to_string(),
                asset_type: val.get("asset_type").and_then(|v| v.as_str()).unwrap_or("stock").to_string(),
                quantity,
                avg_buy_price: val.get("avg_buy_price").and_then(|v| v.as_i64()).unwrap_or(current_price).max(0),
                current_price,
                mode: parse_mode(val.get("mode").and_then(|v| v.as_str())),
            };
            {
                let mut db = state.db.write().unwrap();
                db.investments.push(inv.clone());
            }
            state.save();
            Ok(serde_json::to_value(inv).unwrap())
        }
        "toggle_no_spend" => {
            let date = val
                .get("date")
                .and_then(|v| v.as_str())
                .map(String::from)
                .unwrap_or_else(|| Local::now().format("%Y-%m-%d").to_string());
            let mode = parse_mode(val.get("mode").and_then(|v| v.as_str()));
            let mut revoked_conflict: Option<(String, i64)> = None;
            let current_streak = {
                let mut db = state.db.write().unwrap();
                if let Some(pos) = db.streak.no_spend_dates.iter().position(|d| d == &date) {
                    db.streak.no_spend_dates.remove(pos);
                } else if let Some(tx) = db.transactions.iter().find(|t| {
                    t.date == date
                        && t.tx_type == "expense"
                        && t.mode == mode
                        && t.approval_status == "approved"
                }) {
                    revoked_conflict = Some((tx.description.clone(), tx.amount));
                } else {
                    db.streak.no_spend_dates.push(date.clone());
                    db.streak.xp += 25;
                    record_streak_activity(&mut db.streak, &date);
                }
                db.streak.current_streak
            };
            if let Some((desc, amt)) = revoked_conflict {
                return Err(format!(
                    "Ada {} (Rp {}) di tanggal itu, jadi tidak bisa ditandai tanpa belanja.",
                    desc, amt
                ));
            }
            state.save();
            Ok(json!({ "ok": true, "current_streak": current_streak }))
        }
        "set_badge_showcase" => {
            let ids: Vec<String> = val
                .get("showcase")
                .and_then(|v| v.as_array())
                .map(|arr| {
                    arr.iter()
                        .filter_map(|x| x.as_str().map(String::from))
                        .take(3)
                        .collect()
                })
                .unwrap_or_default();
            {
                let mut db = state.db.write().unwrap();
                db.streak.showcase = ids;
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "reset_streak" => {
            {
                let mut db = state.db.write().unwrap();
                db.streak.current_streak = 0;
                db.streak.last_active_date = None;
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "use_shield" => {
            let ok = {
                let mut db = state.db.write().unwrap();
                if db.streak.shields_available > 0 {
                    db.streak.shields_available -= 1;
                    db.streak.current_streak += 1;
                    true
                } else {
                    false
                }
            };
            state.save();
            Ok(json!({ "ok": ok }))
        }
        "moku_chat" => {
            let message = val.get("message").and_then(|v| v.as_str()).unwrap_or("").to_string();
            let msg = {
                let mut db = state.db.write().unwrap();
                let now = Local::now().format("%Y-%m-%d %H:%M").to_string();
                db.moku_messages.push(MokuMessage {
                    id: format!("sm-{}", &Uuid::new_v4().to_string()[..8]),
                    role: "user".into(),
                    content: message.clone(),
                    timestamp: now.clone(),
                });
                let reply = generate_moku_reply(&db, &message);
                let msg = MokuMessage {
                    id: format!("sm-{}", &Uuid::new_v4().to_string()[..8]),
                    role: "assistant".into(),
                    content: reply,
                    timestamp: now,
                };
                db.moku_messages.push(msg.clone());
                msg
            };
            state.save();
            Ok(serde_json::to_value(msg).unwrap())
        }
        "moku_ocr" => {
            let raw = val.get("raw_text").and_then(|v| v.as_str()).unwrap_or("");
            let today = Local::now().format("%Y-%m-%d").to_string();
            Ok(serde_json::to_value(parse_receipt_text(raw, &today)).unwrap())
        }
        "add_memory" => {
            let mem = MokuMemory {
                id: format!("mem-{}", &Uuid::new_v4().to_string()[..8]),
                content: val.get("content").and_then(|v| v.as_str()).unwrap_or("").to_string(),
                created_at: Local::now().format("%Y-%m-%d").to_string(),
            };
            {
                let mut db = state.db.write().unwrap();
                db.moku_memories.push(mem.clone());
            }
            state.save();
            Ok(serde_json::to_value(mem).unwrap())
        }
        "delete_memory" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.moku_memories.retain(|m| m.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "save_note" => {
            let note: MonthlyNote = serde_json::from_value(val).map_err(|e| e.to_string())?;
            {
                let mut db = state.db.write().unwrap();
                if let Some(n) = db.monthly_notes.iter_mut().find(|n| n.ym == note.ym) {
                    n.content = note.content;
                } else {
                    db.monthly_notes.push(note);
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "read_notifications" => {
            {
                let mut db = state.db.write().unwrap();
                for n in &mut db.notifications {
                    n.is_read = true;
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "update_settings" => {
            let req: UserSettings = serde_json::from_value(val).map_err(|e| e.to_string())?;
            {
                let mut db = state.db.write().unwrap();
                db.settings = req;
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "reset_db" => {
            {
                let mut db = state.db.write().unwrap();
                *db = default_seed();
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "export_csv" => {
            let scope = val.get("scope").and_then(|v| v.as_str()).unwrap_or("tx");
            let negative_expense = val
                .get("negative_expense")
                .and_then(|v| v.as_bool())
                .unwrap_or(true);
            let mode = val.get("mode").and_then(|v| v.as_str()).map(|s| parse_mode(Some(s)));
            let db = state.db.read().unwrap().clone();
            Ok(json!({ "csv": build_csv_with_options(&db, scope, negative_expense, mode) }))
        }
        "create_ticket" => {
            let ticket = SupportTicket {
                id: format!("tkt-{}", &Uuid::new_v4().to_string()[..8]),
                subject: val.get("subject").and_then(|v| v.as_str()).unwrap_or("Pertanyaan").to_string(),
                message: val.get("message").and_then(|v| v.as_str()).unwrap_or("").to_string(),
                status: "Terkirim".into(),
                created_at: Local::now().format("%Y-%m-%d %H:%M").to_string(),
            };
            {
                let mut db = state.db.write().unwrap();
                db.tickets.insert(0, ticket.clone());
            }
            state.save();
            Ok(serde_json::to_value(ticket).unwrap())
        }
        "delete_goal" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.goals.retain(|g| g.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "delete_debt" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.debts.retain(|d| d.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "delete_recurring" => {
            let id = val.get("id").and_then(|v| v.as_str()).unwrap_or("");
            {
                let mut db = state.db.write().unwrap();
                db.recurrings.retain(|r| r.id != id);
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "update_couple" => {
            {
                let mut db = state.db.write().unwrap();
                if let Some(name) = val.get("name").and_then(|v| v.as_str()) {
                    if !name.trim().is_empty() {
                        db.couple.name = name.trim().to_string();
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "update_business" => {
            {
                let mut db = state.db.write().unwrap();
                if let Some(name) = val.get("name").and_then(|v| v.as_str()) {
                    if !name.trim().is_empty() {
                        db.business.name = name.trim().to_string();
                    }
                }
            }
            state.save();
            Ok(json!({ "ok": true }))
        }
        "add_business_member" => {
            let m = BusinessMember {
                id: format!("bm-{}", &Uuid::new_v4().to_string()[..8]),
                name: val.get("name").and_then(|v| v.as_str()).unwrap_or("Anggota").to_string(),
                email: val.get("email").and_then(|v| v.as_str()).unwrap_or("").to_string(),
                role: val.get("role").and_then(|v| v.as_str()).unwrap_or("staff").to_string(),
            };
            {
                let mut db = state.db.write().unwrap();
                db.business.members.push(m.clone());
            }
            state.save();
            Ok(serde_json::to_value(m).unwrap())
        }
        _ => Err(format!("Unknown action: {action}")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn test_db_with_wallet() -> AppDatabase {
        let mut db = default_seed();
        db.wallets.push(Wallet {
            id: "w-cash".into(),
            name: "Tunai".into(),
            kind: WalletKind::Cash,
            balance: 500_000,
            initial_balance: 500_000,
            currency: "IDR".into(),
            color: "#22C55E".into(),
            icon: "cash".into(),
            exclude_from_balance: false,
            credit_limit: None,
            billing_date: None,
            due_date: None,
            mode: WorkspaceMode::Personal,
        });
        db
    }

    #[test]
    fn test_transaction_updates_wallet_balance() {
        let mut db = test_db_with_wallet();
        let before = db.wallets.iter().find(|w| w.id == "w-cash").unwrap().balance;
        insert_transaction_inner(
            &mut db,
            CreateTxReq {
                tx_type: "expense".into(),
                amount: 25_000,
                date: Some("2026-04-11".into()),
                time: Some("10:00".into()),
                description: Some("Snack".into()),
                category_id: Some("cat-food".into()),
                wallet_id: "w-cash".into(),
                to_wallet_id: None,
                admin_fee: None,
                notes: None,
                mode: Some(WorkspaceMode::Personal),
                is_prive: None,
                approval_status: None,
            },
        );
        let after = db.wallets.iter().find(|w| w.id == "w-cash").unwrap().balance;
        assert_eq!(after, before - 25_000);
    }

    #[test]
    fn test_health_report_computes_net_worth() {
        let mut db = test_db_with_wallet();
        let ym = Local::now().format("%Y-%m").to_string();
        let today = Local::now().format("%Y-%m-%d").to_string();
        insert_transaction_inner(
            &mut db,
            CreateTxReq {
                tx_type: "income".into(),
                amount: 5_000_000,
                date: Some(today),
                time: Some("09:00".into()),
                description: Some("Gaji".into()),
                category_id: Some("cat-salary".into()),
                wallet_id: "w-cash".into(),
                to_wallet_id: None,
                admin_fee: None,
                notes: None,
                mode: Some(WorkspaceMode::Personal),
                is_prive: None,
                approval_status: None,
            },
        );
        let rep = compute_health_report(&db, &WorkspaceMode::Personal, &ym, 15);
        assert_eq!(rep.net_worth, 5_500_000);
        assert!(rep.score >= 50);
    }
}
