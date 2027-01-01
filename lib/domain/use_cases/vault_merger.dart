import 'dart:math' as math;

import '../models/finance_models.dart';

/// Deterministic conflict-safe merger for two encrypted Kova vaults when
/// multiple devices edit concurrently (including offline edits).
class VaultMerger {
  const VaultMerger._();

  static const _tombstoneRetentionMs = 30 * 24 * 60 * 60 * 1000; // 30 days

  static VaultSnapshot merge({
    required VaultSnapshot local,
    required VaultSnapshot remote,
    required bool hasUnsyncedLocalChanges,
  }) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final remoteIsNewer = remote.updatedAtMs >= local.updatedAtMs;

    // Fast path: local has no pending edits -> adopt remote data while preserving
    // device-local UI/FaceID/reminder preferences (still syncing ownerName).
    if (!hasUnsyncedLocalChanges) {
      if (remote.updatedAtMs <= local.updatedAtMs &&
          local.updatedAtMs > 0 &&
          local.transactions.length == remote.transactions.length &&
          local.wallets.length == remote.wallets.length) {
        return local;
      }
      return remote.copyWith(
        settings: local.settings.copyWith(
          ownerName: remote.settings.ownerName,
          avatarType: remote.settings.avatarType,
          avatarValue: remote.settings.avatarValue,
          avatarColorValue: remote.settings.avatarColorValue,
        ),
      );
    }

    // Concurrent offline edit path: union + tombstone-aware deterministic merge!
    final mergedDeleted = <String, int>{...local.deletedIds};
    for (final e in remote.deletedIds.entries) {
      final prev = mergedDeleted[e.key] ?? 0;
      if (e.value > prev) mergedDeleted[e.key] = e.value;
    }
    mergedDeleted.removeWhere(
      (_, ts) => nowMs - ts > _tombstoneRetentionMs,
    );

    bool isDeleted(String id) => mergedDeleted.containsKey(id);

    List<T> mergeById<T>(
      List<T> localList,
      List<T> remoteList,
      String Function(T) getId,
    ) {
      final map = <String, T>{};
      final first = remoteIsNewer ? localList : remoteList;
      final second = remoteIsNewer ? remoteList : localList;
      for (final item in first) {
        final id = getId(item);
        if (!isDeleted(id)) map[id] = item;
      }
      for (final item in second) {
        final id = getId(item);
        if (!isDeleted(id)) map[id] = item;
      }
      return map.values.toList();
    }

    final mergedWallets = mergeById<WalletAccount>(
      local.wallets,
      remote.wallets,
      (w) => w.id,
    );
    final mergedTxs = mergeById<FinanceTransaction>(
      local.transactions,
      remote.transactions,
      (t) => t.id,
    )..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));

    final mergedGoals = mergeById<SavingGoal>(
      local.goals,
      remote.goals,
      (g) => g.id,
    );
    final mergedBills = mergeById<RecurringBill>(
      local.recurringBills,
      remote.recurringBills,
      (r) => r.id,
    );
    final mergedCats = mergeById<CustomCategory>(
      local.customCategories,
      remote.customCategories,
      (c) => c.id,
    );
    final mergedDebts = mergeById<DebtRecord>(
      local.debts,
      remote.debts,
      (d) => d.id,
    )..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
    final mergedTemplates = mergeById<QuickTemplate>(
      local.quickTemplates,
      remote.quickTemplates,
      (t) => t.id,
    );

    final mergedBudgets = remoteIsNewer
        ? {...local.budgets, ...remote.budgets}
        : {...remote.budgets, ...local.budgets};
    final mergedCustomBudgets = remoteIsNewer
        ? {...local.customBudgets, ...remote.customBudgets}
        : {...remote.customBudgets, ...local.customBudgets};

    return VaultSnapshot(
      wallets: mergedWallets,
      transactions: mergedTxs,
      budgets: mergedBudgets,
      customBudgets: mergedCustomBudgets,
      goals: mergedGoals,
      recurringBills: mergedBills,
      customCategories: mergedCats,
      debts: mergedDebts,
      quickTemplates: mergedTemplates,
      deletedIds: mergedDeleted,
      updatedAtMs: math.max(local.updatedAtMs, remote.updatedAtMs) + 1,
      settings: local.settings.copyWith(
        ownerName: remoteIsNewer
            ? remote.settings.ownerName
            : local.settings.ownerName,
        avatarType: remoteIsNewer
            ? remote.settings.avatarType
            : local.settings.avatarType,
        avatarValue: remoteIsNewer
            ? remote.settings.avatarValue
            : local.settings.avatarValue,
        avatarColorValue: remoteIsNewer
            ? remote.settings.avatarColorValue
            : local.settings.avatarColorValue,
      ),
    );
  }
}
