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

    test('parses million sub-unit format like 1tr290 on VIB card', () {
      final res = parser.parse('Uniqlo áo khoác 1tr290 vib');
      expect(res.amount, equals(1290000));
      expect(res.type, equals(TransactionType.expense));
      expect(res.categoryId, equals(CategoryId.shopping));
      expect(res.walletId, equals('vib'));
      expect(res.brandLogo, equals('uniqlo'));
      expect(res.brandColorValue, equals(0xFFE60012));
    });

    test('parses decimal millions for income on Vietcombank', () {
      final res = parser.parse('lương tháng 12 +24,5tr vcb');
      expect(res.amount, equals(24500000));
      expect(res.type, equals(TransactionType.income));
      expect(res.categoryId, equals(CategoryId.income));
      expect(res.walletId, equals('vcb'));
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
