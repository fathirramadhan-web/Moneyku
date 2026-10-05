use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Default, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum WorkspaceMode {
    #[default]
    Personal,
    Couple,
    Business,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum WalletKind {
    Bank,
    Ewallet,
    Cash,
    CreditCard,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Wallet {
    pub id: String,
    pub name: String,
    pub kind: WalletKind,
    pub balance: i64,
    pub initial_balance: i64,
    pub currency: String,
    pub color: String,
    pub icon: String,
    pub exclude_from_balance: bool,
    pub credit_limit: Option<i64>,
    pub billing_date: Option<u8>,
    pub due_date: Option<u8>,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Category {
    pub id: String,
    pub name: String,
    pub tx_type: String, // "expense" | "income"
    pub icon: String,
    pub color: String,
    pub budget_group: String, // "needs" | "wants" | "savings" | "income"
    pub parent_id: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub id: String,
    pub tx_type: String, // "expense" | "income" | "transfer"
    pub amount: i64,
    pub date: String, // YYYY-MM-DD
    pub time: String, // HH:MM
    pub description: String,
    pub category_id: Option<String>,
    pub wallet_id: String,
    pub to_wallet_id: Option<String>,
    pub admin_fee: i64,
    pub notes: String,
    pub mode: WorkspaceMode,
    pub approval_status: String, // "approved" | "pending" | "rejected"
    pub submitted_by: String,
    pub is_prive: bool,
    pub split_id: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Budget {
    pub id: String,
    pub category_id: String,
    pub amount: i64,
    pub month: u32,
    pub year: i32,
    pub group: String, // "needs" | "wants" | "savings"
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Goal {
    pub id: String,
    pub name: String,
    pub icon: String,
    pub color: String,
    pub target_amount: i64,
    pub current_amount: i64,
    pub locked_amount: i64,
    pub deadline: String,
    pub wallet_id: Option<String>,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DebtPayment {
    pub id: String,
    pub amount: i64,
    pub date: String,
    pub wallet_id: String,
    pub notes: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Debt {
    pub id: String,
    pub debt_type: String, // "owed_by_me" | "owed_to_me"
    pub person_name: String,
    pub person_icon: String,
    pub amount: i64,
    pub remaining_amount: i64,
    pub due_date: Option<String>,
    pub description: String,
    pub is_paid: bool,
    pub is_archived: bool,
    pub wallet_id: Option<String>,
    pub split_id: Option<String>,
    pub payments: Vec<DebtPayment>,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SplitMember {
    pub name: String,
    pub amount: i64,
    pub is_me: bool,
    pub is_paid: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SplitItem {
    pub name: String,
    pub amount: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SplitBill {
    pub id: String,
    pub label: String,
    pub date: String,
    pub total: i64,
    pub payer: String,
    pub category_id: String,
    pub share_token: String,
    pub members: Vec<SplitMember>,
    pub items: Vec<SplitItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Recurring {
    pub id: String,
    pub name: String,
    pub amount: i64,
    pub tx_type: String,
    pub frequency: String, // "monthly" | "weekly" | "yearly"
    pub next_date: String,
    pub category_id: String,
    pub wallet_id: String,
    pub is_active: bool,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Installment {
    pub id: String,
    pub name: String,
    pub total_amount: i64,
    pub monthly_amount: i64,
    pub total_months: u32,
    pub paid_months: u32,
    pub start_date: String,
    pub wallet_id: String,
    pub status: String, // "active" | "completed"
    #[serde(default)]
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct FixedAsset {
    pub id: String,
    pub name: String,
    pub category: String, // "electronics" | "gold" | "property" | "vehicle" | "other"
    pub purchase_price: i64,
    pub current_value: i64,
    pub purchase_date: String,
    pub is_sold: bool,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Investment {
    pub id: String,
    pub name: String,
    pub symbol: String,
    pub asset_type: String, // "stock" | "crypto" | "etf" | "mutual_fund" | "metal"
    pub quantity: f64,
    pub avg_buy_price: i64,
    pub current_price: i64,
    pub mode: WorkspaceMode,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StreakState {
    pub current_streak: u32,
    pub longest_streak: u32,
    pub total_days: u32,
    pub shields_available: u32,
    pub xp: u32,
    pub no_spend_dates: Vec<String>,
    pub unlocked_badges: Vec<String>,
    #[serde(default)]
    pub showcase: Vec<String>,
    #[serde(default)]
    pub last_active_date: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MokuMessage {
    pub id: String,
    pub role: String, // "user" | "assistant"
    pub content: String,
    pub timestamp: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MokuMemory {
    pub id: String,
    pub content: String,
    pub created_at: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CoupleMember {
    pub id: String,
    pub name: String,
    pub role: String,
    pub avatar: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CoupleSpace {
    pub id: String,
    pub name: String,
    pub invite_code: String,
    pub expires_at: String,
    pub members: Vec<CoupleMember>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BusinessMember {
    pub id: String,
    pub name: String,
    pub email: String,
    pub role: String, // "owner" | "manager" | "staff"
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BusinessOrg {
    pub id: String,
    pub name: String,
    pub tier: String,
    pub currency: String,
    pub expires_at: String,
    pub members: Vec<BusinessMember>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct NotificationItem {
    pub id: String,
    pub title: String,
    pub body: String,
    pub is_read: bool,
    pub created_at: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MonthlyNote {
    pub ym: String, // YYYY-MM
    pub content: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SupportTicket {
    pub id: String,
    pub subject: String,
    pub message: String,
    pub status: String,
    pub created_at: String,
}

fn default_true() -> bool {
    true
}
fn default_display_mode() -> String {
    "dua_warna".into()
}
fn default_accent_theme() -> String {
    "mint".into()
}
fn default_emergency_mult() -> u8 {
    3
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UserSettings {
    pub full_name: String,
    pub email: String,
    pub plan: String,
    pub theme: String,      // "glass-dark" | "glass-light"
    pub language: String,   // "id" | "en"
    pub currency: String,   // "IDR" | "USD"
    pub payday: u8,
    pub budget_alert: bool,
    pub deduct_cc_from_total: bool,
    pub pin_enabled: bool,
    pub pin_code: String,
    pub moku_enabled: bool,
    pub balance_hidden: bool,
    #[serde(default = "default_display_mode")]
    pub display_mode: String, // "dua_warna" | "terang" | "gelap"
    #[serde(default = "default_accent_theme")]
    pub accent_theme: String, // "mint" | "ocean" | "amber" | "violet"
    #[serde(default = "default_true")]
    pub ticker_enabled: bool,
    #[serde(default = "default_true")]
    pub ticker_marquee: bool,
    #[serde(default)]
    pub navbar_glass: bool,
    #[serde(default = "default_true")]
    pub show_no_spend_card: bool,
    #[serde(default = "default_true")]
    pub show_balance_hint: bool,
    #[serde(default)]
    pub title_first: bool,
    #[serde(default = "default_emergency_mult")]
    pub emergency_multiplier: u8,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AppDatabase {
    pub settings: UserSettings,
    pub wallets: Vec<Wallet>,
    pub categories: Vec<Category>,
    pub transactions: Vec<Transaction>,
    pub budgets: Vec<Budget>,
    pub goals: Vec<Goal>,
    pub debts: Vec<Debt>,
    pub splits: Vec<SplitBill>,
    pub recurrings: Vec<Recurring>,
    pub installments: Vec<Installment>,
    pub fixed_assets: Vec<FixedAsset>,
    pub investments: Vec<Investment>,
    pub streak: StreakState,
    pub moku_messages: Vec<MokuMessage>,
    pub moku_memories: Vec<MokuMemory>,
    pub couple: CoupleSpace,
    pub business: BusinessOrg,
    pub notifications: Vec<NotificationItem>,
    pub monthly_notes: Vec<MonthlyNote>,
    #[serde(default)]
    pub tickets: Vec<SupportTicket>,
}
