import 'package:flutter_test/flutter_test.dart';
import 'package:kova/data/repositories/finance_repository.dart';
import 'package:kova/data/services/biometric_auth_service.dart';
import 'package:kova/data/services/local_vault_service.dart';
import 'package:kova/data/services/secure_crypto_service.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/ui/core/state/kova_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('KovaViewModel', () {
    late KovaViewModel vm;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final crypto = SecureCryptoService(memoryStoreForTests: {});
      final vault = LocalVaultService(crypto: crypto, prefsForTests: prefs);
      final repo = FinanceRepository(
        vaultService: vault,
        cryptoService: crypto,
        biometricService: BiometricAuthService(),
      );
      vm = KovaViewModel(repository: repo);
      await vm.initialize();
    });

    tearDown(() {
      vm.dispose();
    });

    test('starts with a clean 100% empty vault (zero sample data)', () {
      expect(vm.isInitialized, isTrue);
      expect(vm.wallets, isEmpty);
      expect(vm.transactions, isEmpty);
      expect(vm.goals, isEmpty);
      expect(vm.recurringBills, isEmpty);
      expect(vm.totalBalance, equals(0));
    });

    test('supports full wallet CRUD, expense recording, and delete + undo', () async {
      final vcb = await vm.addWallet(
        name: 'Vietcombank',
        label: 'Tài khoản chính',
        initialBalance: 10000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      expect(vm.totalBalance, equals(10000000));

      await vm.addTransaction(
        amount: 55000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: vcb.id,
        title: 'Highlands Coffee',
      );
      expect(vm.totalBalance, equals(9945000));
      expect(vm.totalExpense, equals(55000));
      final addedId = vm.transactions.first.id;

      await vm.deleteTransactionWithUndo(addedId);
      expect(vm.totalBalance, equals(10000000));
      expect(vm.hasToastUndo, isTrue);

      vm.triggerToastUndo();
      expect(vm.totalBalance, equals(9945000));

      await vm.updateWallet(
        walletId: vcb.id,
        name: 'VCB Priority',
        label: 'Chính',
        balance: 12000000,
      );
      expect(vm.walletById(vcb.id)?.name, equals('VCB Priority'));
      expect(vm.totalBalance, equals(12000000));

      await vm.deleteWallet(vcb.id);
      expect(vm.wallets, isEmpty);
      expect(vm.totalBalance, equals(0));
    });

    test('tops up saving pot from real wallet and triggers confetti at 100%', () async {
      final momo = await vm.addWallet(
        name: 'MoMo',
        label: 'Ví điện tử',
        initialBalance: 5000000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFAE2070,
        gradientColors: const [0xFFB91C6C, 0xFF680E3E],
      );
      await vm.createSavingGoal(
        name: 'Du lịch',
        subtitle: 'Đà Lạt',
        targetAmount: 2000000,
      );
      final goal = vm.goals.first;
      expect(vm.confettiTick, equals(0));

      await vm.topUpSavingGoal(goal.id, 2000000, fromWalletId: momo.id);
      expect(vm.goals.first.currentAmount, equals(2000000));
      expect(vm.walletById(momo.id)?.balance, equals(3000000));
      expect(vm.confettiTick, equals(1));

      await vm.deleteSavingGoal(goal.id);
      expect(vm.goals, isEmpty);
    });

    test('transfers between wallets without changing total balance', () async {
      final w1 = await vm.addWallet(
        name: 'VCB',
        label: 'Ngân hàng',
        initialBalance: 5000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      final w2 = await vm.addWallet(
        name: 'MoMo',
        label: 'Ví điện tử',
        initialBalance: 1000000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFAE2070,
        gradientColors: const [0xFFB91C6C, 0xFF680E3E],
      );

      await vm.transferBetweenWallets(
        fromWalletId: w1.id,
        toWalletId: w2.id,
        amount: 1500000,
      );

      expect(vm.totalBalance, equals(6000000));
      expect(vm.walletById(w1.id)?.balance, equals(3500000));
      expect(vm.walletById(w2.id)?.balance, equals(2500000));
    });

    test('exports and re-imports encrypted backup and clears all data', () async {
      final w = await vm.addWallet(
        name: 'Tiền mặt',
        label: 'Ví cá nhân',
        initialBalance: 500000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFD97706,
        gradientColors: const [0xFFD97706, 0xFF92400E],
      );
      await vm.addTransaction(
        amount: 45000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: w.id,
        title: 'Bún bò Huế',
      );
      final csv = vm.exportCsv();
      expect(csv, contains('Bún bò Huế'));

      final backup = vm.exportEncryptedBackup('myvaultkey');
      await vm.clearAllData();
      expect(vm.wallets, isEmpty);
      expect(vm.transactions, isEmpty);

      await vm.importEncryptedBackup(backup, 'myvaultkey');
      expect(vm.wallets.length, equals(1));
      expect(vm.transactions.first.title, equals('Bún bò Huế'));
    });

    test('supports full transaction editing with cross-wallet balance reconciliation', () async {
      final vcb = await vm.addWallet(
        name: 'VCB',
        label: 'Bank',
        initialBalance: 1000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      final momo = await vm.addWallet(
        name: 'MoMo',
        label: 'E-wallet',
        initialBalance: 500000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFAE2070,
        gradientColors: const [0xFFB91C6C, 0xFF680E3E],
      );

      await vm.addTransaction(
        amount: 100000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: vcb.id,
        title: 'Trưa',
      );
      expect(vm.walletById(vcb.id)?.balance, equals(900000));

      final txId = vm.transactions.first.id;
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await vm.updateTransaction(
        txId: txId,
        title: 'Trưa đã sửa',
        amount: 250000,
        type: TransactionType.expense,
        categoryId: CategoryId.health,
        walletId: momo.id,
        createdAt: yesterday,
      );

      expect(vm.walletById(vcb.id)?.balance, equals(1000000));
      expect(vm.walletById(momo.id)?.balance, equals(250000));
      expect(vm.transactions.first.categoryId, equals(CategoryId.health));
      expect(vm.transactions.first.dayLabel, equals('Hôm qua'));
    });

    test('logs transfer history and reverses both wallets on delete + undo', () async {
      final w1 = await vm.addWallet(
        name: 'VCB',
        label: 'Bank',
        initialBalance: 4000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      final w2 = await vm.addWallet(
        name: 'MoMo',
        label: 'Wallet',
        initialBalance: 500000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFAE2070,
        gradientColors: const [0xFFB91C6C, 0xFF680E3E],
      );

      await vm.transferBetweenWallets(
        fromWalletId: w1.id,
        toWalletId: w2.id,
        amount: 1000000,
      );
      expect(vm.transactions.length, equals(1));
      expect(vm.transactions.first.type, equals(TransactionType.transfer));
      expect(vm.totalExpense, equals(0));
      expect(vm.totalIncome, equals(0));

      await vm.deleteTransactionWithUndo(vm.transactions.first.id);
      expect(vm.walletById(w1.id)?.balance, equals(4000000));
      expect(vm.walletById(w2.id)?.balance, equals(500000));

      vm.triggerToastUndo();
      expect(vm.walletById(w1.id)?.balance, equals(3000000));
      expect(vm.walletById(w2.id)?.balance, equals(1500000));
    });

    test('supports custom categories, budget alerts (>=80%/100%), and recurring 1-tap pay', () async {
      final w = await vm.addWallet(
        name: 'MB',
        label: 'Bank',
        initialBalance: 5000000,
        network: CardNetwork.visa,
        colorValue: 0xFF1D4ED8,
        gradientColors: const [0xFF2563EB, 0xFF1E3A8A],
      );
      final petCat = await vm.addCustomCategory(
        name: 'Thú cưng',
        iconKey: 'paw',
        colorValue: 0xFFF97316,
      );
      await vm.updateBudgetByKey(petCat.id, 1000000);
      await vm.addTransaction(
        amount: 850000,
        type: TransactionType.expense,
        categoryId: CategoryId.other,
        customCategoryId: petCat.id,
        walletId: w.id,
        title: 'Hạt cho mèo',
      );
      expect(vm.budgetAlerts.length, equals(1));
      expect(vm.budgetAlerts.first.percent, equals(85));
      expect(vm.budgetAlerts.first.isOverBudget, isFalse);

      await vm.addRecurringBill(
        name: 'Spotify',
        amount: 59000,
        dueDateLabel: '',
        walletBadge: 'MB',
        dueDay: 10,
        walletId: w.id,
      );
      await vm.payRecurringBill(vm.recurringBills.first.id);
      expect(vm.walletById(w.id)?.balance, equals(5000000 - 850000 - 59000));
      expect(vm.recurringBills.first.lastPaidMs, isNotNull);
    });

    test('supports goal withdraw/edit, debts settle, credit card separation & recap', () async {
      final cash = await vm.addWallet(
        name: 'VCB',
        label: 'Bank',
        initialBalance: 10000000,
        network: CardNetwork.visa,
        colorValue: 0xFF0A6E4B,
        gradientColors: const [0xFF0A6E4B, 0xFF053E2B],
      );
      final credit = await vm.addWallet(
        name: 'VIB Credit',
        label: 'Thẻ tín dụng',
        initialBalance: -2000000,
        network: CardNetwork.mastercard,
        colorValue: 0xFF1E293B,
        gradientColors: const [0xFF252832, 0xFF111318],
        creditLimit: 30000000,
        statementDay: 20,
        paymentDueDay: 5,
      );
      expect(vm.availableCashBalance, equals(10000000));
      expect(vm.totalCreditDebt, equals(2000000));

      // Goal top-up + withdraw + edit
      await vm.createSavingGoal(
        name: 'MacBook',
        subtitle: 'Work',
        targetAmount: 30000000,
      );
      final gId = vm.goals.first.id;
      await vm.topUpSavingGoal(gId, 2000000, fromWalletId: cash.id);
      await vm.withdrawFromSavingGoal(gId, 500000, toWalletId: cash.id);
      expect(vm.goals.first.currentAmount, equals(1500000));
      expect(vm.walletById(cash.id)?.balance, equals(8500000));

      await vm.updateSavingGoal(
        goalId: gId,
        name: 'MacBook Pro',
        subtitle: 'M4',
        targetAmount: 40000000,
        colorValue: 0xFF0EA5E9,
      );
      expect(vm.goals.first.name, equals('MacBook Pro'));

      // Debts lend + settle
      final debt = await vm.addDebt(
        personName: 'Minh',
        amount: 1000000,
        direction: DebtDirection.lend,
        walletId: cash.id,
      );
      expect(vm.totalOwedToMe, equals(1000000));
      expect(vm.walletById(cash.id)?.balance, equals(7500000));

      await vm.settleDebt(debt.id, walletId: cash.id);
      expect(vm.totalOwedToMe, equals(0));
      expect(vm.walletById(cash.id)?.balance, equals(8500000));

      // Pay off credit card via transfer
      await vm.transferBetweenWallets(
        fromWalletId: cash.id,
        toWalletId: credit.id,
        amount: 2000000,
      );
      expect(vm.totalCreditDebt, equals(0));

      // 6-month series & Monthly Recap
      expect(vm.lastSixMonthsSummary.length, equals(6));
      final recap = vm.monthlyRecap;
      expect(recap.year, equals(vm.selectedYear));
      expect(recap.month, equals(vm.selectedMonth));

      // Advanced filter
      vm.setTransactionFilter(
        const TransactionFilter(types: {TransactionType.transfer}),
      );
      expect(vm.filteredTransactions.length, equals(1));
      vm.clearTransactionFilter();
    });
  });
}
