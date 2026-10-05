use crate::models::{AppDatabase, WorkspaceMode};
use serde::Serialize;

#[derive(Debug, Serialize)]
pub struct HealthReport {
    pub score: u32,
    pub grade: String,
    pub savings_rate_pct: i64,
    pub monthly_income: i64,
    pub monthly_expense: i64,
    pub net_cashflow: i64,
    pub total_budget: i64,
    pub daily_safe_spend: i64,
    pub remaining_days: i64,
    pub emergency_fund_target: i64,
    pub emergency_fund_covered: i64,
    pub net_worth: i64,
    pub liquid_assets: i64,
    pub investment_assets: i64,
    pub fixed_assets_value: i64,
    pub liabilities: i64,
    pub moku_level: u32,
    pub moku_stage: String,
    pub insights: Vec<String>,
}

#[derive(Debug, Serialize)]
pub struct ParsedReceipt {
    pub merchant: String,
    pub amount: i64,
    pub suggested_category_id: String,
    pub date: String,
    pub items: Vec<String>,
}

/// Evaluate simple arithmetic expression (+, -, *, /, parentheses) used in the Catat keypad.
pub fn eval_math_expr(expr: &str) -> Result<i64, String> {
    let cleaned: String = expr
        .replace('×', "*")
        .replace('÷', "/")
        .replace('−', "-")
        .chars()
        .filter(|c| !c.is_whitespace())
        .collect();
    if cleaned.is_empty() {
        return Ok(0);
    }
    let bytes = cleaned.as_bytes();
    let mut pos = 0;
    let val = parse_expr(bytes, &mut pos)?;
    if pos != bytes.len() {
        return Err("Invalid character in expression".into());
    }
    if val < 0.0 || !val.is_finite() {
        return Err("Result cannot be negative".into());
    }
    Ok(val.round() as i64)
}

fn parse_expr(s: &[u8], pos: &mut usize) -> Result<f64, String> {
    let mut left = parse_term(s, pos)?;
    while *pos < s.len() {
        match s[*pos] {
            b'+' => {
                *pos += 1;
                left += parse_term(s, pos)?;
            }
            b'-' => {
                *pos += 1;
                left -= parse_term(s, pos)?;
            }
            _ => break,
        }
    }
    Ok(left)
}

fn parse_term(s: &[u8], pos: &mut usize) -> Result<f64, String> {
    let mut left = parse_factor(s, pos)?;
    while *pos < s.len() {
        match s[*pos] {
            b'*' => {
                *pos += 1;
                left *= parse_factor(s, pos)?;
            }
            b'/' => {
                *pos += 1;
                let r = parse_factor(s, pos)?;
                if r.abs() < f64::EPSILON {
                    return Err("Division by zero".into());
                }
                left /= r;
            }
            _ => break,
        }
    }
    Ok(left)
}

fn parse_factor(s: &[u8], pos: &mut usize) -> Result<f64, String> {
    if *pos < s.len() && s[*pos] == b'(' {
        *pos += 1;
        let v = parse_expr(s, pos)?;
        if *pos >= s.len() || s[*pos] != b')' {
            return Err("Unmatched parenthesis".into());
        }
        *pos += 1;
        return Ok(v);
    }
    let start = *pos;
    if *pos < s.len() && (s[*pos] == b'-' || s[*pos] == b'+') {
        *pos += 1;
    }
    while *pos < s.len() && (s[*pos].is_ascii_digit() || s[*pos] == b'.') {
        *pos += 1;
    }
    if start == *pos {
        return Err("Expected number".into());
    }
    let num_str = std::str::from_utf8(&s[start..*pos]).map_err(|_| "UTF-8 error")?;
    num_str.parse::<f64>().map_err(|_| "Invalid number".into())
}

pub fn moku_stage_for_streak(days: u32) -> (u32, &'static str) {
    match days {
        0..=2 => (1, "Telur Baru"),
        3..=6 => (2, "Mulai Retak"),
        7..=13 => (3, "Menetas"),
        14..=20 => (4, "Bayi Naga"),
        21..=29 => (5, "Penjaga Hemat"),
        30..=59 => (6, "Ksatria Muda"),
        60..=89 => (7, "Ksatria Emas"),
        90..=179 => (8, "Master Arus Kas"),
        180..=364 => (9, "Legenda Finansial"),
        _ => (10, "Raja Finansial"),
    }
}

