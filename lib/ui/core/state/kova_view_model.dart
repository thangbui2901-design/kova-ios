import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/repositories/finance_repository.dart';
import '../../../data/services/biometric_auth_service.dart';
import '../../../data/services/cloud_sync_service.dart';
import '../../../data/services/kova_native_service.dart';
import '../../../domain/models/finance_models.dart';
import '../../../domain/use_cases/bank_sms_parser.dart';
import '../../../domain/use_cases/receipt_ocr_parser.dart';
import '../../../domain/use_cases/vietnamese_quick_parser.dart';
import '../../../domain/utils/vn_format.dart';

enum StatsSegment { expense, income, net }

@immutable
class CategoryStat {
  const CategoryStat({
    required this.categoryKey,
    required this.name,
    required this.colorValue,
    required this.iconKey,
    required this.totalAmount,
    required this.count,
    this.prevMonthAmount = 0,
    this.category,
  });

  final String categoryKey;
  final String name;
  final int colorValue;
  final String iconKey;
  final CategoryId? category;
  final int totalAmount;
  final int count;
  final int prevMonthAmount;

  int? get deltaPercent {
    if (prevMonthAmount <= 0) return null;
    return (((totalAmount - prevMonthAmount) / prevMonthAmount) * 100).round();
  }
}

class KovaViewModel extends ChangeNotifier {
  KovaViewModel({
    required this._repository,
    VietnameseQuickParser? parser,
    KovaNativeService? nativeService,
    BankSmsParser? bankSmsParser,
    ReceiptOcrParser? receiptParser,
    CloudSyncService? cloudSyncService,
  }) : _parser = parser ?? const VietnameseQuickParser(),
       _nativeService = nativeService ?? KovaNativeService(),
       _bankSmsParser = bankSmsParser ?? const BankSmsParser(),
       _receiptParser = receiptParser ?? const ReceiptOcrParser(),
       _cloudSync =
           cloudSyncService ??
           CloudSyncService(crypto: _repository.cryptoService) {
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _activeCalDay = now.day;
  }

  final FinanceRepository _repository;
  final VietnameseQuickParser _parser;
  final KovaNativeService _nativeService;
  final BankSmsParser _bankSmsParser;
  final ReceiptOcrParser _receiptParser;
  final CloudSyncService _cloudSync;

  int _idSeq = 0;
  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${++_idSeq}';

  VaultSnapshot _vault = LocalVaultDefaults.initial;
  VaultSnapshot get vault => _vault;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _isLocked = true;
  bool get isLocked => _isLocked;

  bool _isUsingDefaultPassword = true;
  bool get isUsingDefaultPassword => _isUsingDefaultPassword;

  int _splashReplayToken = 0;
  int get splashReplayToken => _splashReplayToken;

  int _activeTab = 0;
  int get activeTab => _activeTab;

  late int _selectedYear;
  int get selectedYear => _selectedYear;

  late int _selectedMonth;
  int get selectedMonth => _selectedMonth;

  bool _isPrivate = false;
  bool get isPrivate => _isPrivate;

  bool _searchOpen = false;
  bool get searchOpen => _searchOpen;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  TransactionFilter _filter = TransactionFilter.empty;
  TransactionFilter get transactionFilter => _filter;

  String? _walletFilterId;
  String? get walletFilterId => _walletFilterId;

  String? _activePulseCategoryKey;
  String? get activePulseCategoryKey => _activePulseCategoryKey;

  int _activeWalletStackIdx = 0;
  int get activeWalletStackIdx => _activeWalletStackIdx;

  StatsSegment _statsSegment = StatsSegment.expense;
  StatsSegment get statsSegment => _statsSegment;

  int? _scrubIndex;
  int? get scrubIndex => _scrubIndex;

  late int _activeCalDay;
  int get activeCalDay => _activeCalDay;

  bool _editingBudgets = false;
  bool get editingBudgets => _editingBudgets;

  // Device capabilities (Touch ID vs Face ID on iOS 15.8.8 + device name)
  DeviceCapabilities _deviceCapabilities = const DeviceCapabilities();
  DeviceCapabilities get deviceCapabilities => _deviceCapabilities;
  bool get isTouchIdDevice => _deviceCapabilities.isTouchId;
  String get biometricLabel => _deviceCapabilities.biometricLabel;

  // Clipboard bank SMS detector state
  DetectedBankSms? _detectedClipboardSms;
  DetectedBankSms? get detectedClipboardSms => _detectedClipboardSms;
  String? _lastDismissedClipboardRaw;

  // Motion & feedback state
  String? _lastNewTxId;
  String? get lastNewTxId => _lastNewTxId;

  int? _shimmerWalletIdx;
  int? get shimmerWalletIdx => _shimmerWalletIdx;

  String? _shimmerGoalId;
  String? get shimmerGoalId => _shimmerGoalId;

  int _confettiTick = 0;
  int get confettiTick => _confettiTick;

  String? _toastMessage;
  String? get toastMessage => _toastMessage;

  VoidCallback? _toastUndoAction;
  bool get hasToastUndo => _toastUndoAction != null;

  Timer? _toastTimer;
  Timer? _newTxHighlightTimer;
  Timer? _shimmerWalletTimer;
  Timer? _shimmerGoalTimer;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  // Convenience getters
  AppSettings get settings => _vault.settings;
  List<WalletAccount> get wallets => _vault.wallets;
  List<FinanceTransaction> get transactions => _vault.transactions;
  Map<CategoryId, int> get budgets => _vault.budgets;
  Map<String, int> get customBudgets => _vault.customBudgets;
  List<SavingGoal> get goals => _vault.goals;
  List<RecurringBill> get recurringBills => _vault.recurringBills;
  List<CustomCategory> get customCategories => _vault.customCategories;
  List<DebtRecord> get debts => _vault.debts;
  List<QuickTemplate> get quickTemplates => _vault.quickTemplates;
  VietnameseQuickParser get parser => _parser;
  BankSmsParser get bankSmsParser => _bankSmsParser;
  ReceiptOcrParser get receiptParser => _receiptParser;
  KovaNativeService get nativeService => _nativeService;
  CloudSyncService get cloudSync => _cloudSync;
  SyncConfig get syncConfig => _cloudSync.config;
  CloudSyncStatus get syncStatus => _cloudSync.status;
  bool get isCloudSyncSupported => _cloudSync.isPlatformSupported;

  Future<void> initialize() async {
    _vault = await _repository.loadVault();
    _isUsingDefaultPassword = await _repository.isUsingDefaultPassword();
    _isPrivate = _vault.settings.hideBalanceByDefault;
    _clampWalletStackIndex();

    _cloudSync.bindCallbacks(
      getLocalVault: () => _vault,
      onMergedVault: _applyRemoteSyncedVault,
      onStatusChanged: notifyListeners,
    );
    _deviceCapabilities = await _nativeService.getDeviceCapabilities();
    var cfg = await _cloudSync.loadConfig();
    if (cfg.deviceName.trim().isEmpty &&
        _deviceCapabilities.deviceName.isNotEmpty) {
      cfg = cfg.copyWith(deviceName: _deviceCapabilities.deviceName);
      await _cloudSync.saveConfig(cfg);
    }

    _isInitialized = true;
    notifyListeners();
    unawaited(syncWidgetData());
    await processAutoPayRecurringBills();

    if (cfg.enabled && cfg.isConfigured) {
      unawaited(_cloudSync.start());
    }
  }

  void _clampWalletStackIndex() {
    if (_vault.wallets.isEmpty) {
      _activeWalletStackIdx = 0;
    } else if (_activeWalletStackIdx >= _vault.wallets.length) {
      _activeWalletStackIdx = _vault.wallets.length - 1;
    }
  }

  // Category catalog helpers (built-in + custom)
  List<CategoryDescriptor> get expenseCategories => [
    for (final c in CategoryId.expenseCategories)
      CategoryDescriptor.fromBuiltIn(c),
    for (final c in _vault.customCategories.where((e) => !e.isIncome))
      CategoryDescriptor.fromCustom(c),
  ];

  List<CategoryDescriptor> get incomeCategories => [
    CategoryDescriptor.fromBuiltIn(CategoryId.income),
    for (final c in _vault.customCategories.where((e) => e.isIncome))
      CategoryDescriptor.fromCustom(c),
  ];

  List<CategoryDescriptor> get allCategories => [
    ...expenseCategories,
    ...incomeCategories,
  ];

  CategoryDescriptor categoryDescriptorForKey(String key) {
    for (final c in _vault.customCategories) {
      if (c.id == key) return CategoryDescriptor.fromCustom(c);
    }
    return CategoryDescriptor.fromBuiltIn(CategoryId.fromKey(key));
  }

  CategoryDescriptor categoryDescriptorForTx(FinanceTransaction tx) {
    if (tx.type == TransactionType.transfer) {
      return CategoryDescriptor.fromBuiltIn(CategoryId.transfer);
    }
    if (tx.customCategoryId != null) {
      for (final c in _vault.customCategories) {
        if (c.id == tx.customCategoryId) {
          return CategoryDescriptor.fromCustom(c);
        }
      }
    }
    return CategoryDescriptor.fromBuiltIn(tx.categoryId);
  }

  // Real date & month calculations
  int get daysInSelectedMonth =>
      DateTime(_selectedYear, _selectedMonth + 1, 0).day;

  int get elapsedMonthPercent {
    final now = DateTime.now();
    if (_selectedYear < now.year ||
        (_selectedYear == now.year && _selectedMonth < now.month)) {
      return 100;
    }
    if (_selectedYear > now.year ||
        (_selectedYear == now.year && _selectedMonth > now.month)) {
      return 0;
    }
    return ((now.day / daysInSelectedMonth) * 100).round().clamp(1, 100);
  }

  int get remainingDaysInMonth {
    final now = DateTime.now();
    if (_selectedYear == now.year && _selectedMonth == now.month) {
      return (daysInSelectedMonth - now.day + 1).clamp(1, 31);
    }
    return daysInSelectedMonth;
  }

  List<FinanceTransaction> transactionsForMonth(int year, int month) {
    return _vault.transactions.where((t) {
      final dt = t.createdAt;
      return dt.year == year && dt.month == month;
    }).toList();
  }

