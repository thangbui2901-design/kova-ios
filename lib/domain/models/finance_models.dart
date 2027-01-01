import 'package:flutter/foundation.dart';

enum TransactionType { expense, income, transfer }

enum CategoryId {
  food,
  transport,
  shopping,
  bills,
  fun,
  health,
  housing,
  education,
  family,
  invest,
  gift,
  other,
  income,
  transfer;

  static const List<CategoryId> expenseCategories = [
    CategoryId.food,
    CategoryId.transport,
    CategoryId.shopping,
    CategoryId.bills,
    CategoryId.fun,
    CategoryId.health,
    CategoryId.housing,
    CategoryId.education,
    CategoryId.family,
    CategoryId.invest,
    CategoryId.gift,
    CategoryId.other,
  ];

  bool get isExpenseCategory =>
      this != CategoryId.income && this != CategoryId.transfer;

  String get displayName => switch (this) {
    CategoryId.food => 'Ăn uống',
    CategoryId.transport => 'Di chuyển',
    CategoryId.shopping => 'Mua sắm',
    CategoryId.bills => 'Hóa đơn',
    CategoryId.fun => 'Giải trí',
    CategoryId.health => 'Sức khỏe',
    CategoryId.housing => 'Nhà cửa',
    CategoryId.education => 'Học tập',
    CategoryId.family => 'Gia đình',
    CategoryId.invest => 'Đầu tư',
    CategoryId.gift => 'Quà tặng',
    CategoryId.other => 'Khác',
    CategoryId.income => 'Thu nhập',
    CategoryId.transfer => 'Chuyển ví',
  };

  int get colorValue => switch (this) {
    CategoryId.food => 0xFFF59E0B,
    CategoryId.transport => 0xFF0EA5E9,
    CategoryId.shopping => 0xFFEC4899,
    CategoryId.bills => 0xFF6366F1,
    CategoryId.fun => 0xFF14B8A6,
    CategoryId.health => 0xFFEF4444,
    CategoryId.housing => 0xFF8B5CF6,
    CategoryId.education => 0xFF3B82F6,
    CategoryId.family => 0xFFF97316,
    CategoryId.invest => 0xFF059669,
    CategoryId.gift => 0xFFE11D48,
    CategoryId.other => 0xFF64748B,
    CategoryId.income => 0xFF10B981,
    CategoryId.transfer => 0xFF0EA5E9,
  };

  String get fallbackBrandKey => switch (this) {
    CategoryId.food => 'food',
    CategoryId.transport => 'fuel',
    CategoryId.shopping => 'bag',
    CategoryId.bills => 'evn',
    CategoryId.fun => 'cgv',
    CategoryId.health => 'health',
    CategoryId.housing => 'homeRent',
    CategoryId.education => 'education',
    CategoryId.family => 'family',
    CategoryId.invest => 'invest',
    CategoryId.gift => 'gift',
    CategoryId.other => 'other',
    CategoryId.income => 'salary',
    CategoryId.transfer => 'transfer',
  };

  static CategoryId fromKey(String raw) {
    return CategoryId.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => CategoryId.food,
    );
  }
}

@immutable
class CustomCategory {
  const CustomCategory({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    this.isIncome = false,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;
  final bool isIncome;

  CustomCategory copyWith({
    String? name,
    String? iconKey,
    int? colorValue,
    bool? isIncome,
  }) {
    return CustomCategory(
      id: id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      isIncome: isIncome ?? this.isIncome,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'iconKey': iconKey,
    'colorValue': colorValue,
    'isIncome': isIncome,
  };

  factory CustomCategory.fromJson(Map<String, dynamic> json) {
    return CustomCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      iconKey: json['iconKey'] as String? ?? 'star',
      colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF10B981,
      isIncome: json['isIncome'] as bool? ?? false,
    );
  }
}

@immutable
class CategoryDescriptor {
  const CategoryDescriptor({
    required this.key,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    required this.isIncome,
    required this.isCustom,
    this.builtIn,
  });

  final String key;
  final String name;
  final int colorValue;
  final String iconKey;
  final bool isIncome;
  final bool isCustom;
  final CategoryId? builtIn;

  factory CategoryDescriptor.fromBuiltIn(CategoryId id) {
    return CategoryDescriptor(
      key: id.name,
      name: id.displayName,
      colorValue: id.colorValue,
      iconKey: id.fallbackBrandKey,
      isIncome: id == CategoryId.income,
      isCustom: false,
      builtIn: id,
    );
  }

  factory CategoryDescriptor.fromCustom(CustomCategory custom) {
    return CategoryDescriptor(
      key: custom.id,
      name: custom.name,
      colorValue: custom.colorValue,
      iconKey: custom.iconKey,
      isIncome: custom.isIncome,
      isCustom: true,
    );
  }
}

enum CardNetwork {
  visa,
  mastercard,
  ewallet;

  static CardNetwork fromKey(String raw) {
    return CardNetwork.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => CardNetwork.ewallet,
    );
  }
}

enum AccentPreset {
  emerald,
  cobalt,
  champagne,
  indigo,
  mono;

  String get label => switch (this) {
    AccentPreset.emerald => 'Emerald',
    AccentPreset.cobalt => 'Cobalt',
    AccentPreset.champagne => 'Titan',
    AccentPreset.indigo => 'Indigo',
    AccentPreset.mono => 'Mono',
  };

