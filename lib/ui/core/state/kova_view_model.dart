import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/finance_repository.dart';
import '../../../data/services/biometric_auth_service.dart';
import '../../../domain/models/finance_models.dart';
import '../../../domain/use_cases/vietnamese_quick_parser.dart';
import '../../../domain/utils/vn_format.dart';

enum StatsSegment { expense, income, net }

@immutable
class CategoryStat {
  const CategoryStat({
    required this.category,
    required this.totalAmount,
    required this.count,
  });

  final CategoryId category;
  final int totalAmount;
  final int count;
}

class KovaViewModel extends ChangeNotifier {
  KovaViewModel({
    required this._repository,
    VietnameseQuickParser? parser,
  }) : _parser = parser ?? const VietnameseQuickParser() {
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
    _activeCalDay = now.day;
  }

  final FinanceRepository _repository;
  final VietnameseQuickParser _parser;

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

  String? _walletFilterId;
  String? get walletFilterId => _walletFilterId;

  CategoryId? _activePulseCategory;
  CategoryId? get activePulseCategory => _activePulseCategory;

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

  // Convenience getters
  AppSettings get settings => _vault.settings;
  List<WalletAccount> get wallets => _vault.wallets;
  List<FinanceTransaction> get transactions => _vault.transactions;
  Map<CategoryId, int> get budgets => _vault.budgets;
  List<SavingGoal> get goals => _vault.goals;
  List<RecurringBill> get recurringBills => _vault.recurringBills;
  VietnameseQuickParser get parser => _parser;

  Future<void> initialize() async {
    _vault = await _repository.loadVault();
    _isUsingDefaultPassword = await _repository.isUsingDefaultPassword();
    _isPrivate = _vault.settings.hideBalanceByDefault;
    _clampWalletStackIndex();
    _isInitialized = true;
    notifyListeners();
  }