  /// Transactions strictly belonging to the selected month/year.
  List<FinanceTransaction> get monthTransactions =>
      transactionsForMonth(_selectedYear, _selectedMonth);

  /// Available cash across non-credit wallets (bank accounts, e-wallets, cash).
  int get availableCashBalance => _vault.wallets
      .where((w) => !w.isCreditCard)
      .fold<int>(0, (sum, w) => sum + w.balance);

  /// Total unpaid credit card debt across credit card wallets.
  int get totalCreditDebt => _vault.wallets
      .where((w) => w.isCreditCard)
      .fold<int>(0, (sum, w) => sum + w.creditDebt);

  /// Hero available balance (excludes credit limits so users never mistake limit for cash).
  int get totalBalance => availableCashBalance;

  int get totalIncome => monthTransactions
      .where((t) => t.type == TransactionType.income)
      .fold<int>(0, (s, t) => s + t.amount);

  int get totalExpense => monthTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold<int>(0, (s, t) => s + t.amount);

  int get netSavings => totalIncome - totalExpense;

  int get totalBudget {
    final builtIn = _vault.budgets.values.fold<int>(0, (s, v) => s + v);
    final custom = _vault.customBudgets.values.fold<int>(0, (s, v) => s + v);
    return builtIn + custom;
  }

  int get dailySafeSpend {
    if (totalBudget <= 0) return 0;
    final remain = totalBudget - totalExpense;
    return remain <= 0 ? 0 : (remain / remainingDaysInMonth).round();
  }

  int budgetForKey(String key) {
    if (_vault.customBudgets.containsKey(key)) {
      return _vault.customBudgets[key] ?? 0;
    }
    for (final c in CategoryId.values) {
      if (c.name == key) return _vault.budgets[c] ?? 0;
    }
    return 0;
  }

  int spentByCategoryKey(String key) {
    return monthTransactions
        .where((t) => t.type == TransactionType.expense && t.categoryKey == key)
        .fold<int>(0, (s, t) => s + t.amount);
  }

  int spentByCategory(CategoryId id) => spentByCategoryKey(id.name);

  List<CategoryStat> get expenseCategoryStats {
    final prev = DateTime(_selectedYear, _selectedMonth - 1, 1);
    final prevTxs = transactionsForMonth(prev.year, prev.month)
        .where((t) => t.type == TransactionType.expense)
        .toList();
    final prevByKey = <String, int>{};
    for (final tx in prevTxs) {
      prevByKey[tx.categoryKey] = (prevByKey[tx.categoryKey] ?? 0) + tx.amount;
    }

    final list = expenseCategories.map((desc) {
      final items = monthTransactions
          .where(
            (t) =>
                t.type == TransactionType.expense && t.categoryKey == desc.key,
          )
          .toList();
      final total = items.fold<int>(0, (s, t) => s + t.amount);
      return CategoryStat(
        categoryKey: desc.key,
        name: desc.name,
        colorValue: desc.colorValue,
        iconKey: desc.iconKey,
        category: desc.builtIn,
        totalAmount: total,
        count: items.length,
        prevMonthAmount: prevByKey[desc.key] ?? 0,
      );
    }).toList();
    list.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return list;
  }

  /// All transactions on [day] of the currently selected month/year.
  List<FinanceTransaction> transactionsForDay(int day) {
    return monthTransactions
        .where((t) => t.createdAt.day == day)
        .toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
  }