  int get previewColorValue => switch (this) {
    AccentPreset.emerald => 0xFF10B981,
    AccentPreset.cobalt => 0xFF3B82F6,
    AccentPreset.champagne => 0xFFD4A853,
    AccentPreset.indigo => 0xFF818CF8,
    AccentPreset.mono => 0xFF64748B,
  };

  static AccentPreset fromKey(String raw) {
    return AccentPreset.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => AccentPreset.emerald,
    );
  }
}

enum ThemeModePreset {
  light,
  dark,
  oled;

  String get label => switch (this) {
    ThemeModePreset.light => 'Sáng',
    ThemeModePreset.dark => 'Tối',
    ThemeModePreset.oled => 'OLED',
  };

  bool get isDark => this != ThemeModePreset.light;

  static ThemeModePreset fromKey(String? raw, {bool fallbackDark = false}) {
    if (raw == null || raw.isEmpty) {
      return fallbackDark ? ThemeModePreset.dark : ThemeModePreset.light;
    }
    return ThemeModePreset.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => fallbackDark ? ThemeModePreset.dark : ThemeModePreset.light,
    );
  }
}

enum BottomBarStyle {
  liquidGlass,
  native,
  minimal;

  String get label => switch (this) {
    BottomBarStyle.liquidGlass => 'Kính',
    BottomBarStyle.native => 'Đầy',
    BottomBarStyle.minimal => 'Tối giản',
  };

  static BottomBarStyle fromKey(String raw) {
    return BottomBarStyle.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => BottomBarStyle.liquidGlass,
    );
  }
}

enum DebtDirection {
  lend,
  borrow;

  String get label => switch (this) {
    DebtDirection.lend => 'Cho mượn',
    DebtDirection.borrow => 'Đi vay',
  };

  static DebtDirection fromKey(String raw) {
    return raw == 'borrow' ? DebtDirection.borrow : DebtDirection.lend;
  }
}

@immutable
class WalletAccount {
  const WalletAccount({
    required this.id,
    required this.name,
    required this.label,
    required this.cardNumber,
    required this.balance,
    required this.badge,
    required this.network,
    required this.hasChip,
    required this.colorValue,
    required this.gradientColors,
    this.creditLimit,
    this.statementNote,
    this.statementDay,
    this.paymentDueDay,
  });

  final String id;
  final String name;
  final String label;
  final String cardNumber;
  final int balance;
  final String badge;
  final CardNetwork network;
  final bool hasChip;
  final int colorValue;
  final List<int> gradientColors;
  final int? creditLimit;
  final String? statementNote;
  final int? statementDay;
  final int? paymentDueDay;

  bool get isCreditCard => creditLimit != null && creditLimit! > 0;

  /// Current debt owed on a credit card (negative balance -> positive debt).
  int get creditDebt => isCreditCard ? (balance < 0 ? -balance : 0) : 0;

  /// Remaining spendable credit limit.
  int get availableCredit =>
      isCreditCard ? (creditLimit! - creditDebt).clamp(0, creditLimit!) : balance;

  double get creditUtilization =>
      isCreditCard && creditLimit! > 0
          ? (creditDebt / creditLimit!).clamp(0.0, 1.0)
          : 0.0;

  WalletAccount copyWith({
    String? name,
    String? label,
    String? cardNumber,
    int? balance,
    String? badge,
    CardNetwork? network,
    bool? hasChip,
    int? colorValue,
    List<int>? gradientColors,
    int? creditLimit,
    bool clearCreditLimit = false,
    String? statementNote,
    int? statementDay,
    bool clearStatementDay = false,
    int? paymentDueDay,
    bool clearPaymentDueDay = false,
  }) {
    return WalletAccount(
      id: id,
      name: name ?? this.name,
      label: label ?? this.label,
      cardNumber: cardNumber ?? this.cardNumber,
      balance: balance ?? this.balance,
      badge: badge ?? this.badge,
      network: network ?? this.network,
      hasChip: hasChip ?? this.hasChip,
      colorValue: colorValue ?? this.colorValue,
      gradientColors: gradientColors ?? this.gradientColors,
      creditLimit: clearCreditLimit ? null : (creditLimit ?? this.creditLimit),
      statementNote: statementNote ?? this.statementNote,
      statementDay: clearStatementDay
          ? null
          : (statementDay ?? this.statementDay),
      paymentDueDay: clearPaymentDueDay
          ? null
          : (paymentDueDay ?? this.paymentDueDay),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'label': label,
    'cardNumber': cardNumber,
    'balance': balance,
    'badge': badge,
    'network': network.name,
    'hasChip': hasChip,
    'colorValue': colorValue,
    'gradientColors': gradientColors,
    'creditLimit': creditLimit,
    'statementNote': statementNote,
    'statementDay': statementDay,
    'paymentDueDay': paymentDueDay,
  };

  factory WalletAccount.fromJson(Map<String, dynamic> json) {
    return WalletAccount(
      id: json['id'] as String,
      name: json['name'] as String,
      label: json['label'] as String,
      cardNumber: json['cardNumber'] as String,
      balance: (json['balance'] as num).toInt(),
      badge: json['badge'] as String,
      network: CardNetwork.fromKey(json['network'] as String),
      hasChip: json['hasChip'] as bool? ?? false,
      colorValue: (json['colorValue'] as num).toInt(),
      gradientColors: (json['gradientColors'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      creditLimit: (json['creditLimit'] as num?)?.toInt(),
      statementNote: json['statementNote'] as String?,
      statementDay: (json['statementDay'] as num?)?.toInt(),
      paymentDueDay: (json['paymentDueDay'] as num?)?.toInt(),
    );
  }
}

@immutable
class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.title,
    required this.brandLogo,
    required this.brandColorValue,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.dayLabel,
    required this.timeLabel,
    required this.createdAtMs,
    this.toWalletId,
    this.customCategoryId,
    this.receiptImagePath,
  });

