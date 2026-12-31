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
  }) : _parser = parser ?? const VietnameseQuickParser();

  final FinanceRepository _repository;
  final VietnameseQuickParser _parser;

  VaultSnapshot _vault = LocalVaultDefaults.initial;
  VaultSnapshot get vault => _vault;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  bool _isLocked = true;
  bool get isLocked => _isLocked;

  int _splashReplayToken = 0;
  int get splashReplayToken => _splashReplayToken;

  int _activeTab = 0;
  int get activeTab => _activeTab;

  int _selectedMonth = 12;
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

  int _activeWalletStackIdx = 2;
  int get activeWalletStackIdx => _activeWalletStackIdx;

  StatsSegment _statsSegment = StatsSegment.expense;
  StatsSegment get statsSegment => _statsSegment;

  int? _scrubIndex;
  int? get scrubIndex => _scrubIndex;

  int _activeCalDay = 22;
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

  int _themeRippleTick = 0;
  int get themeRippleTick => _themeRippleTick;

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
  List<DailySpendPoint> get dailyCurve => _vault.dailyCurve;
  List<int> get calendarSpendK => _vault.calendarSpendK;
  VietnameseQuickParser get parser => _parser;

  Future<void> initialize() async {
    _vault = await _repository.loadVault();
    _isPrivate = _vault.settings.hideBalanceByDefault;
    if (_activeWalletStackIdx >= _vault.wallets.length) {
      _activeWalletStackIdx = _vault.wallets.isEmpty
          ? 0
          : _vault.wallets.length - 1;
    }
    _isInitialized = true;
    notifyListeners();
  }

  // Computed metrics
  int get totalBalance {
    final raw = _vault.wallets.fold<int>(0, (s, w) => s + w.balance);
    return _selectedMonth == 11 ? (raw * 0.88).round() : raw;
  }

  int get totalIncome {
    final raw = _vault.transactions
        .where((t) => t.type == TransactionType.income)
        .fold<int>(0, (s, t) => s + t.amount);
    return _selectedMonth == 11 ? (raw * 0.91).round() : raw;
  }

  int get totalExpense {
    final raw = _vault.transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<int>(0, (s, t) => s + t.amount);
    return _selectedMonth == 11 ? (raw * 1.14).round() : raw;
  }

  int get netSavings => totalIncome - totalExpense;

  int get totalBudget =>
      _vault.budgets.values.fold<int>(0, (sum, value) => sum + value);

  int get dailySafeSpend {
    final remain = totalBudget - totalExpense;
    return remain <= 0 ? 0 : (remain / 10).round();
  }

  int spentByCategory(CategoryId id) {
    final raw = _vault.transactions
        .where((t) => t.type == TransactionType.expense && t.categoryId == id)
        .fold<int>(0, (s, t) => s + t.amount);
    return _selectedMonth == 11 ? (raw * 1.14).round() : raw;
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
      final count = _vault.transactions
          .where((t) => t.type == TransactionType.expense && t.categoryId == c)
          .length;
      return CategoryStat(
        category: c,
        totalAmount: spentByCategory(c),
        count: count,
      );
    }).toList();
    list.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return list;
  }

  List<FinanceTransaction> get filteredTransactions {
    final q = _searchQuery.trim().toLowerCase();
    return _vault.transactions.where((t) {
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
  Future<bool> verifyPassword(String password) async {
    return _repository.verifyPassword(password);
  }

  Future<BiometricAuthStatus> authenticateWithFaceId() {
    return _repository.authenticateWithFaceId();
  }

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
    showToast('Đã cập nhật mật khẩu két bảo mật');
  }

  // Navigation & UI controls
  void setActiveTab(int index) {
    if (_activeTab == index) return;
    _activeTab = index;
    notifyListeners();
  }

  void toggleMonth() {
    _selectedMonth = _selectedMonth == 12 ? 11 : 12;
    _activePulseCategory = null;
    notifyListeners();
    showToast('Đang xem Tháng $_selectedMonth, 2026');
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
    Future<void>.delayed(const Duration(milliseconds: 850), () {
      if (_shimmerWalletIdx == index) {
        _shimmerWalletIdx = null;
        notifyListeners();
      }
    });
  }

  void setStatsSegment(StatsSegment segment) {
    if (_statsSegment == segment) return;
    _statsSegment = segment;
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

  // Persistence helper
  Future<void> _commit(VaultSnapshot next) async {
    _vault = next;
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
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final newId = 'tx_${now.microsecondsSinceEpoch}';

    final newTx = FinanceTransaction(
      id: newId,
      title: cleanTitle,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      amount: amount,
      type: type,
      categoryId: categoryId,
      walletId: walletId,
      dayLabel: 'Hôm nay',
      timeLabel: '$hh:$mm',
      createdAtMs: now.millisecondsSinceEpoch,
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
    final reverseDelta =
        removed.type == TransactionType.income ? -removed.amount : removed.amount;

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

  // Wallet transfers & creation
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
      'Đã chuyển ${VnFormat.shortVnd(amount)} từ ${fromW.name} sang ${toW.name}',
    );
  }

  Future<void> addWallet({
    required String name,
    required String label,
    required int initialBalance,
    required CardNetwork network,
    required int colorValue,
    required List<int> gradientColors,
  }) async {
    final id = 'w_${DateTime.now().microsecondsSinceEpoch}';
    final badge = name.trim().length >= 3
        ? name.trim().substring(0, 3).toUpperCase()
        : name.trim().toUpperCase();
    final created = WalletAccount(
      id: id,
      name: name.trim(),
      label: label.trim().isEmpty ? 'Ví mới' : label.trim(),
      cardNumber: '•••• ${(1000 + (DateTime.now().millisecond * 9) % 8999)}',
      balance: initialBalance,
      badge: badge,
      network: network,
      hasChip: network != CardNetwork.ewallet,
      colorValue: colorValue,
      gradientColors: gradientColors,
    );
    await _commit(_vault.copyWith(wallets: [..._vault.wallets, created]));
    showToast('Đã thêm ví ${created.name}');
  }

  // Budgets & Saving goals
  Future<void> updateCategoryBudget(CategoryId categoryId, int newLimit) async {
    final nextBudgets = Map<CategoryId, int>.from(_vault.budgets)
      ..[categoryId] = newLimit;
    await _commit(_vault.copyWith(budgets: nextBudgets));
  }

  Future<void> topUpSavingGoal(String goalId, int amount) async {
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
    final nextWallets = _vault.wallets.map((w) {
      if (w.id == 'vcb') return w.copyWith(balance: w.balance - actualMoved);
      if (w.id == 'save') return w.copyWith(balance: w.balance + actualMoved);
      return w;
    }).toList();

    _shimmerGoalId = goalId;
    final justCompleted = !wasDone && nextAmount >= goal.targetAmount;
    if (justCompleted) {
      _confettiTick++;
    }

    await _commit(
      _vault.copyWith(goals: nextGoals, wallets: nextWallets),
    );

    if (justCompleted) {
      showToast('Chúc mừng! Đã hoàn thành ${goal.name}');
    } else {
      showToast('Đã trích +${VnFormat.shortVnd(actualMoved)} vào ${goal.name}');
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
    int colorValue = 0xFFF59E0B,
  }) async {
    final created = SavingGoal(
      id: 'g_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      subtitle: subtitle.trim().isEmpty ? 'Mục tiêu tích lũy' : subtitle.trim(),
      currentAmount: initialAmount,
      targetAmount: targetAmount,
      colorValue: colorValue,
    );
    await _commit(_vault.copyWith(goals: [..._vault.goals, created]));
    showToast('Đã tạo hũ ${created.name}');
  }

  // Appearance & Security settings
  Future<void> setDarkMode(bool isDark) async {
    if (_vault.settings.isDarkMode == isDark) return;
    _themeRippleTick++;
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

  // Backup & Restore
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
    notifyListeners();
    showToast('Đã khôi phục két dữ liệu thành công');
  }

  String exportCsv() => _repository.exportTransactionsCsv(_vault);

  Future<void> resetDemoData() async {
    _vault = await _repository.resetVault();
    _walletFilterId = null;
    _searchQuery = '';
    _searchOpen = false;
    _activePulseCategory = null;
    _activeWalletStackIdx = 2;
    notifyListeners();
    showToast('Đã khôi phục dữ liệu mẫu');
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

/// Helper to avoid circular imports while providing synchronous initial state
/// before [KovaViewModel.initialize] resolves.
class LocalVaultDefaults {
  LocalVaultDefaults._();

  static const VaultSnapshot initial = VaultSnapshot(
    wallets: [],
    transactions: [],
    budgets: {},
    goals: [],
    recurringBills: [],
    dailyCurve: [],
    calendarSpendK: [],
    settings: AppSettings(),
  );
}