  /// Expense transactions belonging to [categoryKey] in the selected month.
  List<FinanceTransaction> transactionsForCategoryKey(String categoryKey) {
    return monthTransactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.categoryKey == categoryKey,
        )
        .toList()
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
  }

  /// Smart quick-entry amounts adapting to user's frequent expense habits.
  List<int> get smartQuickAmounts {
    const defaults = [30000, 50000, 100000, 200000, 500000];
    final counts = <int, int>{};
    for (final tx in _vault.transactions.take(80)) {
      if (tx.type != TransactionType.expense) continue;
      if (tx.amount >= 5000 && tx.amount <= 5000000 && tx.amount % 1000 == 0) {
        counts[tx.amount] = (counts[tx.amount] ?? 0) + 1;
      }
    }
    final ranked = counts.entries.where((e) => e.value >= 2).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (ranked.isEmpty) return defaults;
    final picked = <int>[];
    for (final e in ranked.take(3)) {
      picked.add(e.key);
    }
    for (final d in defaults) {
      if (picked.length >= 5) break;
      if (!picked.contains(d)) picked.add(d);
    }
    picked.sort();
    return picked;
  }

  /// Recurring bills & credit card payment due dates within the next 3 days.
  List<UpcomingDueItem> get upcomingDueItems {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentYm = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final items = <UpcomingDueItem>[];

    int daysUntilDayOfMonth(int dueDay) {
      final maxDayThisMonth = DateTime(now.year, now.month + 1, 0).day;
      final dThis = dueDay.clamp(1, maxDayThisMonth);
      var target = DateTime(now.year, now.month, dThis);
      if (target.isBefore(today)) {
        final maxDayNext = DateTime(now.year, now.month + 2, 0).day;
        target = DateTime(now.year, now.month + 1, dueDay.clamp(1, maxDayNext));
      }
      return target.difference(today).inDays;
    }

    for (final b in _vault.recurringBills) {
      // Skip if already paid this month
      if (b.lastPaidMs != null) {
        final paidDt = DateTime.fromMillisecondsSinceEpoch(b.lastPaidMs!);
        final paidYm =
            '${paidDt.year}-${paidDt.month.toString().padLeft(2, '0')}';
        if (paidYm == currentYm) continue;
      }
      final diff = daysUntilDayOfMonth(b.dueDay);
      if (diff <= 3) {
        final when = diff == 0
            ? 'Đến hạn hôm nay'
            : (diff == 1 ? 'Còn 1 ngày' : 'Còn $diff ngày');
        items.add(
          UpcomingDueItem(
            id: 'due_bill_${b.id}',
            title: b.name,
            subtitle: '$when · ${b.walletBadge}',
            amount: b.amount,
            daysUntilDue: diff,
            brandLogo: b.brandLogo,
            colorValue: b.gradientColors.first,
            isCreditCard: false,
            billId: b.id,
          ),
        );
      }
    }

    for (final w in _vault.wallets) {
      if (!w.isCreditCard || w.paymentDueDay == null || w.creditDebt <= 0) {
        continue;
      }
      final diff = daysUntilDayOfMonth(w.paymentDueDay!);
      if (diff <= 3) {
        final when = diff == 0
            ? 'Hạn TT hôm nay'
            : (diff == 1 ? 'Hạn TT ngày mai' : 'Còn $diff ngày');
        items.add(
          UpcomingDueItem(
            id: 'due_cc_${w.id}',
            title: 'Trả thẻ ${w.name}',
            subtitle: '$when · Ngày ${w.paymentDueDay}',
            amount: w.creditDebt,
            daysUntilDue: diff,
            brandLogo: 'card',
            colorValue: w.colorValue,
            isCreditCard: true,
            creditWalletId: w.id,
          ),
        );
      }
    }

    items.sort((a, b) => a.daysUntilDue.compareTo(b.daysUntilDue));
    return items;
  }

  /// Categories at >= 80% of their configured monthly budget.
  List<BudgetAlertItem> get budgetAlerts {
    final alerts = <BudgetAlertItem>[];
    for (final desc in expenseCategories) {
      final limit = budgetForKey(desc.key);
      if (limit <= 0) continue;
      final spent = spentByCategoryKey(desc.key);
      if (spent * 100 >= limit * 80) {
        alerts.add(
          BudgetAlertItem(
            categoryKey: desc.key,
            categoryName: desc.name,
            colorValue: desc.colorValue,
            spent: spent,
            limit: limit,
          ),
        );
      }
    }
    alerts.sort((a, b) => b.percent.compareTo(a.percent));
    return alerts;
  }

  /// Previous month comparison for Stats & Monthly Recap.
  int get previousMonthExpense {
    final prev = DateTime(_selectedYear, _selectedMonth - 1, 1);
    return transactionsForMonth(prev.year, prev.month)
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amount);
  }

  int? get expenseDeltaVsPrevMonthPercent {
    final prev = previousMonthExpense;
    if (prev <= 0) return null;
    return (((totalExpense - prev) / prev) * 100).round();
  }

  /// 6-month Income vs Expense grouped bar series ending on selected month.
  List<MonthlySummaryPoint> get lastSixMonthsSummary {
    final result = <MonthlySummaryPoint>[];
    for (var i = 5; i >= 0; i--) {
      final dt = DateTime(_selectedYear, _selectedMonth - i, 1);
      final txs = transactionsForMonth(dt.year, dt.month);
      final inc = txs
          .where((t) => t.type == TransactionType.income)
          .fold<int>(0, (s, t) => s + t.amount);
      final exp = txs
          .where((t) => t.type == TransactionType.expense)
          .fold<int>(0, (s, t) => s + t.amount);
      result.add(
        MonthlySummaryPoint(
          year: dt.year,
          month: dt.month,
          income: inc,
          expense: exp,
        ),
      );
    }
    return result;
  }

  /// Spotify-Wrapped style Monthly Recap metrics for selected month.
  MonthlyRecapData get monthlyRecap {
    final txs = monthTransactions;
    final expenses = txs
        .where((t) => t.type == TransactionType.expense)
        .toList();
    final inc = totalIncome;
    final exp = totalExpense;
    final net = inc - exp;
    final savingsRate = inc <= 0 ? 0 : ((net / inc) * 100).round();

    final nonZeroCats = expenseCategoryStats
        .where((c) => c.totalAmount > 0)
        .toList();
    final topCat = nonZeroCats.firstOrNull;

    // Top merchant by total spend
    final merchantTotals = <String, int>{};
    final merchantCounts = <String, int>{};
    for (final tx in expenses) {
      final key = tx.title.trim();
      merchantTotals[key] = (merchantTotals[key] ?? 0) + tx.amount;
      merchantCounts[key] = (merchantCounts[key] ?? 0) + 1;
    }
    String? topMerchant;
    var topMerchantAmt = 0;
    var topMerchantCnt = 0;
    for (final entry in merchantTotals.entries) {
      if (entry.value > topMerchantAmt) {
        topMerchant = entry.key;
        topMerchantAmt = entry.value;
        topMerchantCnt = merchantCounts[entry.key] ?? 1;
      }
    }

    // Daily spend metrics & streak within daily budget
    final daily = calendarDailySpendVnd;
    final now = DateTime.now();
    final effectiveDays =
        (_selectedYear == now.year && _selectedMonth == now.month)
        ? now.day.clamp(1, daily.length)
        : daily.length;
    int? highestDay;
    var highestDayAmt = 0;
    var noSpendDays = 0;
    final dailyTarget = totalBudget > 0
        ? (totalBudget / math.max(1, daily.length)).round()
        : 0;
    var curStreak = 0;
    var bestStreak = 0;

    for (var i = 0; i < effectiveDays; i++) {
      final spent = daily[i];
      if (spent > highestDayAmt) {
        highestDayAmt = spent;
        highestDay = i + 1;
      }
      if (spent == 0) noSpendDays++;
      if (dailyTarget > 0) {
        if (spent <= dailyTarget) {
          curStreak++;
          if (curStreak > bestStreak) bestStreak = curStreak;
        } else {
          curStreak = 0;
        }
      } else if (spent == 0) {
        curStreak++;
        if (curStreak > bestStreak) bestStreak = curStreak;
      } else {
        curStreak = 0;
      }
    }

    final totalSavedGoals = _vault.goals.fold<int>(
      0,
      (s, g) => s + g.currentAmount,
    );

    return MonthlyRecapData(
      year: _selectedYear,
      month: _selectedMonth,
      totalIncome: inc,
      totalExpense: exp,
      netSavings: net,
      savingsRatePercent: savingsRate,
      transactionCount: txs.length,
      topCategoryName: topCat?.name,
      topCategoryAmount: topCat?.totalAmount ?? 0,
      topCategoryColorValue: topCat?.colorValue ?? 0xFF10B981,
      topMerchantName: topMerchant,
      topMerchantAmount: topMerchantAmt,
      topMerchantCount: topMerchantCnt,
      highestSpendDay: highestDay,
      highestSpendDayAmount: highestDayAmt,
      noSpendDays: noSpendDays,
      withinDailyBudgetStreak: bestStreak,
      expenseDeltaPercent: expenseDeltaVsPrevMonthPercent,
      totalSavedInGoals: totalSavedGoals,
      activeGoalCount: _vault.goals.length,
    );
  }

  /// Dynamically computed per-day spend (in VND) for the selected month calendar.
  List<int> get calendarDailySpendVnd {
    final days = daysInSelectedMonth;
    final buckets = List<int>.filled(days, 0);
    for (final tx in monthTransactions) {
      if (tx.type != TransactionType.expense) continue;
      final d = tx.createdAt.day;
      if (d >= 1 && d <= days) {
        buckets[d - 1] += tx.amount;
      }
    }
    return buckets;
  }

  /// Titles of transactions on a specific day of the selected month.
  String calendarSummaryForDay(int day) {
    final items = monthTransactions
        .where((t) => t.type == TransactionType.expense && t.createdAt.day == day)
        .map((t) => t.title)
        .take(3)
        .toList();
    if (items.isEmpty) return 'Không có khoản chi ngày này';
    return items.join(', ');
  }

  /// Dynamically computed 8-point area curve across the selected month.
  List<DailySpendPoint> get dailyCurve {
    final days = daysInSelectedMonth;
    final daily = List<int>.filled(days, 0);
    for (final tx in monthTransactions) {
      if (tx.type == TransactionType.transfer) continue;
      final d = tx.createdAt.day;
      if (d < 1 || d > days) continue;
      switch (_statsSegment) {
        case StatsSegment.expense:
          if (tx.type == TransactionType.expense) daily[d - 1] += tx.amount;
        case StatsSegment.income:
          if (tx.type == TransactionType.income) daily[d - 1] += tx.amount;
        case StatsSegment.net:
          daily[d - 1] +=
              tx.type == TransactionType.income ? tx.amount : -tx.amount;
      }
    }

    const bucketCount = 8;
    final points = <DailySpendPoint>[];
    for (var i = 0; i < bucketCount; i++) {
      final startDay = ((i * days) / bucketCount).floor() + 1;
      final endDay = (((i + 1) * days) / bucketCount).floor().clamp(
        startDay,
        days,
      );
      var sum = 0;
      for (var d = startDay; d <= endDay; d++) {
        sum += daily[d - 1];
      }
      points.add(
        DailySpendPoint(
          dayLabel: endDay.toString().padLeft(2, '0'),
          amount: sum < 0 ? 0 : sum,
        ),
      );
    }
    return points;
  }

  /// Filtered transactions supporting search query + multi-condition filter.
  List<FinanceTransaction> get filteredTransactions {
    final q = _searchQuery.trim().toLowerCase();
    final hasCustomRange =
        _filter.startDate != null || _filter.endDate != null;
    final base = hasCustomRange ? _vault.transactions : monthTransactions;

    return base.where((t) {
      if (_walletFilterId != null &&
          t.walletId != _walletFilterId &&
          t.toWalletId != _walletFilterId) {
        return false;
      }
      if (_filter.types.isNotEmpty && !_filter.types.contains(t.type)) {
        return false;
      }
      if (_filter.walletIds.isNotEmpty &&
          !_filter.walletIds.contains(t.walletId) &&
          (t.toWalletId == null ||
              !_filter.walletIds.contains(t.toWalletId))) {
        return false;
      }
      if (_filter.categoryKeys.isNotEmpty &&
          !_filter.categoryKeys.contains(t.categoryKey)) {
        return false;
      }
      if (_filter.minAmount != null && t.amount < _filter.minAmount!) {
        return false;
      }
      if (_filter.maxAmount != null && t.amount > _filter.maxAmount!) {
        return false;
      }
      if (_filter.startDate != null) {
        final start = DateTime(
          _filter.startDate!.year,
          _filter.startDate!.month,
          _filter.startDate!.day,
        );
        if (t.createdAt.isBefore(start)) return false;
      }
      if (_filter.endDate != null) {
        final endExclusive = DateTime(
          _filter.endDate!.year,
          _filter.endDate!.month,
          _filter.endDate!.day + 1,
        );
        if (!t.createdAt.isBefore(endExclusive)) return false;
      }
      if (q.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(q);
        final catName = categoryDescriptorForTx(t).name.toLowerCase();
        final matchCat = catName.contains(q);
        final walletName = walletById(t.walletId)?.name.toLowerCase() ?? '';
        final toWalletName = t.toWalletId == null
            ? ''
            : (walletById(t.toWalletId!)?.name.toLowerCase() ?? '');
        return matchTitle ||
            matchCat ||
            walletName.contains(q) ||
            toWalletName.contains(q);
      }
      return true;
    }).toList();
  }

  int get filteredExpenseTotal => filteredTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold<int>(0, (s, t) => s + t.amount);

  int get filteredIncomeTotal => filteredTransactions
      .where((t) => t.type == TransactionType.income)
      .fold<int>(0, (s, t) => s + t.amount);

  // Debts summaries
  int get totalOwedToMe => _vault.debts
      .where((d) => !d.isSettled && d.direction == DebtDirection.lend)
      .fold<int>(0, (s, d) => s + d.remainingAmount);

  int get totalIOwe => _vault.debts
      .where((d) => !d.isSettled && d.direction == DebtDirection.borrow)
      .fold<int>(0, (s, d) => s + d.remainingAmount);

  WalletAccount? walletById(String id) {
    for (final w in _vault.wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  // Auth commands
  Future<bool> verifyPassword(String password) =>
      _repository.verifyPassword(password);

  Future<BiometricAuthStatus> authenticateWithFaceId() =>
      _repository.authenticateWithFaceId();

  void unlockVault() {
    if (!_isLocked) return;
    _isLocked = false;
    notifyListeners();
  }

  void lockVault({bool replaySplash = true}) {
    _isLocked = true;
    if (replaySplash) {
      _splashReplayToken++;
    }
    notifyListeners();
  }

  Future<void> changePassword(String newPassword) async {
    await _repository.changePassword(newPassword);
    _isUsingDefaultPassword = await _repository.isUsingDefaultPassword();
    notifyListeners();
    showToast('Đã cập nhật mật khẩu két bảo mật');
  }

  // Navigation & Month controls
  void setActiveTab(int index) {
    if (_activeTab == index) return;
    _activeTab = index;
    notifyListeners();
  }

  void setSelectedMonth(int year, int month) {
    _selectedYear = year;
    _selectedMonth = month;
    _activePulseCategoryKey = null;
    _scrubIndex = null;
    _activeCalDay = _activeCalDay.clamp(1, daysInSelectedMonth);
    notifyListeners();
  }

  void stepMonth(int delta) {
    final next = DateTime(_selectedYear, _selectedMonth + delta, 1);
    setSelectedMonth(next.year, next.month);
  }

  void togglePrivate() {
    _isPrivate = !_isPrivate;
    notifyListeners();
  }

  void toggleSearch() {
    _searchOpen = !_searchOpen;
    if (!_searchOpen) {
      _searchQuery = '';
      _filter = TransactionFilter.empty;
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setTransactionFilter(TransactionFilter next) {
    _filter = next;
    notifyListeners();
  }

  void clearTransactionFilter() {
    _filter = TransactionFilter.empty;
    notifyListeners();
  }

  void toggleWalletFilter(String? walletId) {
    _walletFilterId = _walletFilterId == walletId ? null : walletId;
    notifyListeners();
  }

  void filterHomeByWallet(String walletId) {
    _walletFilterId = walletId;
    _activeTab = 0;
    notifyListeners();
  }

  void togglePulseCategoryByKey(String key) {
    _activePulseCategoryKey = _activePulseCategoryKey == key ? null : key;
    notifyListeners();
  }

  void togglePulseCategory(CategoryId id) => togglePulseCategoryByKey(id.name);

  void selectWalletStackIndex(int index) {
    if (_activeWalletStackIdx == index) return;
    _activeWalletStackIdx = index;
    _shimmerWalletIdx = index;
    notifyListeners();
    _shimmerWalletTimer?.cancel();
    _shimmerWalletTimer = Timer(const Duration(milliseconds: 820), () {
      if (_disposed) return;
      if (_shimmerWalletIdx == index) {
        _shimmerWalletIdx = null;
        notifyListeners();
      }
    });
  }

  void setStatsSegment(StatsSegment segment) {
    if (_statsSegment == segment) return;
    _statsSegment = segment;
    _scrubIndex = null;
    notifyListeners();
  }

  void setScrubIndex(int? index) {
    if (_scrubIndex == index) return;
    _scrubIndex = index;
    notifyListeners();
  }

  void setActiveCalDay(int day) {
    if (_activeCalDay == day) return;
    _activeCalDay = day;
    notifyListeners();
  }

  void toggleEditBudgets() {
    _editingBudgets = !_editingBudgets;
    notifyListeners();
  }

  Future<void> _commit(
    VaultSnapshot next, {
    bool syncReminders = false,
    String? recordDeletedId,
    String? removeDeletedId,
    bool pushToCloud = true,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var nextDeleted = next.deletedIds;
    if (recordDeletedId != null) {
      nextDeleted = Map<String, int>.from(nextDeleted)
        ..[recordDeletedId] = nowMs;
    }
    if (removeDeletedId != null && nextDeleted.containsKey(removeDeletedId)) {
      nextDeleted = Map<String, int>.from(nextDeleted)..remove(removeDeletedId);
    }
    final stamped = next.copyWith(
      updatedAtMs: nowMs,
      deletedIds: nextDeleted,
    );
    _vault = stamped;
    _clampWalletStackIndex();
    notifyListeners();
    await _repository.saveVault(stamped);
    unawaited(syncWidgetData());
    if (syncReminders) {
      unawaited(syncNativeNotifications());
    }
    if (pushToCloud) {
      _cloudSync.scheduleUpload(stamped);
    }
  }

  Future<void> _applyRemoteSyncedVault(
    VaultSnapshot merged,
    bool fromRemote,
  ) async {
    _vault = merged;
    _clampWalletStackIndex();
    notifyListeners();
    await _repository.saveVault(merged);
    unawaited(syncWidgetData());
    unawaited(syncNativeNotifications());
    if (fromRemote && !_isLocked) {
      showToast('Đã đồng bộ dữ liệu mới từ thiết bị khác');
    }
  }

  // MARK: - E2EE Realtime Cloud Sync Controls

  String generateRandomSyncKey() =>
      _repository.cryptoService.generateRandomSyncKey();

  String encodeSyncPairingCode() {
    final cfg = _cloudSync.config;
    return _repository.cryptoService.encodeSyncPairingCode(
      databaseUrl: cfg.normalizedDatabaseUrl,
      syncKey: cfg.syncKey,
    );
  }

  Future<bool> configureAndStartCloudSync({
    required String databaseUrl,
    required String syncKey,
    required bool enabled,
    String? deviceName,
  }) async {
    final next = _cloudSync.config.copyWith(
      databaseUrl: databaseUrl.trim(),
      syncKey: syncKey.trim(),
      enabled: enabled,
      deviceName: deviceName != null && deviceName.trim().isNotEmpty
          ? deviceName.trim()
          : (_cloudSync.config.deviceName.isNotEmpty
                ? _cloudSync.config.deviceName
                : _deviceCapabilities.deviceName),
    );
    await _cloudSync.saveConfig(next);
    if (!enabled || !next.isConfigured) {
      await _cloudSync.stop();
      notifyListeners();
      if (!enabled) showToast('Đã tắt đồng bộ đám mây');
      return true;
    }
    await _cloudSync.start();
    final ok = _cloudSync.status.state == CloudSyncState.connected;
    if (ok) {
      showToast('Đã kết nối đồng bộ Realtime (AES-256 E2EE)');
    }
    return ok;
  }

  Future<bool> applySyncPairingCode(String rawCode) async {
    final parsed = _repository.cryptoService.decodeSyncPairingCode(rawCode);
    return configureAndStartCloudSync(
      databaseUrl: parsed.databaseUrl,
      syncKey: parsed.syncKey,
      enabled: true,
    );
  }

  Future<bool> syncCloudNow() async {
    if (!_cloudSync.config.enabled) return false;
    final ok = await _cloudSync.syncNow();
    if (ok) {
      showToast('Đã đồng bộ mới nhất');
    }
    return ok;
  }

  /// Triggered by native iOS Pull-to-Refresh on Home.
  Future<void> refreshHome({String? clipboardText}) async {
    await processAutoPayRecurringBills();
    if (clipboardText != null && clipboardText.isNotEmpty) {
      checkClipboardTextForBankSms(clipboardText);
    }
    if (_cloudSync.config.enabled && _cloudSync.config.isConfigured) {
      if (_cloudSync.status.state != CloudSyncState.connected) {
        await _cloudSync.start();
      } else {
        await _cloudSync.syncNow();
      }
    }
  }

  Future<void> disableCloudSync() async {
    await configureAndStartCloudSync(
      databaseUrl: _cloudSync.config.databaseUrl,
      syncKey: _cloudSync.config.syncKey,
      enabled: false,
    );
  }

  Future<void> onAppResumedForSync() async {
    await processAutoPayRecurringBills();
    if (!_cloudSync.config.enabled || !_cloudSync.config.isConfigured) return;
    if (_cloudSync.status.state != CloudSyncState.connected) {
      await _cloudSync.start();
    } else {
      await _cloudSync.syncNow();
    }
  }

  // MARK: - 1-Tap Quick Templates CRUD & Instant Execution

  Future<QuickTemplate> addQuickTemplate({
    required String title,
    required int amount,
    required TransactionType type,
    required CategoryId categoryId,
    String? customCategoryId,
    String? walletId,
  }) async {
    final cleanTitle = title.trim();
    final catDesc = customCategoryId != null
        ? categoryDescriptorForKey(customCategoryId)
        : CategoryDescriptor.fromBuiltIn(categoryId);
    final brand = customCategoryId != null
        ? DetectedBrand(
            logoKey: catDesc.iconKey,
            colorValue: catDesc.colorValue,
          )
        : _parser.detectBrand(cleanTitle, categoryId);

    final created = QuickTemplate(
      id: _nextId('tpl'),
      title: cleanTitle.isEmpty ? catDesc.name : cleanTitle,
      amount: amount,
      type: type == TransactionType.income
          ? TransactionType.income
          : TransactionType.expense,
      categoryId: categoryId,
      customCategoryId: customCategoryId,
      walletId: walletId,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
    );
    await _commit(
      _vault.copyWith(quickTemplates: [..._vault.quickTemplates, created]),
    );
    showToast('Đã ghim mẫu "${created.title}"');
    return created;
  }

  Future<void> deleteQuickTemplate(String templateId) async {
    final next = _vault.quickTemplates
        .where((t) => t.id != templateId)
        .toList();
    await _commit(
      _vault.copyWith(quickTemplates: next),
      recordDeletedId: templateId,
    );
    showToast('Đã xóa mẫu ghi nhanh');
  }

  /// Logs a pinned template in 1 tap (0.5s) with instant 4-second Undo toast!
  Future<void> executeQuickTemplate(String templateId) async {
    final tpl = _vault.quickTemplates
        .where((t) => t.id == templateId)
        .firstOrNull;
    if (tpl == null) return;

    var targetWalletId = tpl.walletId;
    if (targetWalletId == null || walletById(targetWalletId) == null) {
      if (_vault.wallets.isNotEmpty) {
        targetWalletId = _vault.wallets.first.id;
      } else {
        final created = await addWallet(
          name: 'Tiền mặt',
          label: 'Ví cá nhân',
          initialBalance: 0,
          network: CardNetwork.ewallet,
          colorValue: 0xFFD97706,
          gradientColors: const [0xFFD97706, 0xFF92400E],
        );
        targetWalletId = created.id;
      }
    }

    await addTransaction(
      amount: tpl.amount,
      type: tpl.type,
      categoryId: tpl.categoryId,
      customCategoryId: tpl.customCategoryId,
      walletId: targetWalletId,
      title: tpl.title,
      switchToHome: false,
    );

    final createdTxId = _lastNewTxId;
    if (createdTxId != null) {
      showToast(
        'Đã ghi nhanh ${tpl.title} · ${VnFormat.shortVnd(tpl.amount)}',
        onUndo: () => deleteTransactionWithUndo(createdTxId),
      );
    }
  }

  // MARK: - Wallet Real-Balance Reconciliation

  Future<void> reconcileWalletBalance({
    required String walletId,
    required int actualBalance,
    bool createAdjustmentTransaction = true,
  }) async {
    final wallet = walletById(walletId);
    if (wallet == null) return;
    final diff = actualBalance - wallet.balance;
    if (diff == 0) {
      showToast('Số dư ${wallet.name} đã khớp 100%!');
      return;
    }

    if (createAdjustmentTransaction) {
      await addTransaction(
        amount: diff.abs(),
        type: diff > 0 ? TransactionType.income : TransactionType.expense,
        categoryId: diff > 0 ? CategoryId.income : CategoryId.other,
        walletId: walletId,
        title: 'Điều chỉnh số dư · ${wallet.name}',
        switchToHome: false,
      );
      showToast(
        'Đã đối soát ${wallet.name} (${diff > 0 ? '+' : '−'}${VnFormat.shortVnd(diff.abs())})',
      );
      return;
    }

    final nextWallets = _vault.wallets
        .map((w) => w.id == walletId ? w.copyWith(balance: actualBalance) : w)
        .toList();
    await _commit(_vault.copyWith(wallets: nextWallets));
    showToast('Đã cập nhật số dư thực tế cho ${wallet.name}');
  }

  // MARK: - Batch Bank SMS Import

  Future<int> logBatchBankSms(List<DetectedBankSms> items) async {
    if (items.isEmpty) return 0;
    var wallets = [..._vault.wallets];
    final addedTxs = <FinanceTransaction>[];
    final now = DateTime.now();

    for (var i = 0; i < items.length; i++) {
      final sms = items[i];
      var walletId = sms.matchedWalletId;
      if (walletId == null || !wallets.any((w) => w.id == walletId)) {
        if (wallets.isNotEmpty) {
          walletId = wallets.first.id;
        } else {
          final created = WalletAccount(
            id: _nextId('w'),
            name: sms.bankName,
            label: 'Tài khoản ngân hàng',
            cardNumber: '•••• ${(1000 + wallets.length * 137) % 9000}',
            balance: 0,
            badge: sms.bankName.length >= 3
                ? sms.bankName.substring(0, 3).toUpperCase()
                : sms.bankName.toUpperCase(),
            network: CardNetwork.visa,
            hasChip: true,
            colorValue: sms.brandColorValue,
            gradientColors: [sms.brandColorValue, 0xFF0F172A],
          );
          wallets.add(created);
          walletId = created.id;
        }
      }

      final txDate = now.subtract(Duration(seconds: i));
      final tx = FinanceTransaction(
        id: _nextId('tx'),
        title: sms.title,
        brandLogo: sms.brandLogo,
        brandColorValue: sms.brandColorValue,
        amount: sms.amount,
        type: sms.type,
        categoryId: sms.categoryId,
        walletId: walletId,
        dayLabel: _formatDayLabel(txDate),
        timeLabel: _formatTimeLabel(txDate),
        createdAtMs: txDate.millisecondsSinceEpoch,
      );
      wallets = _applyTxWalletDelta(wallets, tx, multiplier: 1);
      addedTxs.add(tx);
    }

    final nextTxs = [...addedTxs, ..._vault.transactions]
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    await _commit(_vault.copyWith(wallets: wallets, transactions: nextTxs));
    showToast('Đã ghi ${addedTxs.length} giao dịch từ tin nhắn ngân hàng');
    return addedTxs.length;
  }

  String _formatDayLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hôm nay';
    if (diff == 1) return 'Hôm qua';
    return '${dt.day} Th${dt.month}';
  }

  String _formatTimeLabel(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  List<WalletAccount> _applyTxWalletDelta(
    List<WalletAccount> wallets,
    FinanceTransaction tx, {
    required int multiplier, // +1 to apply, -1 to reverse
  }) {
    if (tx.type == TransactionType.transfer) {
      return wallets.map((w) {
        if (w.id == tx.walletId) {
          return w.copyWith(balance: w.balance - tx.amount * multiplier);
        }
        if (tx.toWalletId != null && w.id == tx.toWalletId) {
          return w.copyWith(balance: w.balance + tx.amount * multiplier);
        }
        return w;
      }).toList();
    }
    final signed = tx.type == TransactionType.income ? tx.amount : -tx.amount;
    return wallets
        .map(
          (w) => w.id == tx.walletId
              ? w.copyWith(balance: w.balance + signed * multiplier)
              : w,
        )
        .toList();
  }

  // Transaction CRUD
  Future<void> addTransaction({
    required int amount,
    required TransactionType type,
    required CategoryId categoryId,
    required String walletId,
    required String title,
    String? customCategoryId,
    DateTime? createdAt,
    String? receiptImagePath,
    bool switchToHome = true,
  }) async {
    if (amount <= 0) return;
    final catDesc = customCategoryId != null
        ? categoryDescriptorForKey(customCategoryId)
        : CategoryDescriptor.fromBuiltIn(categoryId);
    final cleanTitle = title.trim().isEmpty ? catDesc.name : title.trim();
    final brand = customCategoryId != null
        ? DetectedBrand(
            logoKey: catDesc.iconKey,
            colorValue: catDesc.colorValue,
          )
        : _parser.detectBrand(cleanTitle, categoryId);

    final now = DateTime.now();
    final txDate = createdAt ??
        ((now.year == _selectedYear && now.month == _selectedMonth)
            ? now
            : DateTime(
                _selectedYear,
                _selectedMonth,
                now.day.clamp(1, daysInSelectedMonth),
                now.hour,
                now.minute,
              ));

    final catKey = customCategoryId ?? categoryId.name;
    final prevSpent = type == TransactionType.expense
        ? spentByCategoryKey(catKey)
        : 0;
    final catLimit = type == TransactionType.expense ? budgetForKey(catKey) : 0;

    final newId = _nextId('tx');
    final newTx = FinanceTransaction(
      id: newId,
      title: cleanTitle,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      amount: amount,
      type: type,
      categoryId: categoryId,
      customCategoryId: customCategoryId,
      walletId: walletId,
      dayLabel: _formatDayLabel(txDate),
      timeLabel: _formatTimeLabel(txDate),
      createdAtMs: txDate.millisecondsSinceEpoch,
      receiptImagePath: receiptImagePath,
    );

    final nextWallets = _applyTxWalletDelta(
      _vault.wallets,
      newTx,
      multiplier: 1,
    );
    final nextTxs = [newTx, ..._vault.transactions]
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    _lastNewTxId = newId;
    if (switchToHome) {
      _activeTab = 0;
    }
    await _commit(_vault.copyWith(wallets: nextWallets, transactions: nextTxs));

    // Check 80% / 100% budget warning on new expense
    if (type == TransactionType.expense && catLimit > 0) {
      final newSpent = prevSpent + amount;
      final prevPct = (prevSpent * 100) ~/ catLimit;
      final newPct = (newSpent * 100) ~/ catLimit;
      if (newPct >= 100 && prevPct < 100) {
        showToast('Cảnh báo: ${catDesc.name} đã vượt 100% hạn mức tháng!');
      } else if (newPct >= 80 && prevPct < 80) {
        showToast('Lưu ý: ${catDesc.name} đã dùng $newPct% hạn mức tháng');
      } else {
        showToast('Đã ghi $cleanTitle · ${VnFormat.shortVnd(amount)}');
      }
    } else {
      showToast('Đã ghi $cleanTitle · ${VnFormat.shortVnd(amount)}');
    }

    _newTxHighlightTimer?.cancel();
    _newTxHighlightTimer = Timer(const Duration(milliseconds: 1100), () {
      if (_disposed) return;
      if (_lastNewTxId == newId) {
        _lastNewTxId = null;
        notifyListeners();
      }
    });
  }

  /// Full transaction update (title, amount, type, category, wallet, date/time, receipt)
  /// with exact wallet balance reconciliation!
  Future<void> updateTransaction({
    required String txId,
    required String title,
    required int amount,
    required TransactionType type,
    required CategoryId categoryId,
    String? customCategoryId,
    required String walletId,
    String? toWalletId,
    required DateTime createdAt,
    String? receiptImagePath,
    bool clearReceipt = false,
  }) async {
    if (amount <= 0) return;
    final idx = _vault.transactions.indexWhere((t) => t.id == txId);
    if (idx < 0) return;
    final oldTx = _vault.transactions[idx];

    final catDesc = type == TransactionType.transfer
        ? CategoryDescriptor.fromBuiltIn(CategoryId.transfer)
        : (customCategoryId != null
            ? categoryDescriptorForKey(customCategoryId)
            : CategoryDescriptor.fromBuiltIn(categoryId));
    final cleanTitle = title.trim().isEmpty ? catDesc.name : title.trim();
    final brand = type == TransactionType.transfer
        ? const DetectedBrand(logoKey: 'transfer', colorValue: 0xFF0EA5E9)
        : (customCategoryId != null
            ? DetectedBrand(
                logoKey: catDesc.iconKey,
                colorValue: catDesc.colorValue,
              )
            : _parser.detectBrand(cleanTitle, categoryId));

    final updated = oldTx.copyWith(
      title: cleanTitle,
      amount: amount,
      type: type,
      categoryId: type == TransactionType.transfer
          ? CategoryId.transfer
          : categoryId,
      customCategoryId: customCategoryId,
      clearCustomCategoryId:
          customCategoryId == null || type == TransactionType.transfer,
      walletId: walletId,
      toWalletId: type == TransactionType.transfer ? toWalletId : null,
      clearToWalletId: type != TransactionType.transfer,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      dayLabel: _formatDayLabel(createdAt),
      timeLabel: _formatTimeLabel(createdAt),
      createdAtMs: createdAt.millisecondsSinceEpoch,
      receiptImagePath: receiptImagePath,
      clearReceiptImagePath: clearReceipt,
    );

    // Reverse old transaction's effect, then apply updated transaction's effect
    final revertedWallets = _applyTxWalletDelta(
      _vault.wallets,
      oldTx,
      multiplier: -1,
    );
    final reconciledWallets = _applyTxWalletDelta(
      revertedWallets,
      updated,
      multiplier: 1,
    );

    final nextTxs = [..._vault.transactions];
    nextTxs[idx] = updated;
    nextTxs.sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    await _commit(
      _vault.copyWith(wallets: reconciledWallets, transactions: nextTxs),
    );
    showToast('Đã cập nhật giao dịch');
  }

  Future<void> updateTransactionTitle(String txId, String newTitle) async {
    final existing = _vault.transactions.where((t) => t.id == txId).firstOrNull;
    if (existing == null || newTitle.trim().isEmpty) return;
    await updateTransaction(
      txId: txId,
      title: newTitle,
      amount: existing.amount,
      type: existing.type,
      categoryId: existing.categoryId,
      customCategoryId: existing.customCategoryId,
      walletId: existing.walletId,
      toWalletId: existing.toWalletId,
      createdAt: existing.createdAt,
      receiptImagePath: existing.receiptImagePath,
    );
  }

  Future<void> duplicateTransaction(String txId) async {
    final source = _vault.transactions.where((t) => t.id == txId).firstOrNull;
    if (source == null) return;
    if (source.type == TransactionType.transfer && source.toWalletId != null) {
      await transferBetweenWallets(
        fromWalletId: source.walletId,
        toWalletId: source.toWalletId!,
        amount: source.amount,
        note: source.title,
      );
      return;
    }
    await addTransaction(
      amount: source.amount,
      type: source.type,
      categoryId: source.categoryId,
      customCategoryId: source.customCategoryId,
      walletId: source.walletId,
      title: source.title,
    );
  }

  Future<void> deleteTransactionWithUndo(String txId) async {
    final index = _vault.transactions.indexWhere((t) => t.id == txId);
    if (index < 0) return;
    final removed = _vault.transactions[index];
    final nextWallets = _applyTxWalletDelta(
      _vault.wallets,
      removed,
      multiplier: -1,
    );
    final nextTxs = [..._vault.transactions]..removeAt(index);

    await _commit(
      _vault.copyWith(wallets: nextWallets, transactions: nextTxs),
      recordDeletedId: txId,
    );

    showToast(
      'Đã xóa giao dịch',
      onUndo: () async {
        final restoredWallets = _applyTxWalletDelta(
          _vault.wallets,
          removed,
          multiplier: 1,
        );
        final restoredTxs = [..._vault.transactions];
        final insertAt = index.clamp(0, restoredTxs.length);
        restoredTxs.insert(insertAt, removed);
        _lastNewTxId = removed.id;
        await _commit(
          _vault.copyWith(wallets: restoredWallets, transactions: restoredTxs),
          removeDeletedId: removed.id,
        );
        _newTxHighlightTimer?.cancel();
        _newTxHighlightTimer = Timer(const Duration(milliseconds: 1000), () {
          if (_disposed) return;
          if (_lastNewTxId == removed.id) {
            _lastNewTxId = null;
            notifyListeners();
          }
        });
      },
    );
  }

  // Wallet CRUD & transfers (with full Transfer history logging!)
  Future<void> transferBetweenWallets({
    required String fromWalletId,
    required String toWalletId,
    required int amount,
    String? note,
    DateTime? createdAt,
  }) async {
    if (amount <= 0 || fromWalletId == toWalletId) return;
    final fromW = walletById(fromWalletId);
    final toW = walletById(toWalletId);
    if (fromW == null || toW == null) return;

    final txDate = createdAt ?? DateTime.now();
    final title = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : (toW.isCreditCard
            ? 'Trả nợ thẻ ${toW.name}'
            : '${fromW.name} → ${toW.name}');

    final transferTx = FinanceTransaction(
      id: _nextId('tr'),
      title: title,
      brandLogo: 'transfer',
      brandColorValue: 0xFF0EA5E9,
      amount: amount,
      type: TransactionType.transfer,
      categoryId: CategoryId.transfer,
      walletId: fromWalletId,
      toWalletId: toWalletId,
      dayLabel: _formatDayLabel(txDate),
      timeLabel: _formatTimeLabel(txDate),
      createdAtMs: txDate.millisecondsSinceEpoch,
    );

    final nextWallets = _applyTxWalletDelta(
      _vault.wallets,
      transferTx,
      multiplier: 1,
    );
    final nextTxs = [transferTx, ..._vault.transactions]
      ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    _lastNewTxId = transferTx.id;
    await _commit(_vault.copyWith(wallets: nextWallets, transactions: nextTxs));
    showToast(
      'Đã chuyển ${VnFormat.shortVnd(amount)} từ ${fromW.name} → ${toW.name}',
    );
  }

  Future<WalletAccount> addWallet({
    required String name,
    required String label,
    required int initialBalance,
    required CardNetwork network,
    required int colorValue,
    required List<int> gradientColors,
    int? creditLimit,
    int? statementDay,
    int? paymentDueDay,
  }) async {
    final id = _nextId('w');
    final cleanName = name.trim();
    final badge = cleanName.length >= 3
        ? cleanName.substring(0, 3).toUpperCase()
        : cleanName.toUpperCase();
    final isCredit = creditLimit != null && creditLimit > 0;
    final created = WalletAccount(
      id: id,
      name: cleanName,
      label: label.trim().isEmpty
          ? (isCredit ? 'Thẻ tín dụng' : 'Tài khoản')
          : label.trim(),
      cardNumber: '•••• ${(1000 + (DateTime.now().millisecond * 9) % 8999)}',
      balance: initialBalance,
      badge: badge,
      network: network,
      hasChip: network != CardNetwork.ewallet,
      colorValue: colorValue,
      gradientColors: gradientColors,
      creditLimit: isCredit ? creditLimit : null,
      statementNote: isCredit
          ? (paymentDueDay != null
              ? 'Hạn TT ngày $paymentDueDay'
              : 'Hạn mức thẻ')
          : null,
      statementDay: isCredit ? statementDay : null,
      paymentDueDay: isCredit ? paymentDueDay : null,
    );
    final nextWallets = [..._vault.wallets, created];
    _activeWalletStackIdx = nextWallets.length - 1;
    await _commit(
      _vault.copyWith(wallets: nextWallets),
      syncReminders: isCredit && paymentDueDay != null,
    );
    showToast('Đã thêm ví ${created.name}');
    return created;
  }

  Future<void> updateWallet({
    required String walletId,
    required String name,
    required String label,
    required int balance,
    int? creditLimit,
    int? statementDay,
    int? paymentDueDay,
  }) async {
    final nextWallets = _vault.wallets.map((w) {
      if (w.id != walletId) return w;
      final isCredit = creditLimit != null && creditLimit > 0;
      return w.copyWith(
        name: name.trim().isEmpty ? w.name : name.trim(),
        label: label.trim().isEmpty ? w.label : label.trim(),
        balance: balance,
        creditLimit: isCredit ? creditLimit : null,
        clearCreditLimit: !isCredit,
        statementDay: isCredit ? statementDay : null,
        clearStatementDay: !isCredit || statementDay == null,
        paymentDueDay: isCredit ? paymentDueDay : null,
        clearPaymentDueDay: !isCredit || paymentDueDay == null,
        statementNote: isCredit
            ? (paymentDueDay != null
                ? 'Hạn TT ngày $paymentDueDay'
                : 'Hạn mức thẻ')
            : null,
      );
    }).toList();
    await _commit(_vault.copyWith(wallets: nextWallets), syncReminders: true);
    showToast('Đã cập nhật ví');
  }

  Future<void> deleteWallet(String walletId) async {
    final target = walletById(walletId);
    if (target == null) return;
    final nextWallets = _vault.wallets.where((w) => w.id != walletId).toList();
    if (_walletFilterId == walletId) {
      _walletFilterId = null;
    }
    await _commit(
      _vault.copyWith(wallets: nextWallets),
      syncReminders: true,
      recordDeletedId: walletId,
    );
    showToast('Đã xóa ví ${target.name}');
  }

  // Custom Categories CRUD
  Future<CustomCategory> addCustomCategory({
    required String name,
    required String iconKey,
    required int colorValue,
    bool isIncome = false,
  }) async {
    final created = CustomCategory(
      id: _nextId('cat'),
      name: name.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      isIncome: isIncome,
    );
    await _commit(
      _vault.copyWith(customCategories: [..._vault.customCategories, created]),
    );
    showToast('Đã tạo danh mục ${created.name}');
    return created;
  }

  Future<void> deleteCustomCategory(String categoryId) async {
    final nextCats = _vault.customCategories
        .where((c) => c.id != categoryId)
        .toList();
    final nextCustomBudgets = Map<String, int>.from(_vault.customBudgets)
      ..remove(categoryId);
    await _commit(
      _vault.copyWith(
        customCategories: nextCats,
        customBudgets: nextCustomBudgets,
      ),
      recordDeletedId: categoryId,
    );
    showToast('Đã xóa danh mục');
  }

  // Recurring bills CRUD + 1-tap Pay
  DateTime _computeNextDueDate(int dueDay, {DateTime? afterDate}) {
    final base = afterDate ?? DateTime.now();
    final clampedDay = dueDay.clamp(1, 28);
    var candidate = DateTime(base.year, base.month, clampedDay);
    if (!candidate.isAfter(DateTime(base.year, base.month, base.day))) {
      candidate = DateTime(base.year, base.month + 1, clampedDay);
    }
    return candidate;
  }

  Future<void> addRecurringBill({
    required String name,
    required int amount,
    required String dueDateLabel,
    required String walletBadge,
    int dueDay = 1,
    String? walletId,
    String? categoryKey,
    int remindDaysBefore = 2,
    bool autoPay = false,
  }) async {
    if (name.trim().isEmpty || amount <= 0) return;
    final brand = _parser.detectBrand(name, CategoryId.bills);
    final baseColor = brand.colorValue;
    final nextDue = _computeNextDueDate(dueDay);
    final label = dueDateLabel.trim().isNotEmpty
        ? dueDateLabel.trim()
        : '${nextDue.day.toString().padLeft(2, '0')} Th${nextDue.month}';
    final linkedWallet = walletId != null ? walletById(walletId) : null;
    final bill = RecurringBill(
      id: _nextId('r'),
      name: name.trim(),
      brandLogo: brand.logoKey,
      gradientColors: [baseColor, baseColor],
      dueDateLabel: label,
      amount: amount,
      walletBadge: linkedWallet?.name ??
          (walletBadge.trim().isEmpty ? 'Ví' : walletBadge.trim()),
      dueDay: dueDay.clamp(1, 31),
      walletId: linkedWallet?.id,
      categoryKey: categoryKey ?? CategoryId.bills.name,
      nextDueMs: nextDue.millisecondsSinceEpoch,
      remindDaysBefore: remindDaysBefore,
      autoPay: autoPay,
    );
    await _commit(
      _vault.copyWith(recurringBills: [..._vault.recurringBills, bill]),
      syncReminders: true,
    );
    showToast(
      autoPay
          ? 'Đã thêm định kỳ ${bill.name} (tự động ghi ngày ${bill.dueDay})'
          : 'Đã thêm khoản định kỳ ${bill.name}',
    );
  }

  Future<void> toggleRecurringAutoPay(String billId, bool enabled) async {
    final next = _vault.recurringBills
        .map((r) => r.id == billId ? r.copyWith(autoPay: enabled) : r)
        .toList();
    await _commit(_vault.copyWith(recurringBills: next), syncReminders: true);
    showToast(
      enabled
          ? 'Đã bật tự động ghi khoản định kỳ'
          : 'Đã tắt tự động ghi khoản định kỳ',
    );
  }

  /// Automatically posts any recurring bill with `autoPay == true` whose due day has arrived this month.
  Future<int> processAutoPayRecurringBills({DateTime? nowOverride}) async {
    final now = nowOverride ?? DateTime.now();
    final ym = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final maxDay = DateTime(now.year, now.month + 1, 0).day;
    var count = 0;

    for (final bill in [..._vault.recurringBills]) {
      if (!bill.autoPay) continue;
      if (bill.lastAutoPaidYm == ym) continue;
      if (bill.lastPaidMs != null) {
        final paidDt = DateTime.fromMillisecondsSinceEpoch(bill.lastPaidMs!);
        final paidYm =
            '${paidDt.year}-${paidDt.month.toString().padLeft(2, '0')}';
        if (paidYm == ym) continue;
      }
      final targetDay = bill.dueDay.clamp(1, maxDay);
      if (now.day < targetDay) continue;

      await payRecurringBill(bill.id, markAutoPaidYm: ym, silent: true);
      count++;
    }

    if (count > 0) {
      showToast('Đã tự động ghi $count hóa đơn định kỳ đến hạn');
    }
    return count;
  }

  Future<void> payRecurringBill(
    String billId, {
    String? overrideWalletId,
    String? markAutoPaidYm,
    bool silent = false,
  }) async {
    final bill = _vault.recurringBills.where((r) => r.id == billId).firstOrNull;
    if (bill == null) return;

    var targetWalletId =
        overrideWalletId ?? bill.walletId ?? _vault.wallets.firstOrNull?.id;
    if (targetWalletId == null || walletById(targetWalletId) == null) {
      final created = await addWallet(
        name: 'Tiền mặt',
        label: 'Ví cá nhân',
        initialBalance: 0,
        network: CardNetwork.ewallet,
        colorValue: 0xFFD97706,
        gradientColors: const [0xFFD97706, 0xFF92400E],
      );
      targetWalletId = created.id;
    }

    final isCustomCat =
        bill.categoryKey != null &&
        _vault.customCategories.any((c) => c.id == bill.categoryKey);
    final catId = isCustomCat
        ? CategoryId.bills
        : CategoryId.fromKey(bill.categoryKey ?? CategoryId.bills.name);

    // Record real expense transaction
    await addTransaction(
      amount: bill.amount,
      type: TransactionType.expense,
      categoryId: catId,
      customCategoryId: isCustomCat ? bill.categoryKey : null,
      walletId: targetWalletId,
      title: bill.name,
      switchToHome: false,
    );

    // Advance next due date to the following month
    final now = DateTime.now();
    final curDue =
        bill.nextDueDate ??
        DateTime(now.year, now.month, bill.dueDay.clamp(1, 28));
    final nextMonthDue = DateTime(
      curDue.year,
      curDue.month + 1,
      bill.dueDay.clamp(1, 28),
    );
    final nextLabel =
        '${nextMonthDue.day.toString().padLeft(2, '0')} Th${nextMonthDue.month}';
    final paidYm =
        markAutoPaidYm ??
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    final nextBills = _vault.recurringBills.map((r) {
      if (r.id != billId) return r;
      return r.copyWith(
        nextDueMs: nextMonthDue.millisecondsSinceEpoch,
        dueDateLabel: nextLabel,
        lastPaidMs: now.millisecondsSinceEpoch,
        lastAutoPaidYm: paidYm,
      );
    }).toList();

    await _commit(_vault.copyWith(recurringBills: nextBills), syncReminders: true);
    if (!silent) {
      showToast('Đã thanh toán ${bill.name} · Kỳ tiếp $nextLabel');
    }
  }

  Future<void> deleteRecurringBill(String billId) async {
    final next = _vault.recurringBills.where((r) => r.id != billId).toList();
    await _commit(
      _vault.copyWith(recurringBills: next),
      syncReminders: true,
      recordDeletedId: billId,
    );
    showToast('Đã xóa khoản định kỳ');
  }

  // Budgets CRUD (supports both built-in CategoryId and custom category keys)
  Future<void> updateCategoryBudget(CategoryId categoryId, int newLimit) async {
    await updateBudgetByKey(categoryId.name, newLimit);
  }

  Future<void> updateBudgetByKey(String key, int newLimit) async {
    final isCustom = _vault.customCategories.any((c) => c.id == key);
    if (isCustom) {
      final next = Map<String, int>.from(_vault.customBudgets)..[key] = newLimit;
      await _commit(_vault.copyWith(customBudgets: next));
      return;
    }
    final catId = CategoryId.fromKey(key);
    final nextBudgets = Map<CategoryId, int>.from(_vault.budgets)
      ..[catId] = newLimit;
    await _commit(_vault.copyWith(budgets: nextBudgets));
  }

  // Saving Goals CRUD (create, top-up, withdraw, edit, delete)
  Future<void> topUpSavingGoal(
    String goalId,
    int amount, {
    String? fromWalletId,
  }) async {
    final goal = _vault.goals.where((g) => g.id == goalId).firstOrNull;
    if (goal == null || amount <= 0) return;

    final wasDone = goal.currentAmount >= goal.targetAmount;
    final nextAmount = (goal.currentAmount + amount).clamp(
      0,
      goal.targetAmount,
    );
    final actualMoved = nextAmount - goal.currentAmount;
    if (actualMoved <= 0) {
      showToast('${goal.name} đã đạt 100% mục tiêu!');
      return;
    }

    final nextGoals = _vault.goals
        .map(
          (g) => g.id == goalId ? g.copyWith(currentAmount: nextAmount) : g,
        )
        .toList();

    final sourceId = fromWalletId ?? _vault.wallets.firstOrNull?.id;
    final nextWallets = _vault.wallets.map((w) {
      if (sourceId != null && w.id == sourceId) {
        return w.copyWith(balance: w.balance - actualMoved);
      }
      return w;
    }).toList();

    _shimmerGoalId = goalId;
    final justCompleted = !wasDone && nextAmount >= goal.targetAmount;
    if (justCompleted) {
      _confettiTick++;
    }

    await _commit(_vault.copyWith(goals: nextGoals, wallets: nextWallets));

    if (justCompleted) {
      showToast('Chúc mừng! Đã hoàn thành ${goal.name}');
    } else {
      showToast('Đã nạp +${VnFormat.shortVnd(actualMoved)} vào ${goal.name}');
    }

    _shimmerGoalTimer?.cancel();
    _shimmerGoalTimer = Timer(const Duration(milliseconds: 850), () {
      if (_disposed) return;
      if (_shimmerGoalId == goalId) {
        _shimmerGoalId = null;
        notifyListeners();
      }
    });
  }

  Future<void> withdrawFromSavingGoal(
    String goalId,
    int amount, {
    String? toWalletId,
  }) async {
    final goal = _vault.goals.where((g) => g.id == goalId).firstOrNull;
    if (goal == null || amount <= 0 || goal.currentAmount <= 0) return;

    final actualMoved = amount.clamp(0, goal.currentAmount);
    final nextAmount = goal.currentAmount - actualMoved;

    final nextGoals = _vault.goals
        .map(
          (g) => g.id == goalId ? g.copyWith(currentAmount: nextAmount) : g,
        )
        .toList();

    final destId = toWalletId ?? _vault.wallets.firstOrNull?.id;
    final nextWallets = _vault.wallets.map((w) {
      if (destId != null && w.id == destId) {
        return w.copyWith(balance: w.balance + actualMoved);
      }
      return w;
    }).toList();

    await _commit(_vault.copyWith(goals: nextGoals, wallets: nextWallets));
    showToast('Đã rút ${VnFormat.shortVnd(actualMoved)} từ ${goal.name}');
  }

  Future<void> createSavingGoal({
    required String name,
    required String subtitle,
    required int targetAmount,
    int initialAmount = 0,
    int colorValue = 0xFF10B981,
    DateTime? deadline,
  }) async {
    final created = SavingGoal(
      id: _nextId('g'),
      name: name.trim(),
      subtitle: subtitle.trim().isEmpty
          ? 'Mục tiêu tích lũy'
          : subtitle.trim(),
      currentAmount: initialAmount,
      targetAmount: targetAmount,
      colorValue: colorValue,
      deadlineMs: deadline?.millisecondsSinceEpoch,
    );
    await _commit(_vault.copyWith(goals: [..._vault.goals, created]));
    showToast('Đã tạo hũ ${created.name}');
  }

  Future<void> updateSavingGoal({
    required String goalId,
    required String name,
    required String subtitle,
    required int targetAmount,
    required int colorValue,
    DateTime? deadline,
    bool clearDeadline = false,
  }) async {
    if (name.trim().isEmpty || targetAmount <= 0) return;
    final nextGoals = _vault.goals.map((g) {
      if (g.id != goalId) return g;
      return g.copyWith(
        name: name.trim(),
        subtitle: subtitle.trim().isEmpty ? g.subtitle : subtitle.trim(),
        targetAmount: targetAmount,
        colorValue: colorValue,
        deadlineMs: deadline?.millisecondsSinceEpoch,
        clearDeadline: clearDeadline,
      );
    }).toList();
    await _commit(_vault.copyWith(goals: nextGoals));
    showToast('Đã cập nhật hũ tích lũy');
  }

  Future<void> deleteSavingGoal(String goalId) async {
    final next = _vault.goals.where((g) => g.id != goalId).toList();
    await _commit(_vault.copyWith(goals: next), recordDeletedId: goalId);
    showToast('Đã xóa hũ tích lũy');
  }

  // Debts & Loans CRUD (Sổ Vay / Cho mượn)
  Future<DebtRecord> addDebt({
    required String personName,
    required int amount,
    required DebtDirection direction,
    String? walletId,
    String note = '',
    DateTime? dueDate,
    bool adjustWalletBalance = true,
  }) async {
    final created = DebtRecord(
      id: _nextId('debt'),
      personName: personName.trim(),
      amount: amount,
      direction: direction,
      walletId: walletId,
      note: note.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      dueDateMs: dueDate?.millisecondsSinceEpoch,
    );

    var nextWallets = _vault.wallets;
    if (adjustWalletBalance && walletId != null) {
      // Lending money reduces wallet; borrowing increases wallet
      final delta = direction == DebtDirection.lend ? -amount : amount;
      nextWallets = _vault.wallets
          .map(
            (w) => w.id == walletId ? w.copyWith(balance: w.balance + delta) : w,
          )
          .toList();
    }

    await _commit(
      _vault.copyWith(
        wallets: nextWallets,
        debts: [created, ..._vault.debts],
      ),
    );
    showToast(
      direction == DebtDirection.lend
          ? 'Đã ghi cho ${created.personName} mượn ${VnFormat.shortVnd(amount)}'
          : 'Đã ghi vay ${created.personName} ${VnFormat.shortVnd(amount)}',
    );
    return created;
  }

  Future<void> recordDebtPayment(
    String debtId,
    int amount, {
    String? walletId,
    bool adjustWalletBalance = true,
  }) async {
    final debt = _vault.debts.where((d) => d.id == debtId).firstOrNull;
    if (debt == null || debt.isSettled || amount <= 0) return;

    final applied = amount.clamp(0, debt.remainingAmount);
    final nextPaid = debt.paidAmount + applied;
    final settled = nextPaid >= debt.amount;

    final nextDebts = _vault.debts.map((d) {
      if (d.id != debtId) return d;
      return d.copyWith(paidAmount: nextPaid, isSettled: settled);
    }).toList();

    var nextWallets = _vault.wallets;
    final targetWallet = walletId ?? debt.walletId ?? _vault.wallets.firstOrNull?.id;
    if (adjustWalletBalance && targetWallet != null) {
      // Getting paid back on a lend increases wallet; paying off a borrow reduces wallet
      final delta = debt.direction == DebtDirection.lend ? applied : -applied;
      nextWallets = _vault.wallets
          .map(
            (w) => w.id == targetWallet
                ? w.copyWith(balance: w.balance + delta)
                : w,
          )
          .toList();
    }

    await _commit(_vault.copyWith(wallets: nextWallets, debts: nextDebts));
    showToast(
      settled
          ? 'Đã tất toán khoản với ${debt.personName}!'
          : 'Đã ghi nhận ${VnFormat.shortVnd(applied)} với ${debt.personName}',
    );
  }

  Future<void> settleDebt(
    String debtId, {
    String? walletId,
    bool adjustWalletBalance = true,
  }) async {
    final debt = _vault.debts.where((d) => d.id == debtId).firstOrNull;
    if (debt == null || debt.isSettled) return;
    await recordDebtPayment(
      debtId,
      debt.remainingAmount,
      walletId: walletId,
      adjustWalletBalance: adjustWalletBalance,
    );
  }

  Future<void> deleteDebt(String debtId) async {
    final next = _vault.debts.where((d) => d.id != debtId).toList();
    await _commit(_vault.copyWith(debts: next), recordDeletedId: debtId);
    showToast('Đã xóa khoản nợ');
  }

  // Clipboard smart bank SMS detection
  bool checkClipboardTextForBankSms(String? rawClipboard) {
    if (!_vault.settings.clipboardAutoDetect) return false;
    if (rawClipboard == null || rawClipboard.trim().isEmpty) return false;
    final trimmed = rawClipboard.trim();
    if (trimmed == _lastDismissedClipboardRaw) return false;
    if (_detectedClipboardSms?.rawText == trimmed) return false;

    final detected = _bankSmsParser.tryParse(
      trimmed,
      availableWallets: _vault.wallets,
    );
    if (detected == null) return false;
    _detectedClipboardSms = detected;
    notifyListeners();
    return true;
  }

  void dismissClipboardSms() {
    if (_detectedClipboardSms == null) return;
    _lastDismissedClipboardRaw = _detectedClipboardSms!.rawText;
    _detectedClipboardSms = null;
    notifyListeners();
  }

  Future<void> quickAcceptClipboardSms() async {
    final sms = _detectedClipboardSms;
    if (sms == null) return;
    _lastDismissedClipboardRaw = sms.rawText;
    _detectedClipboardSms = null;
    notifyListeners();

    var walletId = sms.matchedWalletId;
    if (walletId == null || walletById(walletId) == null) {
      if (_vault.wallets.isNotEmpty) {
        walletId = _vault.wallets.first.id;
      } else {
        final created = await addWallet(
          name: sms.bankName,
          label: 'Tài khoản ngân hàng',
          initialBalance: 0,
          network: CardNetwork.visa,
          colorValue: sms.brandColorValue,
          gradientColors: [sms.brandColorValue, 0xFF0F172A],
        );
        walletId = created.id;
      }
    }

    await addTransaction(
      amount: sms.amount,
      type: sms.type,
      categoryId: sms.categoryId,
      walletId: walletId,
      title: sms.title,
    );
  }

  // Appearance, Security & Reminder settings
  Future<void> setDarkMode(bool isDark) async {
    await setThemePreset(isDark ? ThemeModePreset.dark : ThemeModePreset.light);
  }

  Future<void> setThemePreset(ThemeModePreset preset) async {
    if (_vault.settings.resolvedThemePreset == preset) return;
    await _commit(
      _vault.copyWith(settings: _vault.settings.copyWith(themePreset: preset)),
    );
  }

  Future<void> setAccent(AccentPreset preset) async {
    await _commit(
      _vault.copyWith(settings: _vault.settings.copyWith(accent: preset)),
    );
  }

  Future<void> setBarStyle(BottomBarStyle style) async {
    await _commit(
      _vault.copyWith(settings: _vault.settings.copyWith(barStyle: style)),
    );
  }

  Future<void> setOwnerName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _commit(
      _vault.copyWith(settings: _vault.settings.copyWith(ownerName: trimmed)),
    );
    showToast('Đã cập nhật tên hiển thị');
  }

  Future<void> setOwnerAvatar({
    required String type,
    String value = '',
    int? colorValue,
  }) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(
          avatarType: type,
          avatarValue: value,
          avatarColorValue: colorValue ?? _vault.settings.avatarColorValue,
        ),
      ),
    );
    showToast('Đã cập nhật ảnh đại diện');
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(autoLockSeconds: seconds),
      ),
    );
  }

  Future<void> setFaceIdEnabled(bool enabled) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(faceIdEnabled: enabled),
      ),
    );
  }

  Future<void> setPrivacyBlurOnBackground(bool enabled) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(privacyBlurOnBackground: enabled),
      ),
    );
  }

  Future<void> setHideBalanceByDefault(bool enabled) async {
    _isPrivate = enabled;
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(hideBalanceByDefault: enabled),
      ),
    );
  }

  Future<void> setDailyReminder({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(
          dailyReminderEnabled: enabled,
          dailyReminderHour: hour,
          dailyReminderMinute: minute,
        ),
      ),
      syncReminders: true,
    );
  }

  Future<void> setBillReminderEnabled(bool enabled) async {
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(billReminderEnabled: enabled),
      ),
      syncReminders: true,
    );
  }

  Future<void> setClipboardAutoDetect(bool enabled) async {
    if (!enabled) _detectedClipboardSms = null;
    await _commit(
      _vault.copyWith(
        settings: _vault.settings.copyWith(clipboardAutoDetect: enabled),
      ),
    );
  }

  Future<void> syncNativeNotifications() async {
    final s = _vault.settings;
    final payloads = <BillNotificationPayload>[];
    if (s.billReminderEnabled) {
      for (final b in _vault.recurringBills) {
        final remindDay = (b.dueDay - b.remindDaysBefore).clamp(1, 28);
        payloads.add(
          BillNotificationPayload(
            id: b.id,
            title: 'Kova · Sắp đến hạn ${b.name}',
            body:
                '${b.name} (${VnFormat.shortVnd(b.amount)}) dự kiến trừ vào ngày ${b.dueDay} hàng tháng.',
            day: remindDay,
            hour: 9,
          ),
        );
      }
      for (final w in _vault.wallets) {
        if (w.isCreditCard && w.paymentDueDay != null) {
          final remindDay = (w.paymentDueDay! - 2).clamp(1, 28);
          payloads.add(
            BillNotificationPayload(
              id: 'cc_${w.id}',
              title: 'Kova · Hạn thanh toán ${w.name}',
              body:
                  'Thẻ ${w.name} đến hạn thanh toán vào ngày ${w.paymentDueDay} hàng tháng.',
              day: remindDay,
              hour: 9,
            ),
          );
        }
      }
    }
    await _nativeService.scheduleNotifications(
      dailyEnabled: s.dailyReminderEnabled,
      dailyHour: s.dailyReminderHour,
      dailyMinute: s.dailyReminderMinute,
      bills: payloads,
    );
  }

  Future<void> syncWidgetData() async {
    await _nativeService.syncWidgetSummary(
      dailySafeSpend: dailySafeSpend,
      monthExpense: totalExpense,
      monthBudget: totalBudget,
      availableCash: availableCashBalance,
      creditDebt: totalCreditDebt,
    );
  }

  // Backup & Clear Data
  String exportEncryptedBackup(String passphrase) {
    return _repository.exportEncryptedBackup(_vault, passphrase);
  }

  Future<void> importEncryptedBackup(String payload, String passphrase) async {
    final restored = await _repository.importEncryptedBackup(
      payload,
      passphrase,
    );
    _vault = restored;
    _isPrivate = restored.settings.hideBalanceByDefault;
    _clampWalletStackIndex();
    notifyListeners();
    unawaited(syncWidgetData());
    unawaited(syncNativeNotifications());
    showToast('Đã khôi phục két dữ liệu thành công');
  }

  String exportCsv() => _repository.exportTransactionsCsv(_vault);

  Future<void> clearAllData() async {
    _vault = await _repository.clearVault(preserveSettings: _vault.settings);
    _walletFilterId = null;
    _searchQuery = '';
    _searchOpen = false;
    _filter = TransactionFilter.empty;
    _activePulseCategoryKey = null;
    _activeWalletStackIdx = 0;
    _detectedClipboardSms = null;
    notifyListeners();
    unawaited(syncWidgetData());
    unawaited(syncNativeNotifications());
    showToast('Đã xóa sạch toàn bộ dữ liệu');
  }

  // Toast helpers
  void showToast(String message, {VoidCallback? onUndo}) {
    _toastTimer?.cancel();
    _toastMessage = message;
    _toastUndoAction = onUndo;
    notifyListeners();
    _toastTimer = Timer(
      Duration(milliseconds: onUndo != null ? 4400 : 2400),
      dismissToast,
    );
  }

  void triggerToastUndo() {
    final action = _toastUndoAction;
    dismissToast();
    action?.call();
  }

  void dismissToast() {
    _toastTimer?.cancel();
    if (_toastMessage == null && _toastUndoAction == null) return;
    _toastMessage = null;
    _toastUndoAction = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _toastTimer?.cancel();
    _newTxHighlightTimer?.cancel();
    _shimmerWalletTimer?.cancel();
    _shimmerGoalTimer?.cancel();
    _cloudSync.dispose();
    _nativeService.dispose();
    super.dispose();
  }
}

class LocalVaultDefaults {
  LocalVaultDefaults._();

  static const VaultSnapshot initial = VaultSnapshot(
    wallets: [],
    transactions: [],
    budgets: {},
    customBudgets: {},
    goals: [],
    recurringBills: [],
    customCategories: [],
    debts: [],
    settings: AppSettings(),
  );
}
