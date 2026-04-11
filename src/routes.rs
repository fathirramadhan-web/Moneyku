use crate::finance::{
    compute_health_report, eval_math_expr, generate_savvy_reply, parse_receipt_text, HealthReport,
    ParsedReceipt,
};
use crate::models::*;
use crate::store::{default_seed, AppState};
use axum::{
    extract::{Path, Query, State},
    http::{header, StatusCode},
    response::IntoResponse,
    routing::{delete, get, post, put},
    Json, Router,
};
use chrono::Local;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use uuid::Uuid;

pub fn api_router() -> Router<AppState> {
    Router::new()
        .route("/health", get(health))
        .route("/state", get(get_state))
        .route("/math/eval", post(eval_math))
        .route("/transactions", post(create_transaction))
        .route("/transactions/:id", delete(delete_transaction))
        .route("/transactions/:id/approve", post(approve_transaction))
        .route("/transactions/:id/reject", post(reject_transaction))
        .route("/wallets", post(create_wallet))
        .route("/wallets/:id", put(update_wallet).delete(delete_wallet))
        .route("/categories", post(create_category))
        .route("/budgets", post(upsert_budget))
        .route("/budgets/copy-prev", post(copy_prev_budgets))
        .route("/goals", post(create_goal))
        .route("/goals/:id/contribute", post(contribute_goal))
        .route("/goals/:id/toggle-lock", post(toggle_goal_lock))
        .route("/debts", post(create_debt))
        .route("/debts/:id/pay", post(pay_debt))
        .route("/debts/:id/archive", post(archive_debt))
        .route("/splits", post(create_split))
        .route("/splits/:id/toggle-member", post(toggle_split_member))
        .route("/recurrings", post(create_recurring))
        .route("/recurrings/:id/toggle", post(toggle_recurring))
        .route("/installments", post(create_installment))
        .route("/installments/:id/pay", post(pay_installment))
        .route("/assets", post(create_fixed_asset))
        .route("/investments", post(create_investment))
        .route("/streak/no-spend", post(toggle_no_spend))
        .route("/streak/use-shield", post(use_shield))
        .route("/savvy/chat", post(savvy_chat))
        .route("/savvy/ocr", post(savvy_ocr))
        .route("/savvy/memory", post(add_savvy_memory))
        .route("/savvy/memory/:id", delete(delete_savvy_memory))
        .route("/notes", post(save_monthly_note))
        .route("/notifications/read-all", post(read_all_notifications))
        .route("/settings", put(update_settings))
        .route("/reset", post(reset_database))
        .route("/export/csv", get(export_csv))
}

async fn health() -> Json<Value> {
    Json(json!({ "ok": true, "app": "Moneyku" }))
}

#[derive(Deserialize)]
pub struct StateQuery {
    pub mode: Option<String>,
    pub ym: Option<String>,
}

#[derive(Serialize)]
pub struct StateResponse {
    pub db: AppDatabase,
    pub report: HealthReport,
    pub mode: WorkspaceMode,
    pub ym: String,
}

fn parse_mode(s: Option<&str>) -> WorkspaceMode {
    match s.unwrap_or("personal") {
        "couple" => WorkspaceMode::Couple,
        "business" => WorkspaceMode::Business,
        _ => WorkspaceMode::Personal,
    }
}

async fn get_state(
    State(state): State<AppState>,
    Query(q): Query<StateQuery>,
) -> Json<StateResponse> {
    let mode = parse_mode(q.mode.as_deref());
    let ym = q
        .ym
        .unwrap_or_else(|| Local::now().format("%Y-%m").to_string());
    let db = state.db.read().unwrap().clone();
    let report = compute_health_report(&db, &mode, &ym, 15);
    Json(StateResponse {
        db,
        report,
        mode,
        ym,
    })
}

#[derive(Deserialize)]
struct MathReq {
    expr: String,
}

