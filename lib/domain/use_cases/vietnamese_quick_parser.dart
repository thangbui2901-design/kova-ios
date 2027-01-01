import 'package:flutter/foundation.dart';
import '../models/finance_models.dart';

@immutable
class ParsedQuickInput {
  const ParsedQuickInput({
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.note,
    required this.brandLogo,
    required this.brandColorValue,
    this.customCategoryId,
  });

  final int amount;
  final TransactionType type;
  final CategoryId categoryId;
  final String? customCategoryId;
  final String? walletId;
  final String note;
  final String brandLogo;
  final int brandColorValue;
}

@immutable
class DetectedBrand {
  const DetectedBrand({required this.logoKey, required this.colorValue});

  final String logoKey;
  final int colorValue;
}

/// 100% offline Vietnamese natural-language & spoken-voice expense/income parser.
class VietnameseQuickParser {
  const VietnameseQuickParser();

  static final RegExp _trHalfRegex = RegExp(
    r'(\d+)\s*(?:tr|triệu|củ)\s*rưỡi\b',
    caseSensitive: false,
  );
  static final RegExp _trSubRegex = RegExp(
    r'(\d+)\s*(?:tr|triệu|củ)\s*(\d{1,3})\b',
    caseSensitive: false,
  );
  static final RegExp _trRegex = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(?:tr|triệu|củ)\b',
    caseSensitive: false,
  );
  static final RegExp _kRegex = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(?:k|nghìn|ngàn)\b',
    caseSensitive: false,
  );
  static final RegExp _litRegex = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*lít\b',
    caseSensitive: false,
  );
  static final RegExp _formattedNumRegex = RegExp(
    r'\b(\d{1,3}(?:[.,]\d{3})+)\s*(?:đ|vnd|vnđ|đồng)?\b',
    caseSensitive: false,
  );
  static final RegExp _plainNumRegex = RegExp(r'(\d{4,})');

  ParsedQuickInput parse(
    String raw, {
    List<WalletAccount> availableWallets = const [],
    List<CustomCategory> customCategories = const [],
  }) {
    final lower = raw.toLowerCase().trim();
    var amount = 0;

    final trHalf = _trHalfRegex.firstMatch(lower);
    final trSub = _trSubRegex.firstMatch(lower);
    final tr = _trRegex.firstMatch(lower);
    final km = _kRegex.firstMatch(lower);
    final lit = _litRegex.firstMatch(lower);
    final formatted = _formattedNumRegex.firstMatch(lower);
    final plain = _plainNumRegex.firstMatch(lower);

    if (trHalf != null) {
      final millions = int.tryParse(trHalf.group(1)!) ?? 0;
      amount = millions * 1000000 + 500000;
    } else if (trSub != null) {
      final millions = int.tryParse(trSub.group(1)!) ?? 0;
      final subRaw = trSub.group(2)!;
      final padded = subRaw.padRight(3, '0');
      final thousands = int.tryParse(padded) ?? 0;
      amount = millions * 1000000 + thousands * 1000;
    } else if (tr != null) {
      final parsed = double.tryParse(tr.group(1)!.replaceAll(',', '.')) ?? 0;
      amount = (parsed * 1000000).round();
    } else if (km != null) {
      final parsed = double.tryParse(km.group(1)!.replaceAll(',', '.')) ?? 0;
      amount = (parsed * 1000).round();
    } else if (lit != null) {
      final parsed = double.tryParse(lit.group(1)!.replaceAll(',', '.')) ?? 0;
      amount = (parsed * 100000).round();
    } else if (formatted != null) {
      amount =
          int.tryParse(formatted.group(1)!.replaceAll(RegExp(r'[.,]'), '')) ??
          0;
    } else if (plain != null) {
      amount = int.tryParse(plain.group(1)!) ?? 0;
    }

    late final TransactionType type;
    CategoryId category = CategoryId.food;
    String? matchedCustomCatId;

    // Check custom categories by name first
    for (final cc in customCategories) {
      final cname = cc.name.toLowerCase().trim();
      if (cname.length >= 2 && lower.contains(cname)) {
        matchedCustomCatId = cc.id;
        type = cc.isIncome ? TransactionType.income : TransactionType.expense;
        category = cc.isIncome ? CategoryId.income : CategoryId.other;
        break;
      }
    }

    if (matchedCustomCatId == null) {
      if (RegExp(r'lương|thưởng|hoàn tiền|bán|cổ tức|nhận tiền|\+').hasMatch(lower)) {
        type = TransactionType.income;
        category = CategoryId.income;
      } else {
        type = TransactionType.expense;
        if (RegExp(r'grab|be\b|xanh sm|xăng|xe|taxi|gửi xe|petrol|vé máy bay').hasMatch(lower)) {
          category = CategoryId.transport;
        } else if (RegExp(r'thuốc|khám|bệnh viện|nha khoa|gym|thể thao|sức khỏe|sức khoẻ|vitamin').hasMatch(lower)) {
          category = CategoryId.health;
        } else if (RegExp(r'thuê nhà|tiền nhà|nội thất|sửa nhà|chung cư|phí quản lý').hasMatch(lower)) {
          category = CategoryId.housing;
        } else if (RegExp(r'học phí|sách|khóa học|khoá học|udemy|coursera|tiếng anh|học tập').hasMatch(lower)) {
          category = CategoryId.education;
        } else if (RegExp(r'bố mẹ|gia đình|ba mẹ|gửi về nhà|biếu|con cái').hasMatch(lower)) {
          category = CategoryId.family;
        } else if (RegExp(r'chứng khoán|cổ phiếu|vàng|quỹ mở|đầu tư|crypto|bitcoin|tiết kiệm').hasMatch(lower)) {
          category = CategoryId.invest;
        } else if (RegExp(r'quà|sinh nhật|cưới|mừng|tặng|hoa tươi').hasMatch(lower)) {
          category = CategoryId.gift;
        } else if (RegExp(r'mua|áo|quần|uniqlo|giày|shopee|lazada|tiki|apple store').hasMatch(lower)) {
          category = CategoryId.shopping;
        } else if (RegExp(r'điện|nước|wifi|evn|icloud|internet|4g|cước|chatgpt|claude|hóa đơn').hasMatch(lower)) {
          category = CategoryId.bills;
        } else if (RegExp(r'phim|cgv|spotify|netflix|youtube|game|nhạc|du lịch|karaoke|steam').hasMatch(lower)) {
          category = CategoryId.fun;
        } else {
          category = CategoryId.food;
        }
      }
    }

    // Match user's real wallets dynamically first, then common wallet aliases
    String? walletId;
    for (final w in availableWallets) {
      final wName = w.name.toLowerCase();
      final wBadge = w.badge.toLowerCase();
      if (lower.contains(wName) ||
          (wBadge.length >= 2 &&
              RegExp('\\b${RegExp.escape(wBadge)}\\b').hasMatch(lower))) {
        walletId = w.id;
        break;
      }
    }
    if (walletId == null) {
      if (lower.contains('momo')) {
        walletId = 'momo';
      } else if (RegExp(r'\bvib\b|thẻ tín dụng|tín dụng|thẻ').hasMatch(lower)) {
        walletId = 'vib';
      } else if (RegExp(r'\bvcb\b|vietcombank|bank|ngân hàng').hasMatch(lower)) {
        walletId = 'vcb';
      } else if (RegExp(r'tiền mặt|\bcash\b|\btm\b').hasMatch(lower)) {
        walletId = 'cash';
      }
    }

    var note = raw
        .replaceAll(
          RegExp(r'[+-]?\d+\s*(?:tr|triệu|củ)\s*rưỡi\b', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'[+-]?\d+\s*(?:tr|triệu|củ)\s*\d{1,3}\b', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(
            r'[+-]?\d{1,3}(?:[.,]\d{3})+\s*(?:đ|vnd|vnđ|đồng)?\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'[+-]?\d+(?:[.,]\d+)?\s*(?:tr|triệu|củ|k|nghìn|ngàn|lít|đ|vnd|vnđ|đồng)?\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(
          RegExp(
            r'\b(momo|vib|vcb|vietcombank|techcombank|tcb|mbbank|tpbank|vpbank|acb|bidv|zalopay|cash|tiền mặt|bằng)\b',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (note.isNotEmpty) {
      note = note[0].toUpperCase() + note.substring(1);
    }

    final customCat = matchedCustomCatId == null
        ? null
        : customCategories.where((c) => c.id == matchedCustomCatId).firstOrNull;
    final brand = customCat != null
        ? DetectedBrand(logoKey: customCat.iconKey, colorValue: customCat.colorValue)
        : detectBrand(note.isEmpty ? raw : note, category);

    return ParsedQuickInput(
      amount: amount,
      type: type,
      categoryId: category,
      customCategoryId: matchedCustomCatId,
      walletId: walletId,
      note: note,
      brandLogo: brand.logoKey,
      brandColorValue: brand.colorValue,
    );
  }

  DetectedBrand detectBrand(String title, CategoryId category) {
    final lower = title.toLowerCase();
    if (lower.contains('spotify')) {
      return const DetectedBrand(logoKey: 'spotify', colorValue: 0xFF1DB954);
    }
    if (lower.contains('netflix')) {
      return const DetectedBrand(logoKey: 'netflix', colorValue: 0xFF141414);
    }
    if (RegExp(r'youtube|yt premium').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'youtube', colorValue: 0xFFFF0000);
    }
    if (lower.contains('icloud')) {
      return const DetectedBrand(logoKey: 'icloud', colorValue: 0xFF0A84FF);
    }
    if (RegExp(r'apple|app store|macbook|iphone|ipad').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'apple', colorValue: 0xFF1C1C1E);
    }
    if (RegExp(r'shopee|shopeefood').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'shopee', colorValue: 0xFFEE4D2D);
    }
    if (lower.contains('lazada')) {
      return const DetectedBrand(logoKey: 'lazada', colorValue: 0xFF0F146D);
    }
    if (lower.contains('uniqlo')) {
      return const DetectedBrand(logoKey: 'uniqlo', colorValue: 0xFFE60012);
    }
    if (lower.contains('grab')) {
      return const DetectedBrand(logoKey: 'grab', colorValue: 0xFF00B14F);
    }
    if (RegExp(r'xanh sm|gsm').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'xanhsm', colorValue: 0xFF00B5AD);
    }
    if (lower.contains('starbucks')) {
      return const DetectedBrand(logoKey: 'starbucks', colorValue: 0xFF00704A);
    }
    if (RegExp(r'highlands|phúc long|cà phê|cafe|coffee|the coffee house').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'highlands', colorValue: 0xFFB22830);
    }
    if (RegExp(r'cgv|lotte cinema|galaxy|phim').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'cgv', colorValue: 0xFFE71A0F);
    }
    if (RegExp(r'chatgpt|openai|claude|gemini').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'ai', colorValue: 0xFF10A37F);
    }
    if (lower.contains('momo')) {
      return const DetectedBrand(logoKey: 'momo', colorValue: 0xFFA50064);
    }
    if (lower.contains('zalopay')) {
      return const DetectedBrand(logoKey: 'zalopay', colorValue: 0xFF0068FF);
    }
    if (RegExp(r'vietcombank|\bvcb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vcb', colorValue: 0xFF007B40);
    }
    if (RegExp(r'techcombank|\btcb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'tcb', colorValue: 0xFFE11D48);
    }
    if (RegExp(r'mb bank|mbbank|\bmb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'mb', colorValue: 0xFF1D4ED8);
    }
    if (RegExp(r'\bacb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'acb', colorValue: 0xFF0284C7);
    }
    if (RegExp(r'tpbank|\btpb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'tpbank', colorValue: 0xFF7C3AED);
    }
    if (RegExp(r'vpbank|\bvpb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vpbank', colorValue: 0xFF15803D);
    }
    if (RegExp(r'điện|evn|wifi|internet|fpt|viettel').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'evn', colorValue: 0xFF1D4ED8);
    }
    if (RegExp(r'winmart|siêu thị|coop|bhx|bách hóa|aeon').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'cart', colorValue: 0xFFEA580C);
    }
    if (RegExp(r'xăng|petrolimex|pvoil').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'fuel', colorValue: 0xFF0284C7);
    }
    if (RegExp(r'thuê nhà|tiền nhà').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'homeRent', colorValue: 0xFF047857);
    }
    if (RegExp(r'lương|thưởng').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'salary', colorValue: 0xFF047857);
    }
    return DetectedBrand(
      logoKey: category.fallbackBrandKey,
      colorValue: category.colorValue,
    );
  }

  /// Evaluates inline keypad addition expressions such as `45000+15000`.
  int evaluateExpression(String expr) {
    if (expr.trim().isEmpty) return 0;
    return expr
        .split('+')
        .fold<int>(0, (sum, part) => sum + (int.tryParse(part.trim()) ?? 0));
  }
}
