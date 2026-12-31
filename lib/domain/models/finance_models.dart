import 'package:flutter/foundation.dart';

enum TransactionType { expense, income }

enum CategoryId {
  food,
  transport,
  shopping,
  bills,
  fun,
  income;

  String get displayName => switch (this) {
    CategoryId.food => 'Ăn uống',
    CategoryId.transport => 'Di chuyển',
    CategoryId.shopping => 'Mua sắm',
    CategoryId.bills => 'Hóa đơn',
    CategoryId.fun => 'Giải trí',
    CategoryId.income => 'Thu nhập',
  };

  int get colorValue => switch (this) {
    CategoryId.food => 0xFFF59E0B,
    CategoryId.transport => 0xFF0EA5E9,
    CategoryId.shopping => 0xFFEC4899,
    CategoryId.bills => 0xFF6366F1,
    CategoryId.fun => 0xFF14B8A6,
    CategoryId.income => 0xFF10B981,
  };

  String get fallbackBrandKey => switch (this) {
    CategoryId.food => 'food',
    CategoryId.transport => 'fuel',
    CategoryId.shopping => 'bag',
    CategoryId.bills => 'evn',
    CategoryId.fun => 'cgv',
    CategoryId.income => 'salary',
  };

  static CategoryId fromKey(String raw) {
    return CategoryId.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => CategoryId.food,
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
  mono;

  String get label => switch (this) {
    AccentPreset.emerald => 'Emerald',
    AccentPreset.cobalt => 'Cobalt',
    AccentPreset.mono => 'Mono',
  };

  static AccentPreset fromKey(String raw) {
    return AccentPreset.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => AccentPreset.emerald,
    );
  }
}

enum BottomBarStyle {
  liquidGlass,
  native,
  minimal;

  String get label => switch (this) {
    BottomBarStyle.liquidGlass => 'Bar Kính iOS 26',
    BottomBarStyle.native => 'Bar Đầy',
    BottomBarStyle.minimal => 'Bar Tối giản',
  };

  static BottomBarStyle fromKey(String raw) {
    return BottomBarStyle.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => BottomBarStyle.liquidGlass,
    );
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
    String? statementNote,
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
      creditLimit: creditLimit ?? this.creditLimit,
      statementNote: statementNote ?? this.statementNote,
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
  };

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) {
    return FinanceTransaction(
      id: json['id'] as String,
      title: json['title'] as String,
      brandLogo: json['brandLogo'] as String? ?? 'bag',
      brandColorValue: (json['brandColorValue'] as num).toInt(),
      amount: (json['amount'] as num).toInt(),
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      categoryId: CategoryId.fromKey(json['categoryId'] as String),
      walletId: json['walletId'] as String,
      dayLabel: json['dayLabel'] as String,
      timeLabel: json['timeLabel'] as String,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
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
  });

  final String id;
  final String name;
  final String subtitle;
  final int currentAmount;
  final int targetAmount;
  final int colorValue;

  double get progress =>
      targetAmount <= 0 ? 0 : (currentAmount / targetAmount).clamp(0.0, 1.0);

  SavingGoal copyWith({
    String? name,
    String? subtitle,
    int? currentAmount,
    int? targetAmount,
    int? colorValue,
  }) {
    return SavingGoal(
      id: id,
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      currentAmount: currentAmount ?? this.currentAmount,
      targetAmount: targetAmount ?? this.targetAmount,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'subtitle': subtitle,
    'currentAmount': currentAmount,
    'targetAmount': targetAmount,
    'colorValue': colorValue,
  };

  factory SavingGoal.fromJson(Map<String, dynamic> json) {
    return SavingGoal(
      id: json['id'] as String,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String,
      currentAmount: (json['currentAmount'] as num).toInt(),
      targetAmount: (json['targetAmount'] as num).toInt(),
      colorValue: (json['colorValue'] as num).toInt(),
    );
  }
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
  });

  final String id;
  final String name;
  final String brandLogo;
  final List<int> gradientColors;
  final String dueDateLabel;
  final int amount;
  final String walletBadge;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brandLogo': brandLogo,
    'gradientColors': gradientColors,
    'dueDateLabel': dueDateLabel,
    'amount': amount,
    'walletBadge': walletBadge,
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
    );
  }
}

@immutable
class DailySpendPoint {
  const DailySpendPoint({required this.dayLabel, required this.amount});

  final String dayLabel;
  final int amount;

  Map<String, dynamic> toJson() => {'dayLabel': dayLabel, 'amount': amount};

  factory DailySpendPoint.fromJson(Map<String, dynamic> json) {
    return DailySpendPoint(
      dayLabel: json['dayLabel'] as String,
      amount: (json['amount'] as num).toInt(),
    );
  }
}

@immutable
class AppSettings {
  const AppSettings({
    this.isDarkMode = false,
    this.accent = AccentPreset.emerald,
    this.barStyle = BottomBarStyle.liquidGlass,
    this.hideBalanceByDefault = false,
    this.faceIdEnabled = true,
    this.privacyBlurOnBackground = true,
    this.ownerName = 'Bui Duc Thang',
  });