  void _clampWalletStackIndex() {
    if (_vault.wallets.isEmpty) {
      _activeWalletStackIdx = 0;
    } else if (_activeWalletStackIdx >= _vault.wallets.length) {
      _activeWalletStackIdx = _vault.wallets.length - 1;
    }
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

  /// Transactions strictly belonging to the selected month/year.
  List<FinanceTransaction> get monthTransactions {
    return _vault.transactions.where((t) {
      final dt = t.createdAt;
      return dt.year == _selectedYear && dt.month == _selectedMonth;
    }).toList();
  }

  int get totalBalance =>
      _vault.wallets.fold<int>(0, (sum, w) => sum + w.balance);

  int get totalIncome => monthTransactions
      .where((t) => t.type == TransactionType.income)
      .fold<int>(0, (s, t) => s + t.amount);

  int get totalExpense => monthTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold<int>(0, (s, t) => s + t.amount);

  int get netSavings => totalIncome - totalExpense;

  int get totalBudget =>
      _vault.budgets.values.fold<int>(0, (sum, value) => sum + value);

  int get dailySafeSpend {
    if (totalBudget <= 0) return 0;
    final remain = totalBudget - totalExpense;
    return remain <= 0 ? 0 : (remain / remainingDaysInMonth).round();
  }

  int spentByCategory(CategoryId id) {
    return monthTransactions
        .where((t) => t.type == TransactionType.expense && t.categoryId == id)
        .fold<int>(0, (s, t) => s + t.amount);
  }

  List<CategoryStat> get expenseCategoryStats {
    const expenseCats = [
      CategoryId.food,
      CategoryId.transport,
      CategoryId.shopping,
      CategoryId.bills,
      CategoryId.fun,
    ];
    final list = expenseCats.map((c) {
      final items = monthTransactions
          .where((t) => t.type == TransactionType.expense && t.categoryId == c)
          .toList();
      final total = items.fold<int>(0, (s, t) => s + t.amount);
      return CategoryStat(
        category: c,
        totalAmount: total,
        count: items.length,
      );
    }).toList();
    list.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return list;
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

    // Aggregate into 8 evenly spaced intervals for a crisp smooth curve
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

  List<FinanceTransaction> get filteredTransactions {
    final q = _searchQuery.trim().toLowerCase();
    return monthTransactions.where((t) {
      if (_walletFilterId != null && t.walletId != _walletFilterId) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(q);
        final matchCat = t.categoryId.displayName.toLowerCase().contains(q);
        final walletName = walletById(t.walletId)?.name.toLowerCase() ?? '';
        return matchTitle || matchCat || walletName.contains(q);
      }
      return true;
    }).toList();
  }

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
    _activePulseCategory = null;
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
    if (!_searchOpen) _searchQuery = '';
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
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

  void togglePulseCategory(CategoryId id) {
    _activePulseCategory = _activePulseCategory == id ? null : id;
    notifyListeners();
  }

  void selectWalletStackIndex(int index) {
    if (_activeWalletStackIdx == index) return;
    _activeWalletStackIdx = index;
    _shimmerWalletIdx = index;
    notifyListeners();
    Future<void>.delayed(const Duration(milliseconds: 820), () {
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

  Future<void> _commit(VaultSnapshot next) async {
    _vault = next;
    _clampWalletStackIndex();
    notifyListeners();
    await _repository.saveVault(next);
  }

  // Transaction CRUD
  Future<void> addTransaction({
    required int amount,
    required TransactionType type,
    required CategoryId categoryId,
    required String walletId,
    required String title,
  }) async {
    if (amount <= 0) return;
    final cleanTitle = title.trim().isEmpty
        ? categoryId.displayName
        : title.trim();
    final brand = _parser.detectBrand(cleanTitle, categoryId);
    final now = DateTime.now();
    // Anchor created timestamp into selected month if user is viewing another month
    final txDate =
        (now.year == _selectedYear && now.month == _selectedMonth)
        ? now
        : DateTime(_selectedYear, _selectedMonth, now.day.clamp(1, daysInSelectedMonth), now.hour, now.minute);
    final hh = txDate.hour.toString().padLeft(2, '0');
    final mm = txDate.minute.toString().padLeft(2, '0');
    final dayLabel = (txDate.year == now.year &&
            txDate.month == now.month &&
            txDate.day == now.day)
        ? 'Hôm nay'
        : '${txDate.day} Th${txDate.month}';
    final newId = _nextId('tx');

    final newTx = FinanceTransaction(
      id: newId,
      title: cleanTitle,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      amount: amount,
      type: type,
      categoryId: categoryId,
      walletId: walletId,
      dayLabel: dayLabel,
      timeLabel: '$hh:$mm',
      createdAtMs: txDate.millisecondsSinceEpoch,
    );

    final delta = type == TransactionType.income ? amount : -amount;
    final nextWallets = _vault.wallets
        .map(
          (w) => w.id == walletId ? w.copyWith(balance: w.balance + delta) : w,
        )
        .toList();

    _lastNewTxId = newId;
    _activeTab = 0;
    await _commit(
      _vault.copyWith(
        wallets: nextWallets,
        transactions: [newTx, ..._vault.transactions],
      ),
    );
    showToast('Đã ghi $cleanTitle · ${VnFormat.shortVnd(amount)}');

    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (_lastNewTxId == newId) {
        _lastNewTxId = null;
        notifyListeners();
      }
    });
  }

  Future<void> updateTransactionTitle(String txId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    final nextTxs = _vault.transactions.map((t) {
      if (t.id != txId) return t;
      final brand = _parser.detectBrand(trimmed, t.categoryId);
      return t.copyWith(
        title: trimmed,
        brandLogo: brand.logoKey,
        brandColorValue: brand.colorValue,
      );
    }).toList();
    await _commit(_vault.copyWith(transactions: nextTxs));
    showToast('Đã cập nhật giao dịch');
  }

  Future<void> duplicateTransaction(String txId) async {
    final source = _vault.transactions.where((t) => t.id == txId).firstOrNull;
    if (source == null) return;
    await addTransaction(
      amount: source.amount,
      type: source.type,
      categoryId: source.categoryId,
      walletId: source.walletId,
      title: source.title,
    );
  }

  Future<void> deleteTransactionWithUndo(String txId) async {
    final index = _vault.transactions.indexWhere((t) => t.id == txId);
    if (index < 0) return;
    final removed = _vault.transactions[index];
    final reverseDelta = removed.type == TransactionType.income
        ? -removed.amount
        : removed.amount;

    final nextWallets = _vault.wallets
        .map(
          (w) => w.id == removed.walletId
              ? w.copyWith(balance: w.balance + reverseDelta)
              : w,
        )
        .toList();
    final nextTxs = [..._vault.transactions]..removeAt(index);

    await _commit(_vault.copyWith(wallets: nextWallets, transactions: nextTxs));

    showToast(
      'Đã xóa giao dịch',
      onUndo: () async {
        final restoreDelta = removed.type == TransactionType.income
            ? removed.amount
            : -removed.amount;
        final restoredWallets = _vault.wallets
            .map(
              (w) => w.id == removed.walletId
                  ? w.copyWith(balance: w.balance + restoreDelta)
                  : w,
            )
            .toList();
        final restoredTxs = [..._vault.transactions];
        final insertAt = index.clamp(0, restoredTxs.length);
        restoredTxs.insert(insertAt, removed);
        _lastNewTxId = removed.id;
        await _commit(
          _vault.copyWith(wallets: restoredWallets, transactions: restoredTxs),
        );
        Future<void>.delayed(const Duration(milliseconds: 1000), () {
          if (_lastNewTxId == removed.id) {
            _lastNewTxId = null;
            notifyListeners();
          }
        });
      },
    );
  }

  // Wallet CRUD & transfers
  Future<void> transferBetweenWallets({
    required String fromWalletId,
    required String toWalletId,
    required int amount,
  }) async {
    if (amount <= 0 || fromWalletId == toWalletId) return;
    final fromW = walletById(fromWalletId);
    final toW = walletById(toWalletId);
    if (fromW == null || toW == null) return;

    final nextWallets = _vault.wallets.map((w) {
      if (w.id == fromWalletId) return w.copyWith(balance: w.balance - amount);
      if (w.id == toWalletId) return w.copyWith(balance: w.balance + amount);
      return w;
    }).toList();

    await _commit(_vault.copyWith(wallets: nextWallets));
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
  }) async {
    final id = _nextId('w');
    final cleanName = name.trim();
    final badge = cleanName.length >= 3
        ? cleanName.substring(0, 3).toUpperCase()
        : cleanName.toUpperCase();
    final created = WalletAccount(
      id: id,
      name: cleanName,
      label: label.trim().isEmpty ? 'Tài khoản' : label.trim(),
      cardNumber: '•••• ${(1000 + (DateTime.now().millisecond * 9) % 8999)}',
      balance: initialBalance,
      badge: badge,
      network: network,
      hasChip: network != CardNetwork.ewallet,
      colorValue: colorValue,
      gradientColors: gradientColors,
      creditLimit: creditLimit,
      statementNote: creditLimit != null ? 'Hạn mức thẻ' : null,
    );
    final nextWallets = [..._vault.wallets, created];
    _activeWalletStackIdx = nextWallets.length - 1;
    await _commit(_vault.copyWith(wallets: nextWallets));
    showToast('Đã thêm ví ${created.name}');
    return created;
  }

  Future<void> updateWallet({
    required String walletId,
    required String name,
    required String label,
    required int balance,
    int? creditLimit,
  }) async {
    final nextWallets = _vault.wallets.map((w) {
      if (w.id != walletId) return w;
      return w.copyWith(
        name: name.trim().isEmpty ? w.name : name.trim(),
        label: label.trim().isEmpty ? w.label : label.trim(),
        balance: balance,
        creditLimit: creditLimit,
      );
    }).toList();
    await _commit(_vault.copyWith(wallets: nextWallets));
    showToast('Đã cập nhật ví');
  }

  Future<void> deleteWallet(String walletId) async {
    final target = walletById(walletId);
    if (target == null) return;
    final nextWallets = _vault.wallets.where((w) => w.id != walletId).toList();
    if (_walletFilterId == walletId) {
      _walletFilterId = null;
    }
    await _commit(_vault.copyWith(wallets: nextWallets));
    showToast('Đã xóa ví ${target.name}');
  }

  // Recurring bills CRUD
  Future<void> addRecurringBill({
    required String name,
    required int amount,
    required String dueDateLabel,
    required String walletBadge,
  }) async {
    if (name.trim().isEmpty || amount <= 0) return;
    final brand = _parser.detectBrand(name, CategoryId.bills);
    final baseColor = brand.colorValue;
    final bill = RecurringBill(
      id: _nextId('r'),
      name: name.trim(),
      brandLogo: brand.logoKey,
      gradientColors: [baseColor, baseColor],
      dueDateLabel: dueDateLabel.trim().isEmpty ? 'Hàng tháng' : dueDateLabel.trim(),
      amount: amount,
      walletBadge: walletBadge.trim().isEmpty ? 'Ví' : walletBadge.trim(),
    );
    await _commit(
      _vault.copyWith(recurringBills: [..._vault.recurringBills, bill]),
    );
    showToast('Đã thêm khoản định kỳ ${bill.name}');
  }

  Future<void> deleteRecurringBill(String billId) async {
    final next = _vault.recurringBills.where((r) => r.id != billId).toList();
    await _commit(_vault.copyWith(recurringBills: next));
    showToast('Đã xóa khoản định kỳ');
  }

  // Budgets & Saving goals CRUD
  Future<void> updateCategoryBudget(CategoryId categoryId, int newLimit) async {
    final nextBudgets = Map<CategoryId, int>.from(_vault.budgets)
      ..[categoryId] = newLimit;
    await _commit(_vault.copyWith(budgets: nextBudgets));
  }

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

    Future<void>.delayed(const Duration(milliseconds: 850), () {
      if (_shimmerGoalId == goalId) {
        _shimmerGoalId = null;
        notifyListeners();
      }
    });
  }