  final String id;
  final String title;
  final String brandLogo;
  final int brandColorValue;
  final int amount;
  final TransactionType type;
  final CategoryId categoryId;
  final String walletId;
  final String dayLabel;
  final String timeLabel;
  final int createdAtMs;
  final String? toWalletId;
  final String? customCategoryId;
  final String? receiptImagePath;

  DateTime get createdAt => DateTime.fromMillisecondsSinceEpoch(createdAtMs);

  String get categoryKey => customCategoryId ?? categoryId.name;

  FinanceTransaction copyWith({
    String? id,
    String? title,
    String? brandLogo,
    int? brandColorValue,
    int? amount,
    TransactionType? type,
    CategoryId? categoryId,
    String? walletId,
    String? dayLabel,
    String? timeLabel,
    int? createdAtMs,
    String? toWalletId,
    bool clearToWalletId = false,
    String? customCategoryId,
    bool clearCustomCategoryId = false,
    String? receiptImagePath,
    bool clearReceiptImagePath = false,
  }) {
    return FinanceTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      brandLogo: brandLogo ?? this.brandLogo,
      brandColorValue: brandColorValue ?? this.brandColorValue,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      dayLabel: dayLabel ?? this.dayLabel,
      timeLabel: timeLabel ?? this.timeLabel,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      toWalletId: clearToWalletId ? null : (toWalletId ?? this.toWalletId),
      customCategoryId: clearCustomCategoryId
          ? null
          : (customCategoryId ?? this.customCategoryId),
      receiptImagePath: clearReceiptImagePath
          ? null
          : (receiptImagePath ?? this.receiptImagePath),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'brandLogo': brandLogo,
    'brandColorValue': brandColorValue,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId.name,
    'walletId': walletId,
    'dayLabel': dayLabel,
    'timeLabel': timeLabel,
    'createdAtMs': createdAtMs,
    'toWalletId': toWalletId,
    'customCategoryId': customCategoryId,
    'receiptImagePath': receiptImagePath,
  };

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String? ?? 'expense';
    final parsedType = switch (rawType) {
      'income' => TransactionType.income,
      'transfer' => TransactionType.transfer,
      _ => TransactionType.expense,
    };
    return FinanceTransaction(
      id: json['id'] as String,
      title: json['title'] as String,
      brandLogo: json['brandLogo'] as String? ?? 'bag',
      brandColorValue: (json['brandColorValue'] as num).toInt(),
      amount: (json['amount'] as num).toInt(),
      type: parsedType,
      categoryId: CategoryId.fromKey(json['categoryId'] as String),
      walletId: json['walletId'] as String,
      dayLabel: json['dayLabel'] as String,
      timeLabel: json['timeLabel'] as String,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      toWalletId: json['toWalletId'] as String?,
      customCategoryId: json['customCategoryId'] as String?,
      receiptImagePath: json['receiptImagePath'] as String?,
    );
  }
}

@immutable
class SavingGoal {
  const SavingGoal({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.currentAmount,
    required this.targetAmount,
    required this.colorValue,
    this.deadlineMs,
  });

  final String id;
  final String name;
  final String subtitle;
  final int currentAmount;
  final int targetAmount;
  final int colorValue;
  final int? deadlineMs;

  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  DateTime? get deadline =>
      deadlineMs == null ? null : DateTime.fromMillisecondsSinceEpoch(deadlineMs!);

  SavingGoal copyWith({
    String? name,
    String? subtitle,
    int? currentAmount,
    int? targetAmount,
    int? colorValue,
    int? deadlineMs,
    bool clearDeadline = false,
  }) {
    return SavingGoal(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      currentAmount: currentAmount ?? this.currentAmount,
      targetAmount: targetAmount ?? this.targetAmount,
      colorValue: colorValue ?? this.colorValue,
      deadlineMs: clearDeadline ? null : (deadlineMs ?? this.deadlineMs),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subtitle': subtitle,
    'currentAmount': currentAmount,
    'targetAmount': targetAmount,
    'colorValue': colorValue,
    'deadlineMs': deadlineMs,
  };

  factory SavingGoal.fromJson(Map<String, dynamic> json) {
    return SavingGoal(
      id: json['id'] as String,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String,
      currentAmount: (json['currentAmount'] as num).toInt(),
      targetAmount: (json['targetAmount'] as num).toInt(),
      colorValue: (json['colorValue'] as num).toInt(),
      deadlineMs: (json['deadlineMs'] as num?)?.toInt(),
    );
  }
}

@immutable
class QuickTemplate {
  const QuickTemplate({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.categoryId,
    this.customCategoryId,
    this.walletId,
    required this.brandLogo,
    required this.brandColorValue,
  });

