import 'package:flutter/foundation.dart';

import '../models/finance_models.dart';
import 'vietnamese_quick_parser.dart';

@immutable
class DetectedBankSms {
  const DetectedBankSms({
    required this.rawText,
    required this.amount,
    required this.type,
    required this.bankName,
    required this.title,
    required this.categoryId,
    required this.brandLogo,
    required this.brandColorValue,
    this.matchedWalletId,
  });

  final String rawText;
  final int amount;
  final TransactionType type;
  final String bankName;
  final String title;
  final CategoryId categoryId;
  final String brandLogo;
  final int brandColorValue;
  final String? matchedWalletId;
}

/// 100% offline parser for Vietnamese bank & e-wallet balance-change SMS / notifications.
/// Supports VCB, Techcombank, MB Bank, ACB, BIDV, VietinBank, VPBank, TPBank, VIB,
/// Sacombank, MoMo, ZaloPay.
class BankSmsParser {
  const BankSmsParser({VietnameseQuickParser? quickParser})
      : _quickParser = quickParser ?? const VietnameseQuickParser();

  final VietnameseQuickParser _quickParser;

  static final RegExp _signedAmountRegex = RegExp(
    r'([+-])\s*(\d{1,3}(?:[.,]\d{3})+|\d{4,})\s*(?:vnd|vnđ|đ|d)\b',
    caseSensitive: false,
  );

  static final RegExp _keywordAmountRegex = RegExp(
    r'(?:gd|số tiền|so tien|thanh toán|thanh toan|chuyển|chuyen|nhận|nhan|trừ|tru|ps|amount)[:\s]*([+-])?\s*(\d{1,3}(?:[.,]\d{3})+|\d{4,})\s*(?:vnd|vnđ|đ|d)?',
    caseSensitive: false,
  );

  static final RegExp _bankContextCue = RegExp(
    r'(so du|số dư|sd:|tk\s|tài khoản|tai khoan|bien dong|biến động|giao dich|giao dịch|gd:|thanh toán|thanh toan|vietcombank|vcb|techcombank|tcb|mbbank|mb bank|\bmb\b|\bacb\b|bidv|vietinbank|vpbank|tpbank|sacombank|\bvib\b|momo|zalopay|napas)',
    caseSensitive: false,
  );

  /// Parses multiple pasted Vietnamese bank SMS / notification lines or blocks at once.
  List<DetectedBankSms> parseMultiple(
    String raw, {
    List<WalletAccount> availableWallets = const [],
  }) {
    final normalized = raw.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];

    // First try blank-line separated blocks; if a block still holds multiple lines with amounts, split line-by-line
    final blocks = normalized.split(RegExp(r'\n\s*\n+'));
    final results = <DetectedBankSms>[];
    final seen = <String>{};

    void addIfValid(String chunk) {
      final parsed = tryParse(chunk, availableWallets: availableWallets);
      if (parsed == null) return;
      final key = '${parsed.amount}|${parsed.type.name}|${parsed.title.toLowerCase()}';
      if (seen.add(key)) results.add(parsed);
    }