  Future<void> createSavingGoal({
    required String name,
    required String subtitle,
    required int targetAmount,
    int initialAmount = 0,
    int colorValue = 0xFF10B981,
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
    );
    await _commit(_vault.copyWith(goals: [..._vault.goals, created]));
    showToast('Đã tạo hũ ${created.name}');
  }

  Future<void> deleteSavingGoal(String goalId) async {
    final next = _vault.goals.where((g) => g.id != goalId).toList();
    await _commit(_vault.copyWith(goals: next));
    showToast('Đã xóa hũ tích lũy');
  }

  // Appearance & Security settings
  Future<void> setDarkMode(bool isDark) async {
    if (_vault.settings.isDarkMode == isDark) return;
    await _commit(
      _vault.copyWith(settings: _vault.settings.copyWith(isDarkMode: isDark)),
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
    showToast('Đã khôi phục két dữ liệu thành công');
  }

  String exportCsv() => _repository.exportTransactionsCsv(_vault);

  Future<void> clearAllData() async {
    _vault = await _repository.clearVault(preserveSettings: _vault.settings);
    _walletFilterId = null;
    _searchQuery = '';
    _searchOpen = false;
    _activePulseCategory = null;
    _activeWalletStackIdx = 0;
    notifyListeners();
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
    _toastTimer?.cancel();
    super.dispose();
  }
}

class LocalVaultDefaults {
  LocalVaultDefaults._();

  static const VaultSnapshot initial = VaultSnapshot(
    wallets: [],
    transactions: [],
    budgets: {},
    goals: [],
    recurringBills: [],
    settings: AppSettings(),
  );
}
