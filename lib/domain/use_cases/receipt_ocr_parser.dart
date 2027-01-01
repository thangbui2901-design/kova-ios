import 'package:flutter/foundation.dart';

import '../models/finance_models.dart';
import 'vietnamese_quick_parser.dart';

@immutable
class ParsedReceiptData {
  const ParsedReceiptData({
    required this.rawText,
    required this.merchantName,
    required this.amount,
    required this.categoryId,
    required this.brandLogo,
    required this.brandColorValue,
    this.receiptDate,
  });

  final String rawText;
  final String merchantName;
  final int amount;
  final CategoryId categoryId;
  final String brandLogo;
  final int brandColorValue;
  final DateTime? receiptDate;
}

/// 100% offline Vietnamese & English receipt OCR text parser.
class ReceiptOcrParser {
  const ReceiptOcrParser({VietnameseQuickParser? quickParser})
      : _quickParser = quickParser ?? const VietnameseQuickParser();

  final VietnameseQuickParser _quickParser;

  static final RegExp _totalLineCue = RegExp(
    r'(tổng cộng|tong cong|tổng tiền|tong tien|thành tiền|thanh tien|thanh toán|thanh toan|phải trả|phai tra|khách trả|khach tra|grand total|total due|net total|\btotal\b)',
    caseSensitive: false,
  );

  static final RegExp _ignoreMerchantLine = RegExp(
    r'(hóa đơn|hoa don|phiếu|phieu|receipt|invoice|tax|mst|mã số thuế|địa chỉ|dia chi|đt:|tel:|hotline|www\.|http|ngày|ngay|date|cashier|thu ngân|bàn|ban\s*\d)',
    caseSensitive: false,
  );

  static final RegExp _moneyRegex = RegExp(
    r'(\d{1,3}(?:[.,\s]\d{3})+|\d{4,8})\s*(?:đ|vnd|vnđ|d)?\b',
    caseSensitive: false,
  );

  static final RegExp _dateDmyRegex = RegExp(
    r'\b(\d{1,2})[/.-](\d{1,2})[/.-](20\d{2})\b',
  );

  ParsedReceiptData parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final merchant = _extractMerchant(lines);
    final total = _extractTotal(lines);
    final date = _extractDate(rawText);

    // Lowercase first so Vietnamese diacritics like "HÓA ĐƠN BÁN HÀNG" match reliably
    final sanitized = '$merchant $rawText'.toLowerCase().replaceAll(
      RegExp(
        r'hóa đơn bán hàng|hoa don ban hang|phiếu bán hàng|bán hàng|hóa đơn|hoa don',
      ),
      '',
    );
    final quick = _quickParser.parse(sanitized);
    final categoryId = quick.type == TransactionType.income
        ? CategoryId.food
        : quick.categoryId;
    final brand = _quickParser.detectBrand(merchant, categoryId);

    return ParsedReceiptData(
      rawText: rawText,
      merchantName: merchant,
      amount: total,
      categoryId: categoryId,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      receiptDate: date,
    );
  }

  String _extractMerchant(List<String> lines) {
    for (final line in lines.take(6)) {
      if (line.length < 3 || line.length > 48) continue;
      if (_ignoreMerchantLine.hasMatch(line.toLowerCase())) continue;
      final letters = RegExp(r'[A-Za-zÀ-ỹ]').allMatches(line).length;
      if (letters >= 3) {
        return line[0].toUpperCase() + line.substring(1);
      }
    }
    return 'Hóa đơn';
  }

  int _extractTotal(List<String> lines) {
    var priorityTotal = 0;
    var largestFallback = 0;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final amounts = _extractAmountsFromLine(line);
      for (final a in amounts) {
        if (a > largestFallback && a <= 500000000) {
          largestFallback = a;
        }
      }
      if (_totalLineCue.hasMatch(line.toLowerCase())) {
        if (amounts.isNotEmpty) {
          final candidate = amounts.last;
          if (candidate >= priorityTotal) priorityTotal = candidate;
        } else if (i + 1 < lines.length) {
          // Sometimes total amount is printed on the next line
          final nextAmounts = _extractAmountsFromLine(lines[i + 1]);
          if (nextAmounts.isNotEmpty && nextAmounts.last >= priorityTotal) {
            priorityTotal = nextAmounts.last;
          }
        }
      }
    }

    return priorityTotal > 0 ? priorityTotal : largestFallback;
  }

  List<int> _extractAmountsFromLine(String line) {
    final result = <int>[];
    for (final m in _moneyRegex.allMatches(line)) {
      final digits = m.group(1)!.replaceAll(RegExp(r'[^\d]'), '');
      final v = int.tryParse(digits) ?? 0;
      // Plausible VND receipt price range: 1,000đ to 500,000,000đ
      if (v >= 1000 && v <= 500000000) {
        result.add(v);
      }
    }
    return result;
  }

  DateTime? _extractDate(String rawText) {
    final m = _dateDmyRegex.firstMatch(rawText);
    if (m == null) return null;
    final d = int.tryParse(m.group(1)!) ?? 1;
    final mo = int.tryParse(m.group(2)!) ?? 1;
    final y = int.tryParse(m.group(3)!) ?? DateTime.now().year;
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    return DateTime(y, mo, d);
  }
}
