class WalletItem {
  final String id;
  final String name;
  final String kind;
  final int balance;
  final int initialBalance;
  final String color;
  final String icon;
  final bool excludeFromBalance;
  final int? creditLimit;
  final int? dueDate;
  final String mode;

  WalletItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.balance,
    required this.initialBalance,
    required this.color,
    required this.icon,
    required this.excludeFromBalance,
    required this.creditLimit,
    required this.dueDate,
    required this.mode,
  });

  factory WalletItem.fromJson(Map<String, dynamic> j) => WalletItem(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: j['kind'] as String,
        balance: (j['balance'] as num).toInt(),
        initialBalance: (j['initial_balance'] as num).toInt(),
        color: j['color'] as String? ?? '#10B981',
        icon: j['icon'] as String? ?? 'credit_card',
        excludeFromBalance: j['exclude_from_balance'] as bool? ?? false,
        creditLimit: (j['credit_limit'] as num?)?.toInt(),
        dueDate: (j['due_date'] as num?)?.toInt(),
        mode: j['mode'] as String? ?? 'personal',
      );
}

class CategoryItem {
  final String id;
  final String name;
  final String txType;
  final String icon;
  final String color;
  final String budgetGroup;
  final String? parentId;

  CategoryItem({
    required this.id,
    required this.name,
    required this.txType,
    required this.icon,
    required this.color,
    required this.budgetGroup,
    this.parentId,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
        id: j['id'] as String,
        name: j['name'] as String,
        txType: j['tx_type'] as String,
        icon: j['icon'] as String? ?? 'tag',
        color: j['color'] as String? ?? '#10B981',
        budgetGroup: j['budget_group'] as String? ?? 'wants',
        parentId: j['parent_id'] as String?,
      );
}

class TransactionItem {
  final String id;
  final String txType;
  final int amount;
  final String date;
  final String time;
  final String description;
  final String? categoryId;
  final String walletId;
  final String? toWalletId;
  final int adminFee;
  final String notes;
  final String mode;
  final String approvalStatus;
  final String submittedBy;
  final bool isPrive;

  TransactionItem({
    required this.id,
    required this.txType,
    required this.amount,
    required this.date,
    required this.time,
    required this.description,
    required this.categoryId,
    required this.walletId,
    required this.toWalletId,
    required this.adminFee,
    required this.notes,
    required this.mode,
    required this.approvalStatus,
    required this.submittedBy,
    required this.isPrive,
  });

  factory TransactionItem.fromJson(Map<String, dynamic> j) => TransactionItem(
        id: j['id'] as String,
        txType: j['tx_type'] as String,
        amount: (j['amount'] as num).toInt(),
        date: j['date'] as String,
        time: j['time'] as String? ?? '00:00',
        description: j['description'] as String,
        categoryId: j['category_id'] as String?,
        walletId: j['wallet_id'] as String,
        toWalletId: j['to_wallet_id'] as String?,
        adminFee: (j['admin_fee'] as num?)?.toInt() ?? 0,
        notes: j['notes'] as String? ?? '',
        mode: j['mode'] as String? ?? 'personal',
        approvalStatus: j['approval_status'] as String? ?? 'approved',
        submittedBy: j['submitted_by'] as String? ?? '',
        isPrive: j['is_prive'] as bool? ?? false,
      );
}

class BudgetItem {
  final String id;
  final String categoryId;
  final int amount;
  final int month;
  final int year;
  final String group;
  final String mode;

  BudgetItem({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.month,
    required this.year,
    required this.group,
    required this.mode,
  });

  factory BudgetItem.fromJson(Map<String, dynamic> j) => BudgetItem(
        id: j['id'] as String,
        categoryId: j['category_id'] as String,
        amount: (j['amount'] as num).toInt(),
        month: (j['month'] as num).toInt(),
        year: (j['year'] as num).toInt(),
        group: j['group'] as String? ?? 'needs',
        mode: j['mode'] as String? ?? 'personal',
      );
}

class GoalItem {
  final String id;
  final String name;
  final String icon;
  final String color;
  final int targetAmount;
  final int currentAmount;
  final int lockedAmount;
  final String deadline;
  final String mode;

  GoalItem({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.targetAmount,
    required this.currentAmount,
    required this.lockedAmount,
    required this.deadline,
    required this.mode,
  });