    for (final block in blocks) {
      final lines = block
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.length <= 1) {
        addIfValid(block);
        continue;
      }
      // Check if individual lines themselves are standalone SMS entries
      var lineHits = 0;
      for (final line in lines) {
        if (tryParse(line, availableWallets: availableWallets) != null) {
          lineHits++;
        }
      }
      if (lineHits >= 2) {
        for (final line in lines) {
          addIfValid(line);
        }
      } else {
        addIfValid(block);
      }
    }

    return results;
  }

  DetectedBankSms? tryParse(
    String raw, {
    List<WalletAccount> availableWallets = const [],
  }) {
    final text = raw.trim();
    if (text.length < 12 || text.length > 900) return null;
    final lower = text.toLowerCase();
    if (!_bankContextCue.hasMatch(lower)) return null;

    int amount = 0;
    String? explicitSign;

    final signedMatch = _signedAmountRegex.firstMatch(lower);
    if (signedMatch != null) {
      explicitSign = signedMatch.group(1);
      amount = _parseAmountDigits(signedMatch.group(2)!);
    } else {
      final kwMatch = _keywordAmountRegex.firstMatch(lower);
      if (kwMatch != null) {
        explicitSign = kwMatch.group(1);
        amount = _parseAmountDigits(kwMatch.group(2)!);
      }
    }

    if (amount < 1000) return null;
    final TransactionType type;
    if (explicitSign == '+') {
      type = TransactionType.income;
    } else if (explicitSign == '-') {
      type = TransactionType.expense;
    } else if (RegExp(
      r'(nhận được|nhan duoc|cộng tiền|cong tien|tiền vào|tien vao|hoàn tiền|hoan tien|luong|lương)',
    ).hasMatch(lower)) {
      type = TransactionType.income;
    } else {
      type = TransactionType.expense;
    }

    final bankName = _detectBankName(lower);
    final matchedWalletId = _matchWallet(lower, bankName, availableWallets);
    final merchantTitle = _extractDescription(text, bankName, type);

    final quick = _quickParser.parse(
      merchantTitle,
      availableWallets: availableWallets,
    );
    final categoryId = type == TransactionType.income
        ? CategoryId.income
        : quick.categoryId;
    final brand = _quickParser.detectBrand(merchantTitle, categoryId);

    return DetectedBankSms(
      rawText: text,
      amount: amount,
      type: type,
      bankName: bankName,
      title: merchantTitle,
      categoryId: categoryId,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
      matchedWalletId: matchedWalletId,
    );
  }

  int _parseAmountDigits(String raw) {
    return int.tryParse(raw.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
  }

  String _detectBankName(String lower) {
    if (RegExp(r'vietcombank|\bvcb\b').hasMatch(lower)) return 'Vietcombank';
    if (RegExp(r'techcombank|\btcb\b').hasMatch(lower)) return 'Techcombank';
    if (RegExp(r'mbbank|mb bank|\bmb\b').hasMatch(lower)) return 'MB Bank';
    if (RegExp(r'\bacb\b').hasMatch(lower)) return 'ACB';
    if (lower.contains('bidv')) return 'BIDV';
    if (lower.contains('vietinbank')) return 'VietinBank';
    if (lower.contains('vpbank')) return 'VPBank';
    if (lower.contains('tpbank')) return 'TPBank';
    if (lower.contains('sacombank')) return 'Sacombank';
    if (RegExp(r'\bvib\b').hasMatch(lower)) return 'VIB';
    if (lower.contains('momo')) return 'MoMo';
    if (lower.contains('zalopay')) return 'ZaloPay';
    return 'Ngân hàng';
  }

  String? _matchWallet(
    String lower,
    String bankName,
    List<WalletAccount> wallets,
  ) {
    final bankLower = bankName.toLowerCase();
    for (final w in wallets) {
      final wName = w.name.toLowerCase();
      final wBadge = w.badge.toLowerCase();
      if (wName.contains(bankLower) ||
          bankLower.contains(wName) ||
          lower.contains(wName) ||
          (wBadge.length >= 2 &&
              RegExp('\\b${RegExp.escape(wBadge)}\\b').hasMatch(lower))) {
        return w.id;
      }
    }
    return wallets.firstOrNull?.id;
  }

  String _extractDescription(
    String text,
    String bankName,
    TransactionType type,
  ) {
    // 1. Check explicit Vietnamese SMS memo cues with word boundary (avoid matching "VND")
    final ndMatch = RegExp(
      r'\b(?:nd|nội dung|noi dung|ref|mô tả|mo ta)\s*[:\-]\s*([^\n.;|]+)',
      caseSensitive: false,
    ).firstMatch(text);
    if (ndMatch != null) {
      final cleaned = _cleanTitle(ndMatch.group(1)!);
      if (cleaned.length >= 2) return cleaned;
    }

    final atMatch = RegExp(
      r'\b(?:tại|tai|cho|từ|tu)\s+([A-Za-zÀ-ỹ0-9 &._-]{2,40})',
      caseSensitive: false,
    ).firstMatch(text);
    if (atMatch != null) {
      final cleaned = _cleanTitle(atMatch.group(1)!);
      if (cleaned.length >= 2) return cleaned;
    }

    return type == TransactionType.income
        ? 'Nhận tiền $bankName'
        : 'Thanh toán $bankName';
  }

  String _cleanTitle(String raw) {
    var s = raw
        .replaceAll(
          RegExp(r'\b(sd|số dư|so du|luc|lúc|ngay|ngày).*$', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (s.length > 42) {
      s = s.substring(0, 42).trim();
    }
    if (s.isNotEmpty) {
      s = s[0].toUpperCase() + s.substring(1);
    }
    return s;
  }
}