async fn eval_math(Json(req): Json<MathReq>) -> Json<Value> {
    match eval_math_expr(&req.expr) {
        Ok(value) => Json(json!({ "ok": true, "value": value })),
        Err(err) => Json(json!({ "ok": false, "error": err })),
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
}

fn apply_wallet_delta(wallets: &mut [Wallet], wallet_id: &str, delta: i64) {
    if let Some(w) = wallets.iter_mut().find(|w| w.id == wallet_id) {
        w.balance += delta;
    }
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

    match req.tx_type.as_str() {
        "expense" => apply_wallet_delta(&mut db.wallets, &req.wallet_id, -req.amount),
        "income" => apply_wallet_delta(&mut db.wallets, &req.wallet_id, req.amount),
        "transfer" => {
            apply_wallet_delta(&mut db.wallets, &req.wallet_id, -(req.amount + admin_fee));
            if let Some(ref to_id) = req.to_wallet_id {
                apply_wallet_delta(&mut db.wallets, to_id, req.amount);
            }
        }
        _ => {}
    }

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
        approval_status: "approved".into(),
        submitted_by: db.settings.full_name.clone(),
        is_prive: req.is_prive.unwrap_or(false),
        split_id: None,
    };

    db.transactions.insert(0, tx.clone());
    db.streak.xp += 15;
    tx
}

async fn create_transaction(
    State(state): State<AppState>,
    Json(req): Json<CreateTxReq>,
) -> (StatusCode, Json<Transaction>) {
    let tx = {
        let mut db = state.db.write().unwrap();
        insert_transaction_inner(&mut db, req)
    };
    state.save();
    (StatusCode::CREATED, Json(tx))
}

