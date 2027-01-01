import 'package:flutter_test/flutter_test.dart';
import 'package:kova/data/repositories/finance_repository.dart';
import 'package:kova/data/services/biometric_auth_service.dart';
import 'package:kova/data/services/cloud_sync_service.dart';
import 'package:kova/data/services/local_vault_service.dart';
import 'package:kova/data/services/secure_crypto_service.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/bank_sms_parser.dart';
import 'package:kova/ui/core/state/kova_view_model.dart';
import 'package:kova/ui/core/theme/kova_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<KovaViewModel> _makeVm() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final crypto = SecureCryptoService(memoryStoreForTests: {});
  final vault = LocalVaultService(crypto: crypto, prefsForTests: prefs);
  final repo = FinanceRepository(
    vaultService: vault,
    cryptoService: crypto,
    biometricService: BiometricAuthService(),
  );
  final sync = CloudSyncService(crypto: crypto);
  final vm = KovaViewModel(repository: repo, cloudSyncService: sync);
  await vm.initialize();
  return vm;
}

void main() {
  group('Kova v3 Features & Hardening', () {
    test('SyncConfig normalizes Firebase RTDB URLs and detects console URLs', () {
      const messy = SyncConfig(
        databaseUrl:
            '  https://kova-123-default-rtdb.asia-southeast1.firebasedatabase.app/kova_vaults/data/.json?foo=1  ',
        syncKey: 'KOVA-ABCD-1234',
      );
      expect(
        messy.normalizedDatabaseUrl,
        equals(
          'https://kova-123-default-rtdb.asia-southeast1.firebasedatabase.app',
        ),
      );
      expect(messy.looksLikeFirebaseConsoleUrl, isFalse);

      const consoleUrl = SyncConfig(
        databaseUrl:
            'https://console.firebase.google.com/project/kova/database/kova-default-rtdb/data',
        syncKey: 'KOVA-ABCD-1234',
      );
      expect(consoleUrl.looksLikeFirebaseConsoleUrl, isTrue);
    });

    test('QuickTemplate logs in 1 tap with instant Undo support', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      final vcb = await vm.addWallet(
        name: 'Vietcombank',
        label: 'Chính',
        initialBalance: 1000000,
        network: CardNetwork.visa,
        colorValue: 0xFF065F46,
        gradientColors: const [0xFF065F46, 0xFF047857],
      );

      final tpl = await vm.addQuickTemplate(
        title: 'Cà phê sáng',
        amount: 35000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: vcb.id,
      );
      expect(vm.quickTemplates.length, equals(1));

      await vm.executeQuickTemplate(tpl.id);
      expect(vm.transactions.length, equals(1));
      expect(vm.totalBalance, equals(965000));
      expect(vm.hasToastUndo, isTrue);

      // Undo reverses the 1-tap log cleanly
      vm.triggerToastUndo();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(vm.transactions, isEmpty);
      expect(vm.totalBalance, equals(1000000));
    });

    test('reconcileWalletBalance computes delta and logs adjustment transaction', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      final vcb = await vm.addWallet(
        name: 'Vietcombank',
        label: 'Chính',
        initialBalance: 2340000,
        network: CardNetwork.visa,
        colorValue: 0xFF065F46,
        gradientColors: const [0xFF065F46, 0xFF047857],
      );

      // Actual bank balance is 60k lower -> creates 60k adjustment expense
      await vm.reconcileWalletBalance(
        walletId: vcb.id,
        actualBalance: 2280000,
        createAdjustmentTransaction: true,
      );
      expect(vm.walletById(vcb.id)!.balance, equals(2280000));
      expect(vm.transactions.length, equals(1));
      expect(vm.transactions.first.amount, equals(60000));
      expect(vm.transactions.first.type, equals(TransactionType.expense));

      // Silent update creates no extra transaction
      await vm.reconcileWalletBalance(
        walletId: vcb.id,
        actualBalance: 2500000,
        createAdjustmentTransaction: false,
      );
      expect(vm.walletById(vcb.id)!.balance, equals(2500000));
      expect(vm.transactions.length, equals(1));
    });

    test('RecurringBill autoPay posts once when due day arrives and skips duplicates', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      final momo = await vm.addWallet(
        name: 'MoMo',
        label: 'Ví điện tử',
        initialBalance: 500000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFBE185D,
        gradientColors: const [0xFFD82D8B, 0xFF831843],
      );

      await vm.addRecurringBill(
        name: 'Spotify',
        amount: 59000,
        dueDateLabel: '',
        walletBadge: 'MoMo',
        dueDay: 10,
        walletId: momo.id,
        autoPay: true,
      );

      // Before due day -> should not post
      final before = await vm.processAutoPayRecurringBills(
        nowOverride: DateTime(2027, 1, 5),
      );
      expect(before, equals(0));
      expect(vm.transactions, isEmpty);

      // On due day -> auto-posts once
      final onDue = await vm.processAutoPayRecurringBills(
        nowOverride: DateTime(2027, 1, 10),
      );
      expect(onDue, equals(1));
      expect(vm.transactions.length, equals(1));
      expect(vm.walletById(momo.id)!.balance, equals(441000));

      // Running again in same month -> does not double-post
      final again = await vm.processAutoPayRecurringBills(
        nowOverride: DateTime(2027, 1, 12),
      );
      expect(again, equals(0));
      expect(vm.transactions.length, equals(1));
    });

    test('BankSmsParser.parseMultiple and logBatchBankSms import multiple SMS lines cleanly', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      final vcb = await vm.addWallet(
        name: 'Vietcombank',
        label: 'Chính',
        initialBalance: 5000000,
        network: CardNetwork.visa,
        colorValue: 0xFF065F46,
        gradientColors: const [0xFF065F46, 0xFF047857],
      );

      const raw = '''
SD TK VCB -55,000 VND. ND: Highlands Coffee
SD TK VCB -120,000 VND tai GrabCar
SD TK VCB +500,000 VND. ND: Thuong du an
''';
      final parsed = const BankSmsParser().parseMultiple(
        raw,
        availableWallets: vm.wallets,
      );
      expect(parsed.length, equals(3));

      final count = await vm.logBatchBankSms(parsed);
      expect(count, equals(3));
      expect(vm.transactions.length, equals(3));
      expect(vm.walletById(vcb.id)!.balance, equals(5000000 - 55000 - 120000 + 500000));
    });

    test('CategoryStat computes month-over-month delta and OLED/Titan themes resolve cleanly', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      final w = await vm.addWallet(
        name: 'Tiền mặt',
        label: 'Ví',
        initialBalance: 3000000,
        network: CardNetwork.ewallet,
        colorValue: 0xFFD97706,
        gradientColors: const [0xFFD97706, 0xFF92400E],
      );

      // Previous month: 100k Food
      await vm.addTransaction(
        amount: 100000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: w.id,
        title: 'Phở tháng trước',
        createdAt: DateTime(2026, 12, 15, 12, 0),
      );
      // Selected month: 150k Food (+50%)
      await vm.addTransaction(
        amount: 150000,
        type: TransactionType.expense,
        categoryId: CategoryId.food,
        walletId: w.id,
        title: 'Phở tháng này',
        createdAt: DateTime(2027, 1, 15, 12, 0),
      );
      vm.setSelectedMonth(2027, 1);

      final foodStat = vm.expenseCategoryStats
          .firstWhere((c) => c.categoryKey == CategoryId.food.name);
      expect(foodStat.deltaPercent, equals(50));
      expect(vm.transactionsForDay(15).length, equals(1));
      expect(vm.transactionsForCategoryKey(CategoryId.food.name).length, equals(1));

      // Verify OLED Pure Black & Champagne Titan theme resolution
      await vm.setThemePreset(ThemeModePreset.oled);
      await vm.setAccent(AccentPreset.champagne);
      final oledPal = KovaPalette.resolve(
        isDark: vm.settings.isDarkMode,
        accent: vm.settings.accent,
        themePreset: vm.settings.resolvedThemePreset,
      );
      expect(oledPal.bg.toARGB32(), equals(0xFF000000));
      expect(oledPal.isDark, isTrue);
      expect(oledPal.accentPreset, equals(AccentPreset.champagne));
    });

    test('Owner custom avatar (monogram, emoji, photo) persists and serializes cleanly', () async {
      final vm = await _makeVm();
      addTearDown(vm.dispose);

      await vm.setOwnerAvatar(
        type: 'emoji',
        value: '🐻',
        colorValue: 0xFFFDE68A,
      );
      expect(vm.settings.avatarType, equals('emoji'));
      expect(vm.settings.avatarValue, equals('🐻'));
      expect(vm.settings.avatarColorValue, equals(0xFFFDE68A));

      final roundTripped = VaultSnapshot.fromJson(vm.vault.toJson());
      expect(roundTripped.settings.avatarType, equals('emoji'));
      expect(roundTripped.settings.avatarValue, equals('🐻'));
      expect(roundTripped.settings.avatarColorValue, equals(0xFFFDE68A));
    });
  });
}