  final String id;
  final String title;
  final int amount;
  final TransactionType type;
  final CategoryId categoryId;
  final String? customCategoryId;
  final String? walletId;
  final String brandLogo;
  final int brandColorValue;

  String get categoryKey => customCategoryId ?? categoryId.name;

  QuickTemplate copyWith({
    String? title,
    int? amount,
    TransactionType? type,
    CategoryId? categoryId,
    String? customCategoryId,
    bool clearCustomCategoryId = false,
    String? walletId,
    bool clearWalletId = false,
    String? brandLogo,
    int? brandColorValue,
  }) {
    return QuickTemplate(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      customCategoryId: clearCustomCategoryId
          ? null
          : (customCategoryId ?? this.customCategoryId),
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      brandLogo: brandLogo ?? this.brandLogo,
      brandColorValue: brandColorValue ?? this.brandColorValue,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId.name,
    'customCategoryId': customCategoryId,
    'walletId': walletId,
    'brandLogo': brandLogo,
    'brandColorValue': brandColorValue,
  };

  factory QuickTemplate.fromJson(Map<String, dynamic> json) {
    final rawType = json['type'] as String? ?? 'expense';
    return QuickTemplate(
      id: json['id'] as String,
      title: json['title'] as String,
      amount: (json['amount'] as num).toInt(),
      type: rawType == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      categoryId: CategoryId.fromKey(json['categoryId'] as String? ?? 'food'),
      customCategoryId: json['customCategoryId'] as String?,
      walletId: json['walletId'] as String?,
      brandLogo: json['brandLogo'] as String? ?? 'food',
      brandColorValue:
          (json['brandColorValue'] as num?)?.toInt() ?? 0xFFF59E0B,
    );
  }
}

@immutable
class UpcomingDueItem {
  const UpcomingDueItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.daysUntilDue,
    required this.brandLogo,
    required this.colorValue,
    required this.isCreditCard,
    this.billId,
    this.creditWalletId,
  });

  final String id;
  final String title;
  final String subtitle;
  final int amount;
  final int daysUntilDue;
  final String brandLogo;
  final int colorValue;
  final bool isCreditCard;
  final String? billId;
  final String? creditWalletId;
}