  factory GoalItem.fromJson(Map<String, dynamic> j) => GoalItem(
        id: j['id'] as String,
        name: j['name'] as String,
        icon: j['icon'] as String? ?? 'target',
        color: j['color'] as String? ?? '#10B981',
        targetAmount: (j['target_amount'] as num).toInt(),
        currentAmount: (j['current_amount'] as num).toInt(),
        lockedAmount: (j['locked_amount'] as num?)?.toInt() ?? 0,
        deadline: j['deadline'] as String? ?? '',
        mode: j['mode'] as String? ?? 'personal',
      );
}

class DebtItem {
  final String id;
  final String debtType;
  final String personName;
  final String personIcon;
  final int amount;
  final int remainingAmount;
  final String? dueDate;
  final String description;
  final bool isPaid;
  final bool isArchived;
  final List<Map<String, dynamic>> payments;
  final String mode;

  DebtItem({
    required this.id,
    required this.debtType,
    required this.personName,
    required this.personIcon,
    required this.amount,
    required this.remainingAmount,
    required this.dueDate,
    required this.description,
    required this.isPaid,
    required this.isArchived,
    required this.payments,
    required this.mode,
  });

  factory DebtItem.fromJson(Map<String, dynamic> j) => DebtItem(
        id: j['id'] as String,
        debtType: j['debt_type'] as String,
        personName: j['person_name'] as String,
        personIcon: j['person_icon'] as String? ?? 'person',
        amount: (j['amount'] as num).toInt(),
        remainingAmount: (j['remaining_amount'] as num).toInt(),
        dueDate: j['due_date'] as String?,
        description: j['description'] as String? ?? '',
        isPaid: j['is_paid'] as bool? ?? false,
        isArchived: j['is_archived'] as bool? ?? false,
        payments: List<Map<String, dynamic>>.from(j['payments'] as List? ?? []),
        mode: j['mode'] as String? ?? 'personal',
      );
}

class SplitItemModel {
  final String id;
  final String label;
  final String date;
  final int total;
  final String payer;
  final String shareToken;
  final List<Map<String, dynamic>> members;
  final List<Map<String, dynamic>> items;

  SplitItemModel({
    required this.id,
    required this.label,
    required this.date,
    required this.total,
    required this.payer,
    required this.shareToken,
    required this.members,
    this.items = const [],
  });

  factory SplitItemModel.fromJson(Map<String, dynamic> j) => SplitItemModel(
        id: j['id'] as String,
        label: j['label'] as String,
        date: j['date'] as String,
        total: (j['total'] as num).toInt(),
        payer: j['payer'] as String,
        shareToken: j['share_token'] as String? ?? '',
        members: List<Map<String, dynamic>>.from(j['members'] as List? ?? []),
        items: List<Map<String, dynamic>>.from(j['items'] as List? ?? []),
      );
}

class HealthReportModel {
  final int score;
  final String grade;
  final int savingsRatePct;
  final int monthlyIncome;
  final int monthlyExpense;
  final int netCashflow;
  final int totalBudget;
  final int dailySafeSpend;
  final int remainingDays;
  final int emergencyFundTarget;
  final int emergencyFundCovered;
  final int netWorth;
  final int liquidAssets;
  final int investmentAssets;
  final int fixedAssetsValue;
  final int liabilities;
  final int mokuLevel;
  final String mokuStage;
  final List<String> insights;

  HealthReportModel({
    required this.score,
    required this.grade,
    required this.savingsRatePct,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.netCashflow,
    required this.totalBudget,
    required this.dailySafeSpend,
    required this.remainingDays,
    required this.emergencyFundTarget,
    required this.emergencyFundCovered,
    required this.netWorth,
    required this.liquidAssets,
    required this.investmentAssets,
    required this.fixedAssetsValue,
    required this.liabilities,
    required this.mokuLevel,
    required this.mokuStage,
    required this.insights,
  });

