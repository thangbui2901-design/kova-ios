import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kova/data/repositories/finance_repository.dart';
import 'package:kova/data/services/biometric_auth_service.dart';
import 'package:kova/data/services/local_vault_service.dart';
import 'package:kova/data/services/secure_crypto_service.dart';
import 'package:kova/main.dart';
import 'package:kova/ui/core/state/kova_view_model.dart';
import 'package:kova/ui/core/widgets/liquid_glass_dock.dart';
import 'package:kova/ui/features/add_transaction/views/add_transaction_sheet.dart';
import 'package:kova/ui/features/settings/views/settings_sheet.dart';
import 'package:kova/ui/features/stats/views/monthly_recap_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('KovaApp boots cleanly with empty vault across Splash, Login, and all 4 tabs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final crypto = SecureCryptoService(memoryStoreForTests: {});
    final vault = LocalVaultService(crypto: crypto, prefsForTests: prefs);
    final repo = FinanceRepository(
      vaultService: vault,
      cryptoService: crypto,
      biometricService: BiometricAuthService(),
    );
    final vm = KovaViewModel(repository: repo);
    await vm.initialize();

    tester.view.physicalSize = const Size(398, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(KovaApp(viewModel: vm));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 700));

    // Splash displays KOVA wordmark
    expect(find.text('KOVA'), findsOneWidget);

    // Advance past 1.55s splash phase -> Login Greeting + Metal Card appear
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 850));
    expect(find.text('Bui Duc Thang'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);

    // Enter default password '123456' and unlock vault
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump(const Duration(milliseconds: 800));

    expect(vm.isLocked, isFalse);
    expect(find.text('Tổng số dư khả dụng'), findsOneWidget);
    expect(find.text('Tạo ví đầu tiên trong 1 chạm'), findsOneWidget);

    Finder dockTab(String label) => find.descendant(
      of: find.byType(LiquidGlassDock),
      matching: find.text(label),
    );

    // Navigate across all 4 tabs and verify ONLY the active tab is visible (zero tab overlap!)
    await tester.tap(dockTab('Số liệu'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Lịch chi tiêu'), findsOneWidget);
    expect(find.text('Tổng số dư khả dụng'), findsNothing);

    await tester.tap(dockTab('Thẻ ví'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Chưa có thẻ hoặc ví nào'), findsOneWidget);
    expect(find.text('Lịch chi tiêu'), findsNothing);

    await tester.tap(dockTab('Quỹ'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Quỹ & Hạn mức'), findsOneWidget);
    expect(find.text('Chưa có thẻ hoặc ví nào'), findsNothing);

    // Also verify compact 4.7-inch iPhone (iOS 15.8.8) screen has zero overflows
    tester.view.physicalSize = const Size(375, 667);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(dockTab('Tổng'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tổng số dư khả dụng'), findsOneWidget);
    expect(find.text('Quỹ & Hạn mức'), findsNothing);

    // Verify animated Search toggle opens & closes cleanly
    await tester.tap(find.byTooltip('Tìm & lọc giao dịch'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Lọc'), findsOneWidget);
    await tester.tap(find.byTooltip('Tìm & lọc giao dịch'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tổng số dư khả dụng'), findsOneWidget);

    // Verify full-screen Add Transaction opens cleanly at 100% viewport height
    await tester.tap(find.text('Ghi chi'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Lưu giao dịch'), findsOneWidget);
    expect(
      tester.getRect(find.byType(AddTransactionSheet)).height,
      equals(667),
    );
    // Close Add Transaction
    await tester.tap(
      find
          .descendant(
            of: find.byType(AddTransactionSheet),
            matching: find.byIcon(CupertinoIcons.xmark),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify full-screen Settings opens cleanly at 100% viewport height
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(SettingsSheet), findsOneWidget);
    expect(tester.getRect(find.byType(SettingsSheet)).height, equals(667));
    // Close Settings
    await tester.tap(
      find
          .descendant(
            of: find.byType(SettingsSheet),
            matching: find.byIcon(CupertinoIcons.xmark),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify redesigned full-screen Monthly Recap opens cleanly across slides
    await tester.tap(dockTab('Số liệu'));
    await tester.pump(const Duration(milliseconds: 300));
    final recapBtn = find.textContaining('Recap');
    if (recapBtn.evaluate().isNotEmpty) {
      await tester.tap(recapBtn.first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MonthlyRecapSheet), findsOneWidget);
      expect(
        tester.getRect(find.byType(MonthlyRecapSheet)).height,
        equals(667),
      );
      await tester.tap(find.text('Tiếp theo'));
      await tester.pump(const Duration(milliseconds: 400));
    }
  });

  testWidgets(
    'Lock screen keeps password field visible above iOS keyboard on 4.7-inch iPhone',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final crypto = SecureCryptoService(memoryStoreForTests: {});
      final vault = LocalVaultService(crypto: crypto, prefsForTests: prefs);
      final repo = FinanceRepository(
        vaultService: vault,
        cryptoService: crypto,
        biometricService: BiometricAuthService(),
      );
      final vm = KovaViewModel(repository: repo);
      await vm.initialize();

      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);

      await tester.pumpWidget(KovaApp(viewModel: vm));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 1650));
      await tester.pump(const Duration(milliseconds: 850));

      // Simulate iOS keyboard rising 280px from bottom and let AnimatedSize finish
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      final passFieldRect = tester.getRect(find.byType(TextField));
      final loginBtnRect = tester.getRect(find.text('Đăng nhập'));
      expect(passFieldRect.bottom, lessThanOrEqualTo(667 - 280));
      expect(loginBtnRect.bottom, lessThanOrEqualTo(667 - 280));
    },
  );
}