fn parse_currency_token(raw: &str) -> Option<i64> {
    let mut s = raw
        .trim_matches(|c: char| matches!(c, '(' | ')' | '[' | ']' | ':' | ';' | '*'))
        .trim()
        .to_lowercase();
    if let Some(rest) = s.strip_prefix("rp.") {
        s = rest.trim().to_string();
    } else if let Some(rest) = s.strip_prefix("rp") {
        s = rest.trim().to_string();
    } else if let Some(rest) = s.strip_prefix("idr") {
        s = rest.trim().to_string();
    }
    if s.is_empty() || s.contains('/') || s.contains('-') || s.contains('%') || s.contains('@') {
        return None;
    }
    if s.chars().any(|c| c.is_ascii_alphabetic()) {
        return None;
    }
    if s.len() > 3 && (s.ends_with(",00") || s.ends_with(".00")) {
        s.truncate(s.len() - 3);
    }
    let trimmed = s.trim_matches(|c: char| c == '.' || c == ',');
    if trimmed.is_empty() || !trimmed.chars().all(|c| c.is_ascii_digit() || c == '.' || c == ',') {
        return None;
    }
    let digits: String = trimmed.chars().filter(|c| c.is_ascii_digit()).collect();
    let val = digits.parse::<i64>().ok()?;
    if val > 100 && val < 500_000_000 {
        Some(val)
    } else {
        None
    }
}

fn extract_line_price(line: &str) -> Option<i64> {
    line.split_whitespace().filter_map(parse_currency_token).last()
}

/// Extract merchant, total amount, and category from raw receipt OCR text or pasted receipt snippet.
pub fn parse_receipt_text(raw: &str, today: &str) -> ParsedReceipt {
    let lines: Vec<&str> = raw
        .lines()
        .map(str::trim)
        .filter(|l| !l.is_empty())
        .collect();
    let merchant = lines
        .first()
        .map(|s| (*s).to_string())
        .unwrap_or_else(|| "Merchant Struk".to_string());

    let mut grand_total: i64 = 0;
    let mut subtotal_val: i64 = 0;
    let mut max_amount: i64 = 0;
    for line in &lines {
        let lower = line.to_lowercase();
        if let Some(val) = extract_line_price(line) {
            let is_payment_line = lower.contains("tunai")
                || lower.contains("cash")
                || lower.contains("kembali")
                || lower.contains("change");
            if !is_payment_line && val > max_amount {
                max_amount = val;
            }
            if lower.contains("subtotal") {
                subtotal_val = val;
            } else if lower.contains("grand")
                || lower.contains("total")
                || lower.contains("bayar")
                || lower.contains("tagihan")
            {
                grand_total = val;
            }
        }
    }
    let total_amount = if grand_total > 0 {
        grand_total
    } else if subtotal_val > 0 {
        subtotal_val
    } else {
        max_amount
    };

    let lower_all = raw.to_lowercase();
    let suggested_category_id = if lower_all.contains("kopi")
        || lower_all.contains("cafe")
        || lower_all.contains("makan")
        || lower_all.contains("restoran")
        || lower_all.contains("bakmi")
    {
        "cat-food"
    } else if lower_all.contains("gojek")
        || lower_all.contains("grab")
        || lower_all.contains("parkir")
        || lower_all.contains("bensin")
        || lower_all.contains("pertamina")
    {
        "cat-transport"
    } else if lower_all.contains("pln")
        || lower_all.contains("listrik")
        || lower_all.contains("internet")
        || lower_all.contains("pulsa")
    {
        "cat-bills"
    } else {
        "cat-shop"
    }
    .to_string();

    ParsedReceipt {
        merchant,
        amount: total_amount,
        suggested_category_id,
        date: today.to_string(),
        items: lines.into_iter().take(6).map(String::from).collect(),
    }
}

