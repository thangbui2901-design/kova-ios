import 'package:flutter_test/flutter_test.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/receipt_ocr_parser.dart';

void main() {
  const parser = ReceiptOcrParser();

  group('ReceiptOcrParser', () {
    test('extracts merchant, total, category, and date from Vietnamese receipt', () {
      const ocr = '''
HÓA ĐƠN BÁN HÀNG
Highlands Coffee Vincom
Ngày: 15/12/2026 09:30
Phin Sữa Đá M       45.000
Bánh Mì Gà          29.000
TỔNG CỘNG:          74.000 đ
Cảm ơn quý khách!
''';
      final res = parser.parse(ocr);
      expect(res.merchantName, equals('Highlands Coffee Vincom'));
      expect(res.amount, equals(74000));
      expect(res.brandLogo, equals('highlands'));
      expect(res.categoryId, equals(CategoryId.food));
      expect(res.receiptDate, equals(DateTime(2026, 12, 15)));
    });

    test('handles total printed on the next line after keyword', () {
      const ocr = '''
WinMart+ 128 Nguyễn Trãi
Sữa tươi            36,000
Thịt heo            95,000
THANH TOÁN
131,000 VND
''';
      final res = parser.parse(ocr);
      expect(res.merchantName, equals('WinMart+ 128 Nguyễn Trãi'));
      expect(res.amount, equals(131000));
      expect(res.brandLogo, equals('cart'));
    });
  });
}