async fn delete_transaction(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(pos) = db.transactions.iter().position(|t| t.id == id) {
            let tx = db.transactions.remove(pos);
            if tx.approval_status == "approved" {
                match tx.tx_type.as_str() {
                    "expense" => apply_wallet_delta(&mut db.wallets, &tx.wallet_id, tx.amount),
                    "income" => apply_wallet_delta(&mut db.wallets, &tx.wallet_id, -tx.amount),
                    "transfer" => {
                        apply_wallet_delta(
                            &mut db.wallets,
                            &tx.wallet_id,
                            tx.amount + tx.admin_fee,
                        );
                        if let Some(ref to_id) = tx.to_wallet_id {
                            apply_wallet_delta(&mut db.wallets, to_id, -tx.amount);
                        }
                    }
                    _ => {}
                }
            }
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn approve_transaction(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(idx) = db.transactions.iter().position(|t| t.id == id) {
            if db.transactions[idx].approval_status == "pending" {
                db.transactions[idx].approval_status = "approved".into();
                let tx = db.transactions[idx].clone();
                match tx.tx_type.as_str() {
                    "expense" => apply_wallet_delta(&mut db.wallets, &tx.wallet_id, -tx.amount),
                    "income" => apply_wallet_delta(&mut db.wallets, &tx.wallet_id, tx.amount),
                    _ => {}
                }
            }
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn reject_transaction(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(tx) = db.transactions.iter_mut().find(|t| t.id == id) {
            tx.approval_status = "rejected".into();
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateWalletReq {
    name: String,
    kind: WalletKind,
    balance: i64,
    color: Option<String>,
    icon: Option<String>,
    credit_limit: Option<i64>,
    mode: Option<WorkspaceMode>,
}

async fn create_wallet(
    State(state): State<AppState>,
    Json(req): Json<CreateWalletReq>,
) -> (StatusCode, Json<Wallet>) {
    let w = Wallet {
        id: format!("w-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        exclude_from_balance: req.kind == WalletKind::CreditCard,
        kind: req.kind,
        balance: req.balance,
        initial_balance: req.balance,
        currency: "IDR".into(),
        color: req.color.unwrap_or_else(|| "#10B981".into()),
        icon: req.icon.unwrap_or_else(|| "💳".into()),
        credit_limit: req.credit_limit,
        billing_date: Some(15),
        due_date: Some(25),
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.wallets.push(w.clone());
    }
    state.save();
    (StatusCode::CREATED, Json(w))
}

#[derive(Deserialize)]
struct UpdateWalletReq {
    name: Option<String>,
    balance: Option<i64>,
    exclude_from_balance: Option<bool>,
}

async fn update_wallet(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(req): Json<UpdateWalletReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(w) = db.wallets.iter_mut().find(|w| w.id == id) {
            if let Some(name) = req.name {
                w.name = name;
            }
            if let Some(balance) = req.balance {
                w.balance = balance;
            }
            if let Some(ex) = req.exclude_from_balance {
                w.exclude_from_balance = ex;
            }
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn delete_wallet(State(state): State<AppState>, Path(id): Path<String>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        db.wallets.retain(|w| w.id != id);
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateCategoryReq {
    name: String,
    tx_type: String,
    icon: Option<String>,
    color: Option<String>,
    budget_group: Option<String>,
    parent_id: Option<String>,
}

async fn create_category(
    State(state): State<AppState>,
    Json(req): Json<CreateCategoryReq>,
) -> Json<Category> {
    let cat = Category {
        id: format!("cat-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        tx_type: req.tx_type,
        icon: req.icon.unwrap_or_else(|| "🏷️".into()),
        color: req.color.unwrap_or_else(|| "#10B981".into()),
        budget_group: req.budget_group.unwrap_or_else(|| "wants".into()),
        parent_id: req.parent_id,
    };
    {
        let mut db = state.db.write().unwrap();
        db.categories.push(cat.clone());
    }
    state.save();
    Json(cat)
}

#[derive(Deserialize)]
struct UpsertBudgetReq {
    category_id: String,
    amount: i64,
    month: u32,
    year: i32,
    group: Option<String>,
    mode: Option<WorkspaceMode>,
}

async fn upsert_budget(
    State(state): State<AppState>,
    Json(req): Json<UpsertBudgetReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        let mode = req.mode.unwrap_or(WorkspaceMode::Personal);
        if let Some(b) = db.budgets.iter_mut().find(|b| {
            b.category_id == req.category_id
                && b.month == req.month
                && b.year == req.year
                && b.mode == mode
        }) {
            b.amount = req.amount;
        } else {
            db.budgets.push(Budget {
                id: format!("b-{}", &Uuid::new_v4().to_string()[..8]),
                category_id: req.category_id,
                amount: req.amount,
                month: req.month,
                year: req.year,
                group: req.group.unwrap_or_else(|| "needs".into()),
                mode,
            });
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CopyBudgetReq {
    month: u32,
    year: i32,
    mode: Option<WorkspaceMode>,
}

async fn copy_prev_budgets(
    State(state): State<AppState>,
    Json(req): Json<CopyBudgetReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        let mode = req.mode.unwrap_or(WorkspaceMode::Personal);
        let existing_cats: Vec<String> = db
            .budgets
            .iter()
            .filter(|b| b.month == req.month && b.year == req.year && b.mode == mode)
            .map(|b| b.category_id.clone())
            .collect();
        let mut additions = Vec::new();
        for cat in &db.categories {
            if cat.tx_type == "expense" && cat.parent_id.is_none() && !existing_cats.contains(&cat.id) {
                additions.push(Budget {
                    id: format!("b-{}", &Uuid::new_v4().to_string()[..8]),
                    category_id: cat.id.clone(),
                    amount: 500_000,
                    month: req.month,
                    year: req.year,
                    group: cat.budget_group.clone(),
                    mode: mode.clone(),
                });
            }
        }
        db.budgets.extend(additions);
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateGoalReq {
    name: String,
    icon: Option<String>,
    color: Option<String>,
    target_amount: i64,
    current_amount: Option<i64>,
    deadline: Option<String>,
    mode: Option<WorkspaceMode>,
}

async fn create_goal(
    State(state): State<AppState>,
    Json(req): Json<CreateGoalReq>,
) -> Json<Goal> {
    let goal = Goal {
        id: format!("g-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        icon: req.icon.unwrap_or_else(|| "🎯".into()),
        color: req.color.unwrap_or_else(|| "#10B981".into()),
        target_amount: req.target_amount,
        current_amount: req.current_amount.unwrap_or(0),
        locked_amount: 0,
        deadline: req.deadline.unwrap_or_else(|| "2027-12-31".into()),
        wallet_id: None,
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.goals.push(goal.clone());
    }
    state.save();
    Json(goal)
}

#[derive(Deserialize)]
struct ContributeGoalReq {
    amount: i64,
}

async fn contribute_goal(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(req): Json<ContributeGoalReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(g) = db.goals.iter_mut().find(|g| g.id == id) {
            g.current_amount = (g.current_amount + req.amount).min(g.target_amount);
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn toggle_goal_lock(State(state): State<AppState>, Path(id): Path<String>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(g) = db.goals.iter_mut().find(|g| g.id == id) {
            if g.locked_amount > 0 {
                g.locked_amount = 0;
            } else {
                g.locked_amount = g.current_amount;
            }
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateDebtReq {
    debt_type: String,
    person_name: String,
    person_icon: Option<String>,
    amount: i64,
    due_date: Option<String>,
    description: Option<String>,
    wallet_id: Option<String>,
    mode: Option<WorkspaceMode>,
}

async fn create_debt(
    State(state): State<AppState>,
    Json(req): Json<CreateDebtReq>,
) -> Json<Debt> {
    let debt = Debt {
        id: format!("d-{}", &Uuid::new_v4().to_string()[..8]),
        debt_type: req.debt_type,
        person_name: req.person_name,
        person_icon: req.person_icon.unwrap_or_else(|| "🧑".into()),
        amount: req.amount,
        remaining_amount: req.amount,
        due_date: req.due_date,
        description: req.description.unwrap_or_default(),
        is_paid: false,
        is_archived: false,
        wallet_id: req.wallet_id,
        split_id: None,
        payments: vec![],
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.debts.insert(0, debt.clone());
    }
    state.save();
    Json(debt)
}

#[derive(Deserialize)]
struct PayDebtReq {
    amount: i64,
    wallet_id: Option<String>,
    notes: Option<String>,
}

async fn pay_debt(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(req): Json<PayDebtReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        let today = Local::now().format("%Y-%m-%d").to_string();
        let mut wallet_delta: Option<(String, i64)> = None;
        if let Some(d) = db.debts.iter_mut().find(|d| d.id == id) {
            let pay = req.amount.min(d.remaining_amount).max(0);
            d.remaining_amount -= pay;
            if d.remaining_amount == 0 {
                d.is_paid = true;
            }
            let wid = req
                .wallet_id
                .or_else(|| d.wallet_id.clone())
                .unwrap_or_else(|| "w-bca".into());
            d.payments.push(DebtPayment {
                id: format!("dp-{}", &Uuid::new_v4().to_string()[..8]),
                amount: pay,
                date: today,
                wallet_id: wid.clone(),
                notes: req.notes.unwrap_or_else(|| "Pembayaran".into()),
            });
            let signed = if d.debt_type == "owed_by_me" {
                -pay
            } else {
                pay
            };
            wallet_delta = Some((wid, signed));
        }
        if let Some((wid, delta)) = wallet_delta {
            apply_wallet_delta(&mut db.wallets, &wid, delta);
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn archive_debt(State(state): State<AppState>, Path(id): Path<String>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(d) = db.debts.iter_mut().find(|d| d.id == id) {
            d.is_archived = !d.is_archived;
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateSplitReq {
    label: String,
    total: i64,
    participants: Vec<String>,
    category_id: Option<String>,
}

async fn create_split(
    State(state): State<AppState>,
    Json(req): Json<CreateSplitReq>,
) -> Json<SplitBill> {
    let count = (req.participants.len() + 1) as i64;
    let share = req.total / count.max(1);
    let payer = {
        let db = state.db.read().unwrap();
        db.settings.full_name.clone()
    };
    let mut members = vec![SplitMember {
        name: payer.clone(),
        amount: share,
        is_me: true,
        is_paid: true,
    }];
    for p in req.participants {
        if !p.trim().is_empty() {
            members.push(SplitMember {
                name: p.trim().to_string(),
                amount: share,
                is_me: false,
                is_paid: false,
            });
        }
    }
    let split = SplitBill {
        id: format!("sp-{}", &Uuid::new_v4().to_string()[..8]),
        label: req.label,
        date: Local::now().format("%Y-%m-%d").to_string(),
        total: req.total,
        payer,
        category_id: req.category_id.unwrap_or_else(|| "cat-food".into()),
        share_token: Uuid::new_v4().to_string()[..8].to_string(),
        members,
        items: vec![],
    };
    {
        let mut db = state.db.write().unwrap();
        db.splits.insert(0, split.clone());
    }
    state.save();
    Json(split)
}

#[derive(Deserialize)]
struct ToggleSplitMemberReq {
    index: usize,
}

async fn toggle_split_member(
    State(state): State<AppState>,
    Path(id): Path<String>,
    Json(req): Json<ToggleSplitMemberReq>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(sp) = db.splits.iter_mut().find(|s| s.id == id) {
            if let Some(m) = sp.members.get_mut(req.index) {
                m.is_paid = !m.is_paid;
            }
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateRecurringReq {
    name: String,
    amount: i64,
    tx_type: String,
    frequency: String,
    next_date: String,
    category_id: Option<String>,
    wallet_id: Option<String>,
    mode: Option<WorkspaceMode>,
}

async fn create_recurring(
    State(state): State<AppState>,
    Json(req): Json<CreateRecurringReq>,
) -> Json<Recurring> {
    let r = Recurring {
        id: format!("rec-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        amount: req.amount,
        tx_type: req.tx_type,
        frequency: req.frequency,
        next_date: req.next_date,
        category_id: req.category_id.unwrap_or_else(|| "cat-bills".into()),
        wallet_id: req.wallet_id.unwrap_or_else(|| "w-bca".into()),
        is_active: true,
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.recurrings.push(r.clone());
    }
    state.save();
    Json(r)
}

async fn toggle_recurring(State(state): State<AppState>, Path(id): Path<String>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(r) = db.recurrings.iter_mut().find(|r| r.id == id) {
            r.is_active = !r.is_active;
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateInstallmentReq {
    name: String,
    total_amount: i64,
    total_months: u32,
    wallet_id: Option<String>,
}

async fn create_installment(
    State(state): State<AppState>,
    Json(req): Json<CreateInstallmentReq>,
) -> Json<Installment> {
    let monthly = req.total_amount / req.total_months.max(1) as i64;
    let inst = Installment {
        id: format!("inst-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        total_amount: req.total_amount,
        monthly_amount: monthly,
        total_months: req.total_months,
        paid_months: 0,
        start_date: Local::now().format("%Y-%m-%d").to_string(),
        wallet_id: req.wallet_id.unwrap_or_else(|| "w-cc-bca".into()),
        status: "active".into(),
    };
    {
        let mut db = state.db.write().unwrap();
        db.installments.push(inst.clone());
    }
    state.save();
    Json(inst)
}

async fn pay_installment(State(state): State<AppState>, Path(id): Path<String>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        let mut pay_info: Option<(String, i64)> = None;
        if let Some(inst) = db.installments.iter_mut().find(|i| i.id == id) {
            if inst.paid_months < inst.total_months {
                inst.paid_months += 1;
                if inst.paid_months >= inst.total_months {
                    inst.status = "completed".into();
                }
                pay_info = Some((inst.wallet_id.clone(), inst.monthly_amount));
            }
        }
        if let Some((wid, amt)) = pay_info {
            apply_wallet_delta(&mut db.wallets, &wid, -amt);
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

#[derive(Deserialize)]
struct CreateAssetReq {
    name: String,
    category: String,
    purchase_price: i64,
    current_value: i64,
    mode: Option<WorkspaceMode>,
}

async fn create_fixed_asset(
    State(state): State<AppState>,
    Json(req): Json<CreateAssetReq>,
) -> Json<FixedAsset> {
    let fa = FixedAsset {
        id: format!("fa-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        category: req.category,
        purchase_price: req.purchase_price,
        current_value: req.current_value,
        purchase_date: Local::now().format("%Y-%m-%d").to_string(),
        is_sold: false,
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.fixed_assets.push(fa.clone());
    }
    state.save();
    Json(fa)
}

#[derive(Deserialize)]
struct CreateInvReq {
    name: String,
    symbol: String,
    asset_type: String,
    quantity: f64,
    avg_buy_price: i64,
    current_price: i64,
    mode: Option<WorkspaceMode>,
}

async fn create_investment(
    State(state): State<AppState>,
    Json(req): Json<CreateInvReq>,
) -> Json<Investment> {
    let inv = Investment {
        id: format!("inv-{}", &Uuid::new_v4().to_string()[..8]),
        name: req.name,
        symbol: req.symbol,
        asset_type: req.asset_type,
        quantity: req.quantity,
        avg_buy_price: req.avg_buy_price,
        current_price: req.current_price,
        mode: req.mode.unwrap_or(WorkspaceMode::Personal),
    };
    {
        let mut db = state.db.write().unwrap();
        db.investments.push(inv.clone());
    }
    state.save();
    Json(inv)
}

#[derive(Deserialize)]
struct NoSpendReq {
    date: Option<String>,
}

async fn toggle_no_spend(
    State(state): State<AppState>,
    Json(req): Json<NoSpendReq>,
) -> Json<Value> {
    let date = req
        .date
        .unwrap_or_else(|| Local::now().format("%Y-%m-%d").to_string());
    {
        let mut db = state.db.write().unwrap();
        if let Some(pos) = db.streak.no_spend_dates.iter().position(|d| d == &date) {
            db.streak.no_spend_dates.remove(pos);
        } else {
            db.streak.no_spend_dates.push(date);
            db.streak.xp += 25;
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn use_shield(State(state): State<AppState>) -> Json<Value> {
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
    Json(json!({ "ok": ok }))
}

#[derive(Deserialize)]
struct ChatReq {
    message: String,
}

async fn savvy_chat(
    State(state): State<AppState>,
    Json(req): Json<ChatReq>,
) -> Json<SavvyMessage> {
    let reply_msg = {
        let mut db = state.db.write().unwrap();
        let now = Local::now().format("%Y-%m-%d %H:%M").to_string();
        db.savvy_messages.push(SavvyMessage {
            id: format!("sm-{}", &Uuid::new_v4().to_string()[..8]),
            role: "user".into(),
            content: req.message.clone(),
            timestamp: now.clone(),
        });
        let reply = generate_savvy_reply(&db, &req.message);
        let msg = SavvyMessage {
            id: format!("sm-{}", &Uuid::new_v4().to_string()[..8]),
            role: "assistant".into(),
            content: reply,
            timestamp: now,
        };
        db.savvy_messages.push(msg.clone());
        msg
    };
    state.save();
    Json(reply_msg)
}

#[derive(Deserialize)]
struct OcrReq {
    raw_text: String,
}

async fn savvy_ocr(Json(req): Json<OcrReq>) -> Json<ParsedReceipt> {
    let today = Local::now().format("%Y-%m-%d").to_string();
    Json(parse_receipt_text(&req.raw_text, &today))
}

#[derive(Deserialize)]
struct MemoryReq {
    content: String,
}

async fn add_savvy_memory(
    State(state): State<AppState>,
    Json(req): Json<MemoryReq>,
) -> Json<SavvyMemory> {
    let mem = SavvyMemory {
        id: format!("mem-{}", &Uuid::new_v4().to_string()[..8]),
        content: req.content,
        created_at: Local::now().format("%Y-%m-%d").to_string(),
    };
    {
        let mut db = state.db.write().unwrap();
        db.savvy_memories.push(mem.clone());
    }
    state.save();
    Json(mem)
}

async fn delete_savvy_memory(
    State(state): State<AppState>,
    Path(id): Path<String>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        db.savvy_memories.retain(|m| m.id != id);
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn save_monthly_note(
    State(state): State<AppState>,
    Json(req): Json<MonthlyNote>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        if let Some(n) = db.monthly_notes.iter_mut().find(|n| n.ym == req.ym) {
            n.content = req.content;
        } else {
            db.monthly_notes.push(req);
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn read_all_notifications(State(state): State<AppState>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        for n in &mut db.notifications {
            n.is_read = true;
        }
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn update_settings(
    State(state): State<AppState>,
    Json(req): Json<UserSettings>,
) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        db.settings = req;
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn reset_database(State(state): State<AppState>) -> Json<Value> {
    {
        let mut db = state.db.write().unwrap();
        *db = default_seed();
    }
    state.save();
    Json(json!({ "ok": true }))
}

async fn export_csv(State(state): State<AppState>) -> impl IntoResponse {
    let db = state.db.read().unwrap().clone();
    let mut csv = String::from("Tanggal,Waktu,Mode,Tipe,Deskripsi,Kategori,Dompet,Nominal,Catatan\n");
    for tx in &db.transactions {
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
        csv.push_str(&format!(
            "{},{},{:?},{},{},{},{},{},{}\n",
            tx.date,
            tx.time,
            tx.mode,
            tx.tx_type,
            tx.description.replace(',', " "),
            cat_name.replace(',', " "),
            wallet_name.replace(',', " "),
            tx.amount,
            tx.notes.replace(',', " ")
        ));
    }
    (
        [
            (header::CONTENT_TYPE, "text/csv; charset=utf-8"),
            (
                header::CONTENT_DISPOSITION,
                "attachment; filename=\"moneyku-transaksi.csv\"",
            ),
        ],
        csv,
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_transaction_updates_wallet_balance() {
        let mut db = default_seed();
        let before = db
            .wallets
            .iter()
            .find(|w| w.id == "w-cash")
            .unwrap()
            .balance;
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
            },
        );
        let after = db
            .wallets
            .iter()
            .find(|w| w.id == "w-cash")
            .unwrap()
            .balance;
        assert_eq!(after, before - 25_000);
    }

    #[test]
    fn test_health_report_computes_net_worth() {
        let db = default_seed();
        let ym = Local::now().format("%Y-%m").to_string();
        let rep = compute_health_report(&db, &WorkspaceMode::Personal, &ym, 15);
        assert!(rep.net_worth > 0);
        assert!(rep.score >= 50);
    }
}