  final bool isDarkMode;
  final AccentPreset accent;
  final BottomBarStyle barStyle;
  final bool hideBalanceByDefault;
  final bool faceIdEnabled;
  final bool privacyBlurOnBackground;
  final String ownerName;

  AppSettings copyWith({
    bool? isDarkMode,
    AccentPreset? accent,
    BottomBarStyle? barStyle,
    bool? hideBalanceByDefault,
    bool? faceIdEnabled,
    bool? privacyBlurOnBackground,
    String? ownerName,
  }) {
    return AppSettings(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      accent: accent ?? this.accent,
      barStyle: barStyle ?? this.barStyle,
      hideBalanceByDefault: hideBalanceByDefault ?? this.hideBalanceByDefault,
      faceIdEnabled: faceIdEnabled ?? this.faceIdEnabled,
      privacyBlurOnBackground:
          privacyBlurOnBackground ?? this.privacyBlurOnBackground,
      ownerName: ownerName ?? this.ownerName,
    );
  }

  Map<String, dynamic> toJson() => {
    'isDarkMode': isDarkMode,
    'accent': accent.name,
    'barStyle': barStyle.name,
    'hideBalanceByDefault': hideBalanceByDefault,
    'faceIdEnabled': faceIdEnabled,
    'privacyBlurOnBackground': privacyBlurOnBackground,
    'ownerName': ownerName,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      accent: AccentPreset.fromKey(json['accent'] as String? ?? 'emerald'),
      barStyle: BottomBarStyle.fromKey(
        json['barStyle'] as String? ?? 'liquidGlass',
      ),
      hideBalanceByDefault: json['hideBalanceByDefault'] as bool? ?? false,
      faceIdEnabled: json['faceIdEnabled'] as bool? ?? true,
      privacyBlurOnBackground:
          json['privacyBlurOnBackground'] as bool? ?? true,
      ownerName: json['ownerName'] as String? ?? 'Bui Duc Thang',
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
    required this.dailyCurve,
    required this.calendarSpendK,
    required this.settings,
  });

  final List<WalletAccount> wallets;
  final List<FinanceTransaction> transactions;
  final Map<CategoryId, int> budgets;
  final List<SavingGoal> goals;
  final List<RecurringBill> recurringBills;
  final List<DailySpendPoint> dailyCurve;
  final List<int> calendarSpendK;
  final AppSettings settings;

  VaultSnapshot copyWith({
    List<WalletAccount>? wallets,
    List<FinanceTransaction>? transactions,
    Map<CategoryId, int>? budgets,
    List<SavingGoal>? goals,
    List<RecurringBill>? recurringBills,
    List<DailySpendPoint>? dailyCurve,
    List<int>? calendarSpendK,
    AppSettings? settings,
  }) {
    return VaultSnapshot(
      wallets: wallets ?? this.wallets,
      transactions: transactions ?? this.transactions,
      budgets: budgets ?? this.budgets,
      goals: goals ?? this.goals,
      recurringBills: recurringBills ?? this.recurringBills,
      dailyCurve: dailyCurve ?? this.dailyCurve,
      calendarSpendK: calendarSpendK ?? this.calendarSpendK,
      settings: settings ?? this.settings,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'wallets': wallets.map((w) => w.toJson()).toList(),
    'transactions': transactions.map((t) => t.toJson()).toList(),
    'budgets': budgets.map((k, v) => MapEntry(k.name, v)),
    'goals': goals.map((g) => g.toJson()).toList(),
    'recurringBills': recurringBills.map((r) => r.toJson()).toList(),
    'dailyCurve': dailyCurve.map((p) => p.toJson()).toList(),
    'calendarSpendK': calendarSpendK,
    'settings': settings.toJson(),
  };

  factory VaultSnapshot.fromJson(Map<String, dynamic> json) {
    final rawBudgets = json['budgets'] as Map<String, dynamic>? ?? {};
    final budgets = <CategoryId, int>{};
    for (final entry in rawBudgets.entries) {
      budgets[CategoryId.fromKey(entry.key)] = (entry.value as num).toInt();
    }
    return VaultSnapshot(
      wallets: (json['wallets'] as List<dynamic>)
          .map((e) => WalletAccount.fromJson(e as Map<String, dynamic>))
          .toList(),
      transactions: (json['transactions'] as List<dynamic>)
          .map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>))
          .toList(),
      budgets: budgets,
      goals: (json['goals'] as List<dynamic>)
          .map((e) => SavingGoal.fromJson(e as Map<String, dynamic>))
          .toList(),
      recurringBills: (json['recurringBills'] as List<dynamic>)
          .map((e) => RecurringBill.fromJson(e as Map<String, dynamic>))
          .toList(),
      dailyCurve: (json['dailyCurve'] as List<dynamic>)
          .map((e) => DailySpendPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      calendarSpendK: (json['calendarSpendK'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
      settings: AppSettings.fromJson(
        json['settings'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}