pub fn compute_health_report(
    db: &AppDatabase,
    mode: &WorkspaceMode,
    ym: &str,
    remaining_days: i64,
) -> HealthReport {
    let mut monthly_income = 0i64;
    let mut monthly_expense = 0i64;

    for tx in &db.transactions {
        if &tx.mode == mode && tx.approval_status == "approved" && tx.date.starts_with(ym) {
            match tx.tx_type.as_str() {
                "income" => monthly_income += tx.amount,
                "expense" => monthly_expense += tx.amount,
                _ => {}
            }
        }
    }

    let mut ym_parts = ym.split('-');
    let active_year = ym_parts.next().and_then(|s| s.parse::<i32>().ok());
    let active_month = ym_parts.next().and_then(|s| s.parse::<u32>().ok());

    let total_budget: i64 = db
        .budgets
        .iter()
        .filter(|b| {
            &b.mode == mode
                && active_year.is_none_or(|y| b.year == y)
                && active_month.is_none_or(|m| b.month == m)
                && b.group != "income"
                && db
                    .categories
                    .iter()
                    .find(|c| c.id == b.category_id)
                    .is_none_or(|c| c.tx_type == "expense")
        })
        .map(|b| b.amount)
        .sum();

    let safe_days = remaining_days.max(1);
    let remaining_budget = (total_budget - monthly_expense).max(0);
    let daily_safe_spend = if total_budget > 0 {
        remaining_budget / safe_days
    } else {
        0
    };

    let net_cashflow = monthly_income - monthly_expense;
    let savings_rate_pct = if monthly_income > 0 {
        ((net_cashflow as f64 / monthly_income as f64) * 100.0).round() as i64
    } else {
        0
    };

    let liquid_assets: i64 = db
        .wallets
        .iter()
        .filter(|w| &w.mode == mode && !w.exclude_from_balance)
        .map(|w| w.balance)
        .sum();

    let investment_assets: i64 = db
        .investments
        .iter()
        .filter(|i| &i.mode == mode)
        .map(|i| (i.quantity * i.current_price as f64).round() as i64)
        .sum();

    let fixed_assets_value: i64 = db
        .fixed_assets
        .iter()
        .filter(|a| &a.mode == mode && !a.is_sold)
        .map(|a| a.current_value)
        .sum();

    let debt_liabilities: i64 = db
        .debts
        .iter()
        .filter(|d| &d.mode == mode && d.debt_type == "owed_by_me" && !d.is_paid)
        .map(|d| d.remaining_amount)
        .sum();

    let cc_liabilities: i64 = db
        .wallets
        .iter()
        .filter(|w| &w.mode == mode && w.credit_limit.is_some())
        .map(|w| (-w.balance).max(0))
        .sum();

    let liabilities = debt_liabilities + cc_liabilities;
    let net_worth = liquid_assets + investment_assets + fixed_assets_value - liabilities;

    let mult = (db.settings.emergency_multiplier.max(1)) as i64;
    let emergency_fund_target = (monthly_expense.max(3_000_000)) * mult;
    let emergency_fund_covered = db
        .goals
        .iter()
        .filter(|g| &g.mode == mode && g.name.to_lowercase().contains("darurat"))
        .map(|g| g.current_amount)
        .sum();

    // Financial Health Score (0-100)
    let mut score: i64 = 50;
    if savings_rate_pct >= 30 {
        score += 20;
    } else if savings_rate_pct >= 10 {
        score += 12;
    } else if savings_rate_pct < 0 {
        score -= 15;
    }
    if total_budget > 0 && monthly_expense <= total_budget {
        score += 15;
    } else if total_budget > 0 {
        score -= 10;
    }
    if emergency_fund_covered >= emergency_fund_target {
        score += 15;
    } else if emergency_fund_covered > 0 {
        score += 8;
    }
    let score_u32 = score.clamp(10, 100) as u32;
    let grade = match score_u32 {
        85..=100 => "Luar Biasa",
        70..=84 => "Sehat",
        50..=69 => "Cukup Baik",
        _ => "Perlu Perhatian",
    }
    .to_string();

    let (moku_level, moku_stage) = moku_stage_for_streak(db.streak.current_streak);

    let mut insights = Vec::new();
    if savings_rate_pct >= 20 {
        insights.push(format!(
            "Rasio tabungan bulan ini {}% — di atas target ideal 20%!",
            savings_rate_pct
        ));
    }
    if total_budget > 0 {
        insights.push(format!(
            "Batas belanja aman hari ini Rp {} untuk {} hari tersisa.",
            format_idr(daily_safe_spend),
            safe_days
        ));
    }
    if emergency_fund_covered >= emergency_fund_target {
        insights.push(format!(
            "Target Dana Darurat {}x pengeluaran bulanan sudah terpenuhi.",
            mult
        ));
    }
    if liabilities > 0 {
        insights.push(format!(
            "Total kewajiban aktif Rp {} — prioritaskan pelunasan tepat waktu.",
            format_idr(liabilities)
        ));
    }

    HealthReport {
        score: score_u32,
        grade,
        savings_rate_pct,
        monthly_income,
        monthly_expense,
        net_cashflow,
        total_budget,
        daily_safe_spend,
        remaining_days: safe_days,
        emergency_fund_target,
        emergency_fund_covered,
        net_worth,
        liquid_assets,
        investment_assets,
        fixed_assets_value,
        liabilities,
        moku_level,
        moku_stage: moku_stage.to_string(),
        insights,
    }
}