@immutable
class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.name,
    required this.brandLogo,
    required this.gradientColors,
    required this.dueDateLabel,
    required this.amount,
    required this.walletBadge,
    this.dueDay = 1,
    this.walletId,
    this.categoryKey,
    this.nextDueMs,
    this.remindDaysBefore = 2,
    this.lastPaidMs,
    this.autoPay = false,
    this.lastAutoPaidYm,
  });

  final String id;
  final String name;
  final String brandLogo;
  final List<int> gradientColors;
  final String dueDateLabel;
  final int amount;
  final String walletBadge;
  final int dueDay;
  final String? walletId;
  final String? categoryKey;
  final int? nextDueMs;
  final int remindDaysBefore;
  final int? lastPaidMs;
  final bool autoPay;
  final String? lastAutoPaidYm;

  DateTime? get nextDueDate =>
      nextDueMs == null ? null : DateTime.fromMillisecondsSinceEpoch(nextDueMs!);

  RecurringBill copyWith({
    String? name,
    String? brandLogo,
    List<int>? gradientColors,
    String? dueDateLabel,
    int? amount,
    String? walletBadge,
    int? dueDay,
    String? walletId,
    bool clearWalletId = false,
    String? categoryKey,
    int? nextDueMs,
    int? remindDaysBefore,
    int? lastPaidMs,
    bool? autoPay,
    String? lastAutoPaidYm,
  }) {
    return RecurringBill(
      id: id,
      name: name ?? this.name,
      brandLogo: brandLogo ?? this.brandLogo,
      gradientColors: gradientColors ?? this.gradientColors,
      dueDateLabel: dueDateLabel ?? this.dueDateLabel,
      amount: amount ?? this.amount,
      walletBadge: walletBadge ?? this.walletBadge,
      dueDay: dueDay ?? this.dueDay,
      walletId: clearWalletId ? null : (walletId ?? this.walletId),
      categoryKey: categoryKey ?? this.categoryKey,
      nextDueMs: nextDueMs ?? this.nextDueMs,
      remindDaysBefore: remindDaysBefore ?? this.remindDaysBefore,
      lastPaidMs: lastPaidMs ?? this.lastPaidMs,
      autoPay: autoPay ?? this.autoPay,
      lastAutoPaidYm: lastAutoPaidYm ?? this.lastAutoPaidYm,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brandLogo': brandLogo,
    'gradientColors': gradientColors,
    'dueDateLabel': dueDateLabel,
    'amount': amount,
    'walletBadge': walletBadge,
    'dueDay': dueDay,
    'walletId': walletId,
    'categoryKey': categoryKey,
    'nextDueMs': nextDueMs,
    'remindDaysBefore': remindDaysBefore,
    'lastPaidMs': lastPaidMs,
    'autoPay': autoPay,
    'lastAutoPaidYm': lastAutoPaidYm,
  };

  factory RecurringBill.fromJson(Map<String, dynamic> json) {
    return RecurringBill(
      id: json['id'] as String,
      name: json['name'] as String,
      brandLogo: json['brandLogo'] as String,
      gradientColors: (json['gradientColors'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      dueDateLabel: json['dueDateLabel'] as String,
      amount: (json['amount'] as num).toInt(),
      walletBadge: json['walletBadge'] as String,
      dueDay: (json['dueDay'] as num?)?.toInt() ?? 1,
      walletId: json['walletId'] as String?,
      categoryKey: json['categoryKey'] as String?,
      nextDueMs: (json['nextDueMs'] as num?)?.toInt(),
      remindDaysBefore: (json['remindDaysBefore'] as num?)?.toInt() ?? 2,
      lastPaidMs: (json['lastPaidMs'] as num?)?.toInt(),
      autoPay: json['autoPay'] as bool? ?? false,
      lastAutoPaidYm: json['lastAutoPaidYm'] as String?,
    );
  }
}

@immutable
class DebtRecord {
  const DebtRecord({
    required this.id,
    required this.personName,
    required this.amount,
    this.paidAmount = 0,
    required this.direction,
    this.walletId,
    this.note = '',
    required this.createdAtMs,
    this.dueDateMs,
    this.isSettled = false,
  });

  final String id;
  final String personName;
  final int amount;
  final int paidAmount;
  final DebtDirection direction;
  final String? walletId;
  final String note;
  final int createdAtMs;
  final int? dueDateMs;
  final bool isSettled;

  int get remainingAmount =>
      isSettled ? 0 : (amount - paidAmount).clamp(0, amount);

  double get progress =>
      amount <= 0 ? 1.0 : (paidAmount / amount).clamp(0.0, 1.0);

  DateTime? get dueDate =>
      dueDateMs == null ? null : DateTime.fromMillisecondsSinceEpoch(dueDateMs!);

  DebtRecord copyWith({
    String? personName,
    int? amount,
    int? paidAmount,
    DebtDirection? direction,
    String? walletId,
    String? note,
    int? dueDateMs,
    bool clearDueDate = false,
    bool? isSettled,
  }) {
    return DebtRecord(
      id: id,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      direction: direction ?? this.direction,
      walletId: walletId ?? this.walletId,
      note: note ?? this.note,
      createdAtMs: createdAtMs,
      dueDateMs: clearDueDate ? null : (dueDateMs ?? this.dueDateMs),
      isSettled: isSettled ?? this.isSettled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'personName': personName,
    'amount': amount,
    'paidAmount': paidAmount,
    'direction': direction.name,
    'walletId': walletId,
    'note': note,
    'createdAtMs': createdAtMs,
    'dueDateMs': dueDateMs,
    'isSettled': isSettled,
  };

  factory DebtRecord.fromJson(Map<String, dynamic> json) {
    return DebtRecord(
      id: json['id'] as String,
      personName: json['personName'] as String,
      amount: (json['amount'] as num).toInt(),
      paidAmount: (json['paidAmount'] as num?)?.toInt() ?? 0,
      direction: DebtDirection.fromKey(json['direction'] as String? ?? 'lend'),
      walletId: json['walletId'] as String?,
      note: json['note'] as String? ?? '',
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      dueDateMs: (json['dueDateMs'] as num?)?.toInt(),
      isSettled: json['isSettled'] as bool? ?? false,
    );
  }
}

@immutable
class TransactionFilter {
  const TransactionFilter({
    this.types = const {},
    this.walletIds = const {},
    this.categoryKeys = const {},
    this.minAmount,
    this.maxAmount,
    this.startDate,
    this.endDate,
  });

  final Set<TransactionType> types;
  final Set<String> walletIds;
  final Set<String> categoryKeys;
  final int? minAmount;
  final int? maxAmount;
  final DateTime? startDate;
  final DateTime? endDate;

  static const TransactionFilter empty = TransactionFilter();

  bool get isActive =>
      types.isNotEmpty ||
      walletIds.isNotEmpty ||
      categoryKeys.isNotEmpty ||
      minAmount != null ||
      maxAmount != null ||
      startDate != null ||
      endDate != null;

  int get activeCount {
    var count = 0;
    if (types.isNotEmpty) count++;
    if (walletIds.isNotEmpty) count++;
    if (categoryKeys.isNotEmpty) count++;
    if (minAmount != null || maxAmount != null) count++;
    if (startDate != null || endDate != null) count++;
    return count;
  }

  TransactionFilter copyWith({
    Set<TransactionType>? types,
    Set<String>? walletIds,
    Set<String>? categoryKeys,
    int? minAmount,
    bool clearMinAmount = false,
    int? maxAmount,
    bool clearMaxAmount = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
  }) {
    return TransactionFilter(
      types: types ?? this.types,
      walletIds: walletIds ?? this.walletIds,
      categoryKeys: categoryKeys ?? this.categoryKeys,
      minAmount: clearMinAmount ? null : (minAmount ?? this.minAmount),
      maxAmount: clearMaxAmount ? null : (maxAmount ?? this.maxAmount),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
    );
  }
}

@immutable
class DailySpendPoint {
  const DailySpendPoint({required this.dayLabel, required this.amount});

  final String dayLabel;
  final int amount;
}

@immutable
class MonthlySummaryPoint {
  const MonthlySummaryPoint({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
  });

  final int year;
  final int month;
  final int income;
  final int expense;

  int get net => income - expense;
  String get shortLabel => 'T$month';
}

@immutable
class BudgetAlertItem {
  const BudgetAlertItem({
    required this.categoryKey,
    required this.categoryName,
    required this.colorValue,
    required this.spent,
    required this.limit,
  });

  final String categoryKey;
  final String categoryName;
  final int colorValue;
  final int spent;
  final int limit;

  int get percent => limit <= 0 ? 0 : ((spent / limit) * 100).round();
  bool get isOverBudget => limit > 0 && spent >= limit;
}

@immutable
class MonthlyRecapData {
  const MonthlyRecapData({
    required this.year,
    required this.month,
    required this.totalIncome,
    required this.totalExpense,
    required this.netSavings,
    required this.savingsRatePercent,
    required this.transactionCount,
    required this.topCategoryName,
    required this.topCategoryAmount,
    required this.topCategoryColorValue,
    required this.topMerchantName,
    required this.topMerchantAmount,
    required this.topMerchantCount,
    required this.highestSpendDay,
    required this.highestSpendDayAmount,
    required this.noSpendDays,
    required this.withinDailyBudgetStreak,
    required this.expenseDeltaPercent,
    required this.totalSavedInGoals,
    required this.activeGoalCount,
  });

  final int year;
  final int month;
  final int totalIncome;
  final int totalExpense;
  final int netSavings;
  final int savingsRatePercent;
  final int transactionCount;
  final String? topCategoryName;
  final int topCategoryAmount;
  final int topCategoryColorValue;
  final String? topMerchantName;
  final int topMerchantAmount;
  final int topMerchantCount;
  final int? highestSpendDay;
  final int highestSpendDayAmount;
  final int noSpendDays;
  final int withinDailyBudgetStreak;
  final int? expenseDeltaPercent;
  final int totalSavedInGoals;
  final int activeGoalCount;
}

@immutable
class AppSettings {
  const AppSettings({
    this.isDarkMode = false,
    this.themePreset,
    this.accent = AccentPreset.emerald,
    this.barStyle = BottomBarStyle.liquidGlass,
    this.hideBalanceByDefault = false,
    this.faceIdEnabled = true,
    this.privacyBlurOnBackground = true,
    this.ownerName = 'Bui Duc Thang',
    this.avatarType = 'logo',
    this.avatarValue = '',
    this.avatarColorValue = 0xFFB5D3D5,
    this.autoLockSeconds = 0,
    this.dailyReminderEnabled = false,
    this.dailyReminderHour = 21,
    this.dailyReminderMinute = 0,
    this.billReminderEnabled = true,
    this.clipboardAutoDetect = true,
  });

  final bool isDarkMode;
  final ThemeModePreset? themePreset;
  final AccentPreset accent;
  final BottomBarStyle barStyle;
  final bool hideBalanceByDefault;
  final bool faceIdEnabled;
  final bool privacyBlurOnBackground;
  final String ownerName;

  /// `'logo'`, `'photo'` (base64 JPEG), `'monogram'`, or `'emoji'`.
  final String avatarType;
  final String avatarValue;
  final int avatarColorValue;

  final int autoLockSeconds;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool billReminderEnabled;
  final bool clipboardAutoDetect;

  ThemeModePreset get resolvedThemePreset =>
      themePreset ??
      (isDarkMode ? ThemeModePreset.dark : ThemeModePreset.light);

  bool get isOledBlack => resolvedThemePreset == ThemeModePreset.oled;

  AppSettings copyWith({
    bool? isDarkMode,
    ThemeModePreset? themePreset,
    AccentPreset? accent,
    BottomBarStyle? barStyle,
    bool? hideBalanceByDefault,
    bool? faceIdEnabled,
    bool? privacyBlurOnBackground,
    String? ownerName,
    String? avatarType,
    String? avatarValue,
    int? avatarColorValue,
    int? autoLockSeconds,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    bool? billReminderEnabled,
    bool? clipboardAutoDetect,
  }) {
    final nextPreset =
        themePreset ??
        (isDarkMode != null
            ? (isDarkMode ? ThemeModePreset.dark : ThemeModePreset.light)
            : this.themePreset);
    final nextDark =
        nextPreset != null ? nextPreset.isDark : (isDarkMode ?? this.isDarkMode);
    return AppSettings(
      isDarkMode: nextDark,
      themePreset: nextPreset,
      accent: accent ?? this.accent,
      barStyle: barStyle ?? this.barStyle,
      hideBalanceByDefault: hideBalanceByDefault ?? this.hideBalanceByDefault,
      faceIdEnabled: faceIdEnabled ?? this.faceIdEnabled,
      privacyBlurOnBackground:
          privacyBlurOnBackground ?? this.privacyBlurOnBackground,
      ownerName: ownerName ?? this.ownerName,
      avatarType: avatarType ?? this.avatarType,
      avatarValue: avatarValue ?? this.avatarValue,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
      billReminderEnabled: billReminderEnabled ?? this.billReminderEnabled,
      clipboardAutoDetect: clipboardAutoDetect ?? this.clipboardAutoDetect,
    );
  }

  Map<String, dynamic> toJson() => {
    'isDarkMode': resolvedThemePreset.isDark,
    'themePreset': resolvedThemePreset.name,
    'accent': accent.name,
    'barStyle': barStyle.name,
    'hideBalanceByDefault': hideBalanceByDefault,
    'faceIdEnabled': faceIdEnabled,
    'privacyBlurOnBackground': privacyBlurOnBackground,
    'ownerName': ownerName,
    'avatarType': avatarType,
    'avatarValue': avatarValue,
    'avatarColorValue': avatarColorValue,
    'autoLockSeconds': autoLockSeconds,
    'dailyReminderEnabled': dailyReminderEnabled,
    'dailyReminderHour': dailyReminderHour,
    'dailyReminderMinute': dailyReminderMinute,
    'billReminderEnabled': billReminderEnabled,
    'clipboardAutoDetect': clipboardAutoDetect,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final legacyDark = json['isDarkMode'] as bool? ?? false;
    final preset = ThemeModePreset.fromKey(
      json['themePreset'] as String?,
      fallbackDark: legacyDark,
    );
    return AppSettings(
      isDarkMode: preset.isDark,
      themePreset: preset,
      accent: AccentPreset.fromKey(json['accent'] as String? ?? 'emerald'),
      barStyle: BottomBarStyle.fromKey(
        json['barStyle'] as String? ?? 'liquidGlass',
      ),
      hideBalanceByDefault: json['hideBalanceByDefault'] as bool? ?? false,
      faceIdEnabled: json['faceIdEnabled'] as bool? ?? true,
      privacyBlurOnBackground:
          json['privacyBlurOnBackground'] as bool? ?? true,
      ownerName: json['ownerName'] as String? ?? 'Bui Duc Thang',
      avatarType: json['avatarType'] as String? ?? 'logo',
      avatarValue: json['avatarValue'] as String? ?? '',
      avatarColorValue:
          (json['avatarColorValue'] as num?)?.toInt() ?? 0xFFB5D3D5,
      autoLockSeconds: (json['autoLockSeconds'] as num?)?.toInt() ?? 0,
      dailyReminderEnabled: json['dailyReminderEnabled'] as bool? ?? false,
      dailyReminderHour: (json['dailyReminderHour'] as num?)?.toInt() ?? 21,
      dailyReminderMinute: (json['dailyReminderMinute'] as num?)?.toInt() ?? 0,
      billReminderEnabled: json['billReminderEnabled'] as bool? ?? true,
      clipboardAutoDetect: json['clipboardAutoDetect'] as bool? ?? true,
    );
  }
}

@immutable
class SyncConfig {
  const SyncConfig({
    this.enabled = false,
    this.databaseUrl = '',
    this.syncKey = '',
    this.lastSyncedMs = 0,
    this.deviceName = '',
    this.lastSyncedDeviceName = '',
  });

  final bool enabled;
  final String databaseUrl;
  final String syncKey;
  final int lastSyncedMs;
  final String deviceName;
  final String lastSyncedDeviceName;

  bool get isConfigured =>
      databaseUrl.trim().isNotEmpty && syncKey.trim().length >= 6;

  bool get looksLikeFirebaseConsoleUrl {
    final lower = databaseUrl.trim().toLowerCase();
    return lower.contains('console.firebase.google.com') ||
        lower.contains('firebase.google.com/project');
  }

  /// Strips whitespace, accidental `/data`, `/kova_vaults`, `/.json`, query, or fragment
  /// so user paste mistakes never break Firebase RTDB REST endpoints.
  String get normalizedDatabaseUrl {
    var u = databaseUrl.replaceAll(RegExp(r'\s+'), '').trim();
    if (u.isEmpty) return '';
    if (!u.startsWith('http://') && !u.startsWith('https://')) {
      u = 'https://$u';
    }
    final parsed = Uri.tryParse(u);
    if (parsed != null && parsed.host.isNotEmpty) {
      final host = parsed.host.toLowerCase();
      final isRtdbHost =
          host.endsWith('.firebasedatabase.app') ||
          host.endsWith('.firebaseio.com');
      if (isRtdbHost) {
        final portPart = parsed.hasPort ? ':${parsed.port}' : '';
        return '${parsed.scheme}://${parsed.host}$portPart';
      }
    }
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  SyncConfig copyWith({
    bool? enabled,
    String? databaseUrl,
    String? syncKey,
    int? lastSyncedMs,
    String? deviceName,
    String? lastSyncedDeviceName,
  }) {
    return SyncConfig(
      enabled: enabled ?? this.enabled,
      databaseUrl: databaseUrl ?? this.databaseUrl,
      syncKey: syncKey ?? this.syncKey,
      lastSyncedMs: lastSyncedMs ?? this.lastSyncedMs,
      deviceName: deviceName ?? this.deviceName,
      lastSyncedDeviceName: lastSyncedDeviceName ?? this.lastSyncedDeviceName,
    );
  }

  Map<String, dynamic> toJson() => {
    'enabled': enabled,
    'databaseUrl': databaseUrl,
    'syncKey': syncKey,
    'lastSyncedMs': lastSyncedMs,
    'deviceName': deviceName,
    'lastSyncedDeviceName': lastSyncedDeviceName,
  };

  factory SyncConfig.fromJson(Map<String, dynamic> json) {
    return SyncConfig(
      enabled: json['enabled'] as bool? ?? false,
      databaseUrl: json['databaseUrl'] as String? ?? '',
      syncKey: json['syncKey'] as String? ?? '',
      lastSyncedMs: (json['lastSyncedMs'] as num?)?.toInt() ?? 0,
      deviceName: json['deviceName'] as String? ?? '',
      lastSyncedDeviceName: json['lastSyncedDeviceName'] as String? ?? '',
    );
  }
}

@immutable
class VaultSnapshot {
  const VaultSnapshot({
    required this.wallets,
    required this.transactions,
    required this.budgets,
    required this.goals,
    required this.recurringBills,
    required this.settings,
    this.customCategories = const [],
    this.customBudgets = const {},
    this.debts = const [],
    this.quickTemplates = const [],
    this.deletedIds = const {},
    this.updatedAtMs = 0,
  });

  final List<WalletAccount> wallets;
  final List<FinanceTransaction> transactions;
  final Map<CategoryId, int> budgets;
  final List<SavingGoal> goals;
  final List<RecurringBill> recurringBills;
  final AppSettings settings;
  final List<CustomCategory> customCategories;
  final Map<String, int> customBudgets;
  final List<DebtRecord> debts;
  final List<QuickTemplate> quickTemplates;
  final Map<String, int> deletedIds;
  final int updatedAtMs;

  VaultSnapshot copyWith({
    List<WalletAccount>? wallets,
    List<FinanceTransaction>? transactions,
    Map<CategoryId, int>? budgets,
    List<SavingGoal>? goals,
    List<RecurringBill>? recurringBills,
    AppSettings? settings,
    List<CustomCategory>? customCategories,
    Map<String, int>? customBudgets,
    List<DebtRecord>? debts,
    List<QuickTemplate>? quickTemplates,
    Map<String, int>? deletedIds,
    int? updatedAtMs,
  }) {
    return VaultSnapshot(
      wallets: wallets ?? this.wallets,
      transactions: transactions ?? this.transactions,
      budgets: budgets ?? this.budgets,
      goals: goals ?? this.goals,
      recurringBills: recurringBills ?? this.recurringBills,
      settings: settings ?? this.settings,
      customCategories: customCategories ?? this.customCategories,
      customBudgets: customBudgets ?? this.customBudgets,
      debts: debts ?? this.debts,
      quickTemplates: quickTemplates ?? this.quickTemplates,
      deletedIds: deletedIds ?? this.deletedIds,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 5,
    'updatedAtMs': updatedAtMs,
    'deletedIds': deletedIds,
    'wallets': wallets.map((w) => w.toJson()).toList(),
    'transactions': transactions.map((t) => t.toJson()).toList(),
    'budgets': budgets.map((k, v) => MapEntry(k.name, v)),
    'customBudgets': customBudgets,
    'goals': goals.map((g) => g.toJson()).toList(),
    'recurringBills': recurringBills.map((r) => r.toJson()).toList(),
    'customCategories': customCategories.map((c) => c.toJson()).toList(),
    'debts': debts.map((d) => d.toJson()).toList(),
    'quickTemplates': quickTemplates.map((t) => t.toJson()).toList(),
    'settings': settings.toJson(),
  };

  factory VaultSnapshot.fromJson(Map<String, dynamic> json) {
    final rawBudgets = json['budgets'] as Map<String, dynamic>? ?? {};
    final budgets = <CategoryId, int>{};
    for (final entry in rawBudgets.entries) {
      budgets[CategoryId.fromKey(entry.key)] = (entry.value as num).toInt();
    }
    final rawCustomBudgets =
        json['customBudgets'] as Map<String, dynamic>? ?? {};
    final customBudgets = <String, int>{};
    for (final entry in rawCustomBudgets.entries) {
      customBudgets[entry.key] = (entry.value as num).toInt();
    }
    final rawDeleted = json['deletedIds'] as Map<String, dynamic>? ?? {};
    final deletedIds = <String, int>{};
    for (final entry in rawDeleted.entries) {
      deletedIds[entry.key] = (entry.value as num).toInt();
    }
    return VaultSnapshot(
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
      wallets: (json['wallets'] as List<dynamic>? ?? const [])
          .map((e) => WalletAccount.fromJson(e as Map<String, dynamic>))
          .toList(),
      transactions: (json['transactions'] as List<dynamic>? ?? const [])
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
      budgets: budgets,
      customBudgets: customBudgets,
      goals: (json['goals'] as List<dynamic>? ?? const [])
          .map((e) => SavingGoal.fromJson(e as Map<String, dynamic>))
          .toList(),
      recurringBills: (json['recurringBills'] as List<dynamic>? ?? const [])
          .map((e) => RecurringBill.fromJson(e as Map<String, dynamic>))
          .toList(),
      customCategories: (json['customCategories'] as List<dynamic>? ?? const [])
          .map((e) => CustomCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      debts: (json['debts'] as List<dynamic>? ?? const [])
          .map((e) => DebtRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      quickTemplates: (json['quickTemplates'] as List<dynamic>? ?? const [])
          .map((e) => QuickTemplate.fromJson(e as Map<String, dynamic>))
          .toList(),
      settings: AppSettings.fromJson(
        json['settings'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}
