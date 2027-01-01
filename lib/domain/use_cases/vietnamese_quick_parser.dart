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
      if (RegExp(r'lương|thưởng|hoàn tiền|bán|cổ tức|nhận tiền|\+')
          .hasMatch(lower)) {
        type = TransactionType.income;
        category = CategoryId.income;
      } else {
        type = TransactionType.expense;
        if (RegExp(
          r'grab|be\b|bebike|becar|xanh sm|xanhsm|gsm|xăng|petrol|pvoil|xe|bus|buýt|vinbus|busmap|timbuyt|tìm buýt|thevebus|metro|tàu điện|cát linh|vé tàu|dsvn|đường sắt|futa|phương trang|vexere|taxi|gửi xe|trông xe|bãi xe|epass|vetc|cầu đường|vé máy bay|vietjet|vietnam airlines|traveloka|rửa xe|thay nhớt',
        ).hasMatch(lower)) {
          category = CategoryId.transport;
        } else if (RegExp(
          r'thuốc|long châu|long chau|khám|bệnh viện|nha khoa|gym|cầu lông|bóng đá|thể thao|sức khỏe|sức khoẻ|vitamin',
        ).hasMatch(lower)) {
          category = CategoryId.health;
        } else if (RegExp(
          r'thuê nhà|tiền nhà|tiền trọ|tiền phòng|nội thất|sửa nhà|chung cư|phí quản lý',
        ).hasMatch(lower)) {
          category = CategoryId.housing;
        } else if (RegExp(
          r'học phí|sách|khóa học|khoá học|udemy|coursera|tiếng anh|học tập',
        ).hasMatch(lower)) {
          category = CategoryId.education;
        } else if (RegExp(
          r'bố mẹ|gia đình|ba mẹ|gửi về nhà|biếu|con cái',
        ).hasMatch(lower)) {
          category = CategoryId.family;
        } else if (RegExp(
          r'chứng khoán|cổ phiếu|vàng|quỹ mở|đầu tư|crypto|bitcoin|tiết kiệm',
        ).hasMatch(lower)) {
          category = CategoryId.invest;
        } else if (RegExp(
          r'quà|sinh nhật|cưới|mừng|tặng|hoa tươi',
        ).hasMatch(lower)) {
          category = CategoryId.gift;
        } else if (RegExp(
          r'mua|áo|quần|uniqlo|giày|shopee(?!food)|lazada|tiki|tiktok|bách hóa|bách hoá|bhx|hasaki|cellphones|apple store|30shine|cắt tóc|hớt tóc',
        ).hasMatch(lower)) {
          category = CategoryId.shopping;
        } else if (RegExp(
          r'điện|nước|wifi|evn|fpt|vnpt|mobifone|viettel|icloud|internet|4g|5g|cước|chatgpt|openai|claude|gemini|capcut|canva|notion|zalo|hóa đơn',
        ).hasMatch(lower)) {
          category = CategoryId.bills;
        } else if (RegExp(
          r'phim|cgv|lotte cinema|galaxy|spotify|netflix|youtube|discord|game|nhạc|du lịch|karaoke|steam',
        ).hasMatch(lower)) {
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

    // 1. Transit, Bus Tickets, Metro, Train, Flight & Fuel
    if (lower.contains('vinbus')) {
      return const DetectedBrand(logoKey: 'vinbus', colorValue: 0xFF059669);
    }
    if (lower.contains('busmap')) {
      return const DetectedBrand(logoKey: 'busmap', colorValue: 0xFF10B981);
    }
    if (RegExp(r'tìm buýt|timbuyt|hanoibus|transerco').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'timbuyt', colorValue: 0xFF0EA5E9);
    }
    if (RegExp(r'thẻ vé bus|thẻ vé xe|vé tháng xe buýt|vé tháng bus|thevebus')
        .hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'thevebus', colorValue: 0xFF059669);
    }
    if (RegExp(r'vé xe bus|vé xe buýt|xe bus|xe buýt|\bbus\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'bus_ticket', colorValue: 0xFF10B981);
    }
    if (RegExp(r'vé tháng|liên tuyến').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'bus_pass', colorValue: 0xFF0EA5E9);
    }
    if (RegExp(r'hà nội metro|hanoi metro|metro|cát linh|nhổn|tàu điện')
        .hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'hanoimetro', colorValue: 0xFF2563EB);
    }
    if (RegExp(r'vé tàu|tàu hỏa|tàu hoả|dsvn|đường sắt').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'dsvn', colorValue: 0xFF0369A1);
    }
    if (RegExp(r'futa|phương trang').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'futa', colorValue: 0xFFEA580C);
    }
    if (lower.contains('vexere')) {
      return const DetectedBrand(logoKey: 'vexere', colorValue: 0xFF2563EB);
    }
    if (lower.contains('grab')) {
      return const DetectedBrand(logoKey: 'grab', colorValue: 0xFF00B14F);
    }
    if (RegExp(r'xanh sm|xanhsm|\bgsm\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'xanhsm', colorValue: 0xFF00B5AD);
    }
    if (RegExp(r'bebike|becar|\bbe\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'be', colorValue: 0xFFF59E0B);
    }
    if (lower.contains('petrolimex')) {
      return const DetectedBrand(logoKey: 'petrolimex', colorValue: 0xFFEA580C);
    }
    if (lower.contains('epass')) {
      return const DetectedBrand(logoKey: 'epass', colorValue: 0xFFF97316);
    }
    if (lower.contains('vetc')) {
      return const DetectedBrand(logoKey: 'vetc', colorValue: 0xFF16A34A);
    }
    if (RegExp(r'vietnam airlines|\bvna\b').hasMatch(lower)) {
      return const DetectedBrand(
        logoKey: 'vietnamairlines',
        colorValue: 0xFF0369A1,
      );
    }
    if (RegExp(r'vietjet|vé máy bay').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vietjet', colorValue: 0xFFDC2626);
    }
    if (lower.contains('traveloka')) {
      return const DetectedBrand(logoKey: 'traveloka', colorValue: 0xFF0284C7);
    }
    if (RegExp(r'gửi xe|trông xe|bãi xe|parking').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'parking', colorValue: 0xFF007AFF);
    }
    if (RegExp(r'rửa xe|thay nhớt|bảo dưỡng xe|sửa xe').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'car_wash', colorValue: 0xFF06B6D4);
    }
    if (RegExp(r'xăng|pvoil|a95').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'fuel', colorValue: 0xFFF97316);
    }

    // 2. Entertainment, AI, Creative & Telco Subscriptions
    if (lower.contains('spotify')) {
      return const DetectedBrand(logoKey: 'spotify', colorValue: 0xFF1DB954);
    }
    if (lower.contains('netflix')) {
      return const DetectedBrand(logoKey: 'netflix', colorValue: 0xFF141414);
    }
    if (RegExp(r'youtube|yt premium').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'youtube', colorValue: 0xFFFF0000);
    }
    if (RegExp(r'chatgpt|openai').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'chatgpt', colorValue: 0xFF10A37F);
    }
    if (RegExp(r'claude|anthropic').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'claude', colorValue: 0xFFD97757);
    }
    if (lower.contains('gemini')) {
      return const DetectedBrand(logoKey: 'gemini', colorValue: 0xFF2563EB);
    }
    if (lower.contains('capcut')) {
      return const DetectedBrand(logoKey: 'capcut', colorValue: 0xFF111827);
    }
    if (lower.contains('canva')) {
      return const DetectedBrand(logoKey: 'canva', colorValue: 0xFF00C4CC);
    }
    if (lower.contains('notion')) {
      return const DetectedBrand(logoKey: 'notion', colorValue: 0xFF18181B);
    }
    if (lower.contains('icloud')) {
      return const DetectedBrand(logoKey: 'icloud', colorValue: 0xFF0A84FF);
    }
    if (RegExp(r'apple|app store|macbook|iphone|ipad').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'apple', colorValue: 0xFF1C1C1E);
    }
    if (lower.contains('lotte cinema')) {
      return const DetectedBrand(
        logoKey: 'lottecinema',
        colorValue: 0xFFDC2626,
      );
    }
    if (lower.contains('galaxy')) {
      return const DetectedBrand(
        logoKey: 'galaxycinema',
        colorValue: 0xFFEA580C,
      );
    }
    if (RegExp(r'cgv|xem phim|phim').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'cgv', colorValue: 0xFFE71A0F);
    }
    if (lower.contains('discord')) {
      return const DetectedBrand(logoKey: 'discord', colorValue: 0xFF5865F2);
    }
    if (lower.contains('steam')) {
      return const DetectedBrand(logoKey: 'steam', colorValue: 0xFF1B2838);
    }
    if (RegExp(r'zalo(?!pay)|zcloud').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'zalo', colorValue: 0xFF0068FF);
    }

    // 3. Coffee, Bubble Tea, Food Delivery & Fast Food
    if (RegExp(r'shopeefood|nowfood').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'shopeefood', colorValue: 0xFFEE4D2D);
    }
    if (RegExp(r'highlands|highland').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'highlands', colorValue: 0xFFB22830);
    }
    if (lower.contains('starbucks')) {
      return const DetectedBrand(logoKey: 'starbucks', colorValue: 0xFF00704A);
    }
    if (RegExp(r'coffee house|\btch\b|nhà cà phê').hasMatch(lower)) {
      return const DetectedBrand(
        logoKey: 'coffeehouse',
        colorValue: 0xFFEA580C,
      );
    }
    if (lower.contains('katinat')) {
      return const DetectedBrand(logoKey: 'katinat', colorValue: 0xFF1E3A5F);
    }
    if (lower.contains('mixue')) {
      return const DetectedBrand(logoKey: 'mixue', colorValue: 0xFFE11D48);
    }
    if (RegExp(r'\bkfc\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'kfc', colorValue: 0xFFE11D48);
    }
    if (lower.contains('jollibee')) {
      return const DetectedBrand(logoKey: 'jollibee', colorValue: 0xFFDC2626);
    }
    if (lower.contains('lotteria')) {
      return const DetectedBrand(logoKey: 'lotteria', colorValue: 0xFFDC2626);
    }
    if (RegExp(r'mcdonald|mc donald').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'mcdonalds', colorValue: 0xFFDC2626);
    }
    if (RegExp(r'circle k|circlek').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'circlek', colorValue: 0xFFDC2626);
    }
    if (lower.contains('gs25')) {
      return const DetectedBrand(logoKey: 'gs25', colorValue: 0xFF0284C7);
    }
    if (RegExp(r'trà sữa|phúc long|gong cha|tocotoco|phê la').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'boba', colorValue: 0xFFEC4899);
    }
    if (RegExp(r'cà phê|cafe|coffee|bạc xỉu').hasMatch(lower)) {
      return const DetectedBrand(
        logoKey: 'coffee_daily',
        colorValue: 0xFF92400E,
      );
    }
    if (RegExp(r'nhậu|bia|lẩu|nướng').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'beer', colorValue: 0xFFEAB308);
    }

    // 4. Shopping, Pharmacy & Personal Care
    if (lower.contains('shopee')) {
      return const DetectedBrand(logoKey: 'shopee', colorValue: 0xFFEE4D2D);
    }
    if (lower.contains('lazada')) {
      return const DetectedBrand(logoKey: 'lazada', colorValue: 0xFF0F146D);
    }
    if (lower.contains('tiki')) {
      return const DetectedBrand(logoKey: 'tiki', colorValue: 0xFF0A68FF);
    }
    if (lower.contains('tiktok')) {
      return const DetectedBrand(logoKey: 'tiktok', colorValue: 0xFF111111);
    }
    if (lower.contains('uniqlo')) {
      return const DetectedBrand(logoKey: 'uniqlo', colorValue: 0xFFE60012);
    }
    if (RegExp(r'bách hóa xanh|bách hoá xanh|\bbhx\b').hasMatch(lower)) {
      return const DetectedBrand(
        logoKey: 'bachhoaxanh',
        colorValue: 0xFF15803D,
      );
    }
    if (lower.contains('hasaki')) {
      return const DetectedBrand(logoKey: 'hasaki', colorValue: 0xFF166534);
    }
    if (RegExp(r'cellphones|\bcps\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'cellphones', colorValue: 0xFFDC2626);
    }
    if (RegExp(r'long châu|long chau|nhà thuốc').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'longchau', colorValue: 0xFF1D4ED8);
    }
    if (lower.contains('30shine')) {
      return const DetectedBrand(logoKey: '30shine', colorValue: 0xFF1E3A8A);
    }
    if (RegExp(r'cắt tóc|hớt tóc|barber').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'barber', colorValue: 0xFF6366F1);
    }
    if (RegExp(r'gym|cầu lông|bóng đá|thể thao|bơi').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'gym', colorValue: 0xFFEF4444);
    }

    // 5. Utilities, Telco & Housing
    if (RegExp(r'fpt|wifi|internet').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'fpt', colorValue: 0xFFEA580C);
    }
    if (RegExp(r'vnpt|vinaphone').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'myvnpt', colorValue: 0xFF0284C7);
    }
    if (RegExp(r'mobifone|\bmobi\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'mymobifone', colorValue: 0xFF1D4ED8);
    }
    if (RegExp(r'viettel|vtlmoney').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vtlmoney', colorValue: 0xFFCC002B);
    }
    if (RegExp(r'điện|evn').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'evn', colorValue: 0xFF1D4ED8);
    }
    if (RegExp(r'tiền nước|nước sạch').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'water', colorValue: 0xFF06B6D4);
    }
    if (RegExp(r'thuê nhà|tiền nhà|tiền trọ|tiền phòng').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'homeRent', colorValue: 0xFF047857);
    }
    if (RegExp(r'winmart|siêu thị|coop|aeon').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'cart', colorValue: 0xFFEA580C);
    }

    // 6. Banks & E-Wallets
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
    if (lower.contains('bidv')) {
      return const DetectedBrand(logoKey: 'bidv', colorValue: 0xFF0E5A5C);
    }
    if (RegExp(r'vietinbank|\bvtb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vtb', colorValue: 0xFF154B8A);
    }
    if (RegExp(r'\bvib\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'vib', colorValue: 0xFF1E3A8A);
    }
    if (lower.contains('sacombank')) {
      return const DetectedBrand(logoKey: 'sacombank', colorValue: 0xFF164E96);
    }
    if (lower.contains('agribank')) {
      return const DetectedBrand(logoKey: 'agribank', colorValue: 0xFF8C1D2E);
    }
    if (lower.contains('hdbank')) {
      return const DetectedBrand(logoKey: 'hdbank', colorValue: 0xFF9E1C22);
    }
    if (RegExp(r'\bshb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'shb', colorValue: 0xFF9A3412);
    }
    if (RegExp(r'\bocb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'ocb', colorValue: 0xFF166534);
    }
    if (RegExp(r'\bmsb\b').hasMatch(lower)) {
      return const DetectedBrand(logoKey: 'msb', colorValue: 0xFFB45309);
    }
    if (lower.contains('lpbank')) {
      return const DetectedBrand(logoKey: 'lpbank', colorValue: 0xFF92400E);
    }
    if (lower.contains('shinhan')) {
      return const DetectedBrand(logoKey: 'shinhan', colorValue: 0xFF1D4ED8);
    }
    if (lower.contains('cake')) {
      return const DetectedBrand(logoKey: 'cake', colorValue: 0xFFBE185D);
    }
    if (lower.contains('timo')) {
      return const DetectedBrand(logoKey: 'timo', colorValue: 0xFF6D28D9);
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
