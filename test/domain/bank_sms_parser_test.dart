import 'package:flutter_test/flutter_test.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/bank_sms_parser.dart';

void main() {
  const parser = BankSmsParser();

  const vcbWallet = WalletAccount(
    id: 'w_vcb',
    name: 'Vietcombank',
    label: 'Chính',
    cardNumber: '•••• 9012',
    balance: 10000000,
    badge: 'VCB',
    network: CardNetwork.visa,
    hasChip: true,
    colorValue: 0xFF0A6E4B,
    gradientColors: [0xFF0A6E4B, 0xFF053E2B],
  );

  group('BankSmsParser', () {
    test('parses Vietcombank outgoing transaction SMS and matches VCB wallet', () {
      const sms =
          'SD TK 0011009012 -185,000 VND luc 14:20 01/01/2027. SD 9,815,000 VND. ND: Thanh toan Highlands Coffee';
      final res = parser.tryParse(sms, availableWallets: const [vcbWallet]);
      expect(res, isNotNull);
      expect(res!.amount, equals(185000));
      expect(res.type, equals(TransactionType.expense));
      expect(res.matchedWalletId, equals('w_vcb'));
      expect(res.title, contains('Highlands'));
      expect(res.brandLogo, equals('highlands'));
    });

    test('parses Techcombank incoming salary notification', () {
      const sms =
          'Techcombank: TK 1903... +25,000,000 VND. Noi dung: Luong thang 12. So du: 30,000,000 VND';
      final res = parser.tryParse(sms);
      expect(res, isNotNull);
      expect(res!.amount, equals(25000000));
      expect(res.type, equals(TransactionType.income));
      expect(res.bankName, equals('Techcombank'));
      expect(res.categoryId, equals(CategoryId.income));
    });

    test('parses MoMo payment notification', () {
      const sms =
          'MoMo: Ban vua thanh toan 69.000đ tai Apple iCloud thanh cong.';
      final res = parser.tryParse(sms);
      expect(res, isNotNull);
      expect(res!.amount, equals(69000));
      expect(res.type, equals(TransactionType.expense));
      expect(res.bankName, equals('MoMo'));
    });

    test('ignores non-banking clipboard text', () {
      expect(parser.tryParse('Hello world!'), isNull);
      expect(parser.tryParse('https://github.com/kova'), isNull);
      expect(parser.tryParse('Meeting at 14:00 tomorrow'), isNull);
    });
  });
}