pub fn generate_moku_reply(db: &AppDatabase, question: &str) -> String {
    let q = question.to_lowercase();
    let ym = chrono::Local::now().format("%Y-%m").to_string();
    let report = compute_health_report(db, &WorkspaceMode::Personal, &ym, 15);

    if q.contains("boros") || q.contains("pengeluaran") || q.contains("terbesar") {
        let mut by_cat: std::collections::HashMap<String, i64> = std::collections::HashMap::new();
        for tx in &db.transactions {
            if tx.mode == WorkspaceMode::Personal
                && tx.approval_status == "approved"
                && tx.tx_type == "expense"
                && tx.date.starts_with(&ym)
            {
                let cname = tx
                    .category_id
                    .as_ref()
                    .and_then(|cid| db.categories.iter().find(|c| &c.id == cid))
                    .map(|c| c.name.clone())
                    .unwrap_or_else(|| "Lainnya".into());
                *by_cat.entry(cname).or_insert(0) += tx.amount;
            }
        }
        let top = by_cat
            .into_iter()
            .max_by_key(|(_, v)| *v)
            .unwrap_or(("Belum ada pengeluaran".into(), 0));
        return format!(
            "Pengeluaran terbesarmu bulan ini ada di kategori **{}** sebesar **Rp {}**. Total pengeluaranmu Rp {} dari anggaran Rp {}, sehingga aman dibelanjakan Rp {}/hari.",
            top.0,
            format_idr(top.1),
            format_idr(report.monthly_expense),
            format_idr(report.total_budget),
            format_idr(report.daily_safe_spend)
        );
    }

    if q.contains("kekayaan") || q.contains("aset") || q.contains("net worth") {
        return format!(
            "Kekayaan bersihmu saat ini **Rp {}** (Likuid Rp {}, Investasi Rp {}, Aset Tetap Rp {}, dikurangi Kewajiban Rp {}).",
            format_idr(report.net_worth),
            format_idr(report.liquid_assets),
            format_idr(report.investment_assets),
            format_idr(report.fixed_assets_value),
            format_idr(report.liabilities)
        );
    }

    if q.contains("aman") || q.contains("budget") || q.contains("anggaran") {
        let cashflow_str = if report.net_cashflow >= 0 {
            format!("+Rp {}", format_idr(report.net_cashflow))
        } else {
            format!("-Rp {}", format_idr(-report.net_cashflow))
        };
        return format!(
            "Sisa anggaranmu memungkinkan belanja aman **Rp {}/hari** selama {} hari ke depan. Arus kas bersih bulan ini {}.",
            format_idr(report.daily_safe_spend),
            report.remaining_days,
            cashflow_str
        );
    }

    format!(
        "Skor kesehatan keuanganmu **{} / 100 ({})**. Pemasukan bulan ini Rp {}, pengeluaran Rp {}, dan rasio tabungan {}%. Tanyakan tentang pengeluaran terbesar, batas harian aman, atau kekayaan bersih!",
        report.score,
        report.grade,
        format_idr(report.monthly_income),
        format_idr(report.monthly_expense),
        report.savings_rate_pct
    )
}

pub fn format_idr(val: i64) -> String {
    let neg = val < 0;
    let s = val.abs().to_string();
    let mut out = String::new();
    for (i, ch) in s.chars().rev().enumerate() {
        if i > 0 && i % 3 == 0 {
            out.push('.');
        }
        out.push(ch);
    }
    let formatted: String = out.chars().rev().collect();
    if neg {
        format!("-{}", formatted)
    } else {
        formatted
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_math_eval() {
        assert_eq!(eval_math_expr("15000 + 25000 * 2").unwrap(), 65000);
        assert_eq!(eval_math_expr("(86350 + 45000) / 2").unwrap(), 65675);
        assert_eq!(eval_math_expr("50000 × 3 − 10000").unwrap(), 140000);
        assert!(eval_math_expr("10 / 0").is_err());
    }

    #[test]
    fn test_receipt_parser() {
        let raw = "KOPI SENJA\nEs Kopi Susu x2 50.000\nCroissant 28.500\nTOTAL 86.350";
        let parsed = parse_receipt_text(raw, "2026-04-10");
        assert_eq!(parsed.merchant, "KOPI SENJA");
        assert_eq!(parsed.amount, 86350);
        assert_eq!(parsed.suggested_category_id, "cat-food");
    }

    #[test]
    fn test_receipt_parser_token_separation() {
        let with_qty = "KOPI SENJA\nTOTAL (2 item) Rp 86.350";
        assert_eq!(parse_receipt_text(with_qty, "2026-04-10").amount, 86350);

        let no_total = "TOKO ABC\nEs Kopi x2 50.000\nRoti 15.000";
        assert_eq!(parse_receipt_text(no_total, "2026-04-10").amount, 50000);

        let with_date = "CAFE XYZ\n10/04/2026 GRAND TOTAL Rp 45.000,00\nTunai 100.000\nKembali 55.000";
        assert_eq!(parse_receipt_text(with_date, "2026-04-10").amount, 45000);
    }

    #[test]
    fn test_format_idr() {
        assert_eq!(format_idr(18420000), "18.420.000");
        assert_eq!(format_idr(-45000), "-45.000");
    }
}