  factory HealthReportModel.fromJson(Map<String, dynamic> j) => HealthReportModel(
        score: (j['score'] as num).toInt(),
        grade: j['grade'] as String,
        savingsRatePct: (j['savings_rate_pct'] as num).toInt(),
        monthlyIncome: (j['monthly_income'] as num).toInt(),
        monthlyExpense: (j['monthly_expense'] as num).toInt(),
        netCashflow: (j['net_cashflow'] as num).toInt(),
        totalBudget: (j['total_budget'] as num).toInt(),
        dailySafeSpend: (j['daily_safe_spend'] as num).toInt(),
        remainingDays: (j['remaining_days'] as num).toInt(),
        emergencyFundTarget: (j['emergency_fund_target'] as num).toInt(),
        emergencyFundCovered: (j['emergency_fund_covered'] as num).toInt(),
        netWorth: (j['net_worth'] as num).toInt(),
        liquidAssets: (j['liquid_assets'] as num).toInt(),
        investmentAssets: (j['investment_assets'] as num).toInt(),
        fixedAssetsValue: (j['fixed_assets_value'] as num).toInt(),
        liabilities: (j['liabilities'] as num).toInt(),
        mokuLevel: (j['moku_level'] as num).toInt(),
        mokuStage: j['moku_stage'] as String,
        insights: List<String>.from(j['insights'] as List? ?? []),
      );
}

class MoneykuStateData {
  final Map<String, dynamic> rawDb;
  final Map<String, dynamic> settings;
  final List<WalletItem> wallets;
  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<BudgetItem> budgets;
  final List<GoalItem> goals;
  final List<DebtItem> debts;
  final List<SplitItemModel> splits;
  final List<Map<String, dynamic>> recurrings;
  final List<Map<String, dynamic>> installments;
  final List<Map<String, dynamic>> fixedAssets;
  final List<Map<String, dynamic>> investments;
  final Map<String, dynamic> streak;
  final List<Map<String, dynamic>> mokuMessages;
  final List<Map<String, dynamic>> mokuMemories;
  final Map<String, dynamic> couple;
  final Map<String, dynamic> business;
  final List<Map<String, dynamic>> notifications;
  final List<Map<String, dynamic>> monthlyNotes;
  final List<Map<String, dynamic>> tickets;
  final HealthReportModel report;

  MoneykuStateData({
    required this.rawDb,
    required this.settings,
    required this.wallets,
    required this.categories,
    required this.transactions,
    required this.budgets,
    required this.goals,
    required this.debts,
    required this.splits,
    required this.recurrings,
    required this.installments,
    required this.fixedAssets,
    required this.investments,
    required this.streak,
    required this.mokuMessages,
    required this.mokuMemories,
    required this.couple,
    required this.business,
    required this.notifications,
    required this.monthlyNotes,
    required this.tickets,
    required this.report,
  });

  factory MoneykuStateData.fromResponse(Map<String, dynamic> resp) {
    final db = resp['db'] as Map<String, dynamic>;
    final rep = resp['report'] as Map<String, dynamic>;
    return MoneykuStateData(
      rawDb: db,
      settings: Map<String, dynamic>.from(db['settings'] as Map),
      wallets: (db['wallets'] as List).map((e) => WalletItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      categories: (db['categories'] as List).map((e) => CategoryItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      transactions: (db['transactions'] as List).map((e) => TransactionItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      budgets: (db['budgets'] as List).map((e) => BudgetItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      goals: (db['goals'] as List).map((e) => GoalItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      debts: (db['debts'] as List).map((e) => DebtItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      splits: (db['splits'] as List).map((e) => SplitItemModel.fromJson(Map<String, dynamic>.from(e))).toList(),
      recurrings: List<Map<String, dynamic>>.from(db['recurrings'] as List? ?? []),
      installments: List<Map<String, dynamic>>.from(db['installments'] as List? ?? []),
      fixedAssets: List<Map<String, dynamic>>.from(db['fixed_assets'] as List? ?? []),
      investments: List<Map<String, dynamic>>.from(db['investments'] as List? ?? []),
      streak: Map<String, dynamic>.from(db['streak'] as Map),
      mokuMessages: List<Map<String, dynamic>>.from(db['moku_messages'] as List? ?? []),
      mokuMemories: List<Map<String, dynamic>>.from(db['moku_memories'] as List? ?? []),
      couple: Map<String, dynamic>.from(db['couple'] as Map),
      business: Map<String, dynamic>.from(db['business'] as Map),
      notifications: List<Map<String, dynamic>>.from(db['notifications'] as List? ?? []),
      monthlyNotes: List<Map<String, dynamic>>.from(db['monthly_notes'] as List? ?? []),
      tickets: List<Map<String, dynamic>>.from(db['tickets'] as List? ?? []),
      report: HealthReportModel.fromJson(rep),
    );
  }
}
