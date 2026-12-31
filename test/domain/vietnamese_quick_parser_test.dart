import 'package:flutter_test/flutter_test.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/vietnamese_quick_parser.dart';

void main() {
  const parser = VietnameseQuickParser();

  group('VietnameseQuickParser', () {
    test('parses expense with k suffix, food category, and momo wallet', () {
      final res = parser.parse('phở bò 55k momo');
      expect(res.amount, equals(55000));
      expect(res.type, equals(TransactionType.expense));
      expect(res.categoryId, equals(CategoryId.food));
      expect(res.walletId, equals('momo'));
      expect(res.note, equals('Phở bò'));
    });

    test('parses million sub-unit format like 1tr290 and detects real brands', () {
      final res = parser.parse('Uniqlo áo khoác 1tr290 vib');
      expect(res.amount, equals(1290000));
      expect(res.type, equals(TransactionType.expense));
      expect(res.categoryId, equals(CategoryId.shopping));
      expect(res.walletId, equals('vib'));
      expect(res.brandLogo, equals('uniqlo'));
      expect(res.brandColorValue, equals(0xFFE60012));

      expect(parser.detectBrand('Netflix 4K', CategoryId.fun).logoKey, 'netflix');
      expect(parser.detectBrand('Shopee đồ gia dụng', CategoryId.shopping).logoKey, 'shopee');
      expect(parser.detectBrand('YouTube Premium', CategoryId.fun).logoKey, 'youtube');
      expect(parser.detectBrand('Starbucks Latte', CategoryId.food).logoKey, 'starbucks');
    });

    test('parses decimal millions for income and matches user wallets dynamically', () {
      const customWallet = WalletAccount(
        id: 'w_tcb',
        name: 'Techcombank',
        label: 'Tài khoản chính',
        cardNumber: '•••• 1111',
        balance: 0,
        badge: 'TCB',
        network: CardNetwork.visa,
        hasChip: true,
        colorValue: 0xFFE11D48,
        gradientColors: [0xFFBE123C, 0xFF7F1D1D],
      );
      final res = parser.parse(
        'lương tháng 12 +24,5tr techcombank',
        availableWallets: const [customWallet],
      );
      expect(res.amount, equals(24500000));
      expect(res.type, equals(TransactionType.income));
      expect(res.categoryId, equals(CategoryId.income));
      expect(res.walletId, equals('w_tcb'));
      expect(res.brandLogo, equals('salary'));
    });

    test('detects Grab transport and brand logo', () {
      final res = parser.parse('grab đi làm 42k');
      expect(res.amount, equals(42000));
      expect(res.categoryId, equals(CategoryId.transport));
      expect(res.brandLogo, equals('grab'));
      expect(res.brandColorValue, equals(0xFF00B14F));
    });

    test('evaluates inline keypad addition expressions cleanly', () {
      expect(parser.evaluateExpression('45000+15000+5000'), equals(65000));
      expect(parser.evaluateExpression('55000+'), equals(55000));
      expect(parser.evaluateExpression(''), equals(0));
    });
  });
}
