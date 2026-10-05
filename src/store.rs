use crate::models::*;
use chrono::Local;
use std::path::PathBuf;
use std::sync::{Arc, RwLock};

#[derive(Clone)]
pub struct AppState {
    pub db: Arc<RwLock<AppDatabase>>,
    pub data_path: PathBuf,
}

impl AppState {
    pub fn load_or_seed(path: PathBuf) -> Self {
        if let Some(parent) = path.parent() {
            let _ = std::fs::create_dir_all(parent);
        }
        let db = if path.exists() {
            match std::fs::read_to_string(&path)
                .ok()
                .and_then(|s| serde_json::from_str::<AppDatabase>(&s).ok())
            {
                Some(loaded) => loaded,
                None => default_seed(),
            }
        } else {
            let seeded = default_seed();
            if let Ok(json) = serde_json::to_string_pretty(&seeded) {
                let _ = std::fs::write(&path, json);
            }
            seeded
        };
        Self {
            db: Arc::new(RwLock::new(db)),
            data_path: path,
        }
    }

    pub fn save(&self) {
        if let Ok(guard) = self.db.read() {
            if let Ok(json) = serde_json::to_string_pretty(&*guard) {
                let _ = std::fs::write(&self.data_path, json);
            }
        }
    }
}

pub fn default_categories() -> Vec<Category> {
    vec![
        Category {
            id: "cat-food".into(),
            name: "Makan & Minum".into(),
            tx_type: "expense".into(),
            icon: "food".into(),
            color: "#F97316".into(),
            budget_group: "needs".into(),
            parent_id: None,
        },
        Category {
            id: "cat-coffee".into(),
            name: "Kopi & Snack".into(),
            tx_type: "expense".into(),
            icon: "coffee".into(),
            color: "#A855F7".into(),
            budget_group: "wants".into(),
            parent_id: Some("cat-food".into()),
        },
        Category {
            id: "cat-transport".into(),
            name: "Transport".into(),
            tx_type: "expense".into(),
            icon: "transport".into(),
            color: "#3B82F6".into(),
            budget_group: "needs".into(),
            parent_id: None,
        },
        Category {
            id: "cat-bills".into(),
            name: "Tagihan & Listrik".into(),
            tx_type: "expense".into(),
            icon: "bills".into(),
            color: "#EAB308".into(),
            budget_group: "needs".into(),
            parent_id: None,
        },
        Category {
            id: "cat-shop".into(),
            name: "Belanja".into(),
            tx_type: "expense".into(),
            icon: "shopping".into(),
            color: "#EC4899".into(),
            budget_group: "wants".into(),
            parent_id: None,
        },
        Category {
            id: "cat-ent".into(),
            name: "Hiburan".into(),
            tx_type: "expense".into(),
            icon: "entertainment".into(),
            color: "#06B6D4".into(),
            budget_group: "wants".into(),
            parent_id: None,
        },
        Category {
            id: "cat-save".into(),
            name: "Tabungan Rutin".into(),
            tx_type: "expense".into(),
            icon: "savings".into(),
            color: "#10B981".into(),
            budget_group: "savings".into(),
            parent_id: None,
        },
        Category {
            id: "cat-salary".into(),
            name: "Gaji".into(),
            tx_type: "income".into(),
            icon: "salary".into(),
            color: "#84CC16".into(),
            budget_group: "income".into(),
            parent_id: None,
        },
        Category {
            id: "cat-freelance".into(),
            name: "Freelance & Bisnis".into(),
            tx_type: "income".into(),
            icon: "gadget".into(),
            color: "#14B8A6".into(),
            budget_group: "income".into(),
            parent_id: None,
        },
    ]
}

/// Returns a clean empty initial database without any demo balances, transactions, or streak history.
pub fn default_seed() -> AppDatabase {
    let today = Local::now().date_naive().format("%Y-%m-%d").to_string();

    AppDatabase {
        settings: UserSettings {
            full_name: "Pengguna Moneyku".into(),
            email: "".into(),
            plan: "Free".into(),
            theme: "glass-dark".into(),
            language: "id".into(),
            currency: "IDR".into(),
            payday: 25,
            budget_alert: true,
            deduct_cc_from_total: false,
            pin_enabled: false,
            pin_code: "123456".into(),
            moku_enabled: true,
            balance_hidden: false,
            display_mode: "dua_warna".into(),
            accent_theme: "mint".into(),
            ticker_enabled: true,
            ticker_marquee: true,
            navbar_glass: false,
            show_no_spend_card: true,
            show_balance_hint: true,
            title_first: false,
            emergency_multiplier: 3,
        },
        wallets: vec![],
        categories: default_categories(),
        transactions: vec![],
        budgets: vec![],
        goals: vec![],
        debts: vec![],
        splits: vec![],
        recurrings: vec![],
        installments: vec![],
        fixed_assets: vec![],
        investments: vec![],
        streak: StreakState {
            current_streak: 0,
            longest_streak: 0,
            total_days: 0,
            shields_available: 0,
            xp: 0,
            no_spend_dates: vec![],
            unlocked_badges: vec![],
            showcase: vec![],
            last_active_date: None,
        },
        moku_messages: vec![MokuMessage {
            id: "sm-welcome".into(),
            role: "assistant".into(),
            content: "Halo! Aku Moku AI di Moneyku. Mulai dengan menambahkan dompet dan mencatat transaksi pertamamu.".into(),
            timestamp: today,
        }],
        moku_memories: vec![],
        couple: CoupleSpace {
            id: "cs-1".into(),
            name: "Ruang Couple".into(),
            invite_code: "".into(),
            expires_at: "".into(),
            members: vec![],
        },
        business: BusinessOrg {
            id: "org-1".into(),
            name: "Bisnis Saya".into(),
            tier: "Free".into(),
            currency: "IDR".into(),
            expires_at: "".into(),
            members: vec![],
        },
        notifications: vec![],
        monthly_notes: vec![],
        tickets: vec![],
    }
}
