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

    test('loads encrypted default seed with expected initial balance', () {
      expect(vm.isInitialized, isTrue);
      expect(vm.wallets.length, equals(5));
      expect(vm.totalBalance, equals(42850000));
    });

    test('adds expense, updates wallet balance, and supports delete + undo', () async {
      final beforeBal = vm.totalBalance;
      await vm.addTransaction(
        amount: 55000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: 'momo',
        title: 'Phở bò',
      );
      expect(vm.totalBalance, equals(beforeBal - 55000));
      final addedId = vm.transactions.first.id;

      await vm.deleteTransactionWithUndo(addedId);
      expect(vm.totalBalance, equals(beforeBal));
      expect(vm.hasToastUndo, isTrue);

      vm.triggerToastUndo();
      expect(vm.totalBalance, equals(beforeBal - 55000));
      expect(vm.transactions.first.id, equals(addedId));
    });

    test('tops up saving pot and triggers confetti at 100% completion', () async {
      final goal = vm.goals.firstWhere((g) => g.id == 'g2');
      final remaining = goal.targetAmount - goal.currentAmount;
      expect(vm.confettiTick, equals(0));

      await vm.topUpSavingGoal(goal.id, remaining);
      final updated = vm.goals.firstWhere((g) => g.id == 'g2');
      expect(updated.currentAmount, equals(updated.targetAmount));
      expect(vm.confettiTick, equals(1));
    });

    test('transfers between wallets without changing total balance', () async {
      final beforeTotal = vm.totalBalance;
      final beforeVcb = vm.walletById('vcb')!.balance;
      final beforeMomo = vm.walletById('momo')!.balance;

      await vm.transferBetweenWallets(
        fromWalletId: 'vcb',
        toWalletId: 'momo',
        amount: 1000000,
      );

      expect(vm.totalBalance, equals(beforeTotal));
      expect(vm.walletById('vcb')!.balance, equals(beforeVcb - 1000000));
      expect(vm.walletById('momo')!.balance, equals(beforeMomo + 1000000));
    });

    test('exports and re-imports encrypted backup and CSV cleanly', () async {
      final csv = vm.exportCsv();
      expect(csv, contains('Highlands Coffee'));

      final backup = vm.exportEncryptedBackup('myvaultkey');
      await vm.addTransaction(
        amount: 999000,
        type: TransactionType.expense,
        categoryId: CategoryId.shopping,
        walletId: 'vcb',
        title: 'Temporary Spend',
      );
      expect(vm.transactions.first.title, equals('Temporary Spend'));

      await vm.importEncryptedBackup(backup, 'myvaultkey');
      expect(vm.transactions.first.title, isNot(equals('Temporary Spend')));
    });
  });
}
