import 'package:flutter_test/flutter_test.dart';
import 'package:kova/domain/models/finance_models.dart';
import 'package:kova/domain/use_cases/vietnamese_quick_parser.dart';
import 'package:kova/ui/core/widgets/brand_badge.dart';
import 'package:kova/ui/core/widgets/kova_bank_card_artwork.dart';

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

    test('detects bus tickets, transit, and official Vietnamese services', () {
      final bus = parser.parse('vé xe bus 7k');
      expect(bus.amount, equals(7000));
      expect(bus.categoryId, equals(CategoryId.transport));
      expect(bus.brandLogo, equals('bus_ticket'));

      final vinbus = parser.parse('vinbus E03 8k');
      expect(vinbus.categoryId, equals(CategoryId.transport));
      expect(vinbus.brandLogo, equals('vinbus'));
      expect(BrandSquircleBadge.officialServiceAssets.contains('vinbus'), isTrue);

      final metro = parser.parse('hà nội metro 12k');
      expect(metro.categoryId, equals(CategoryId.transport));
      expect(metro.brandLogo, equals('hanoimetro'));

      final busPass = parser.parse('vé tháng xe buýt 140k');
      expect(busPass.categoryId, equals(CategoryId.transport));
      expect(busPass.brandLogo, equals('thevebus'));

      final train = parser.parse('vé tàu dsvn 420k');
      expect(train.categoryId, equals(CategoryId.transport));
      expect(train.brandLogo, equals('dsvn'));

      final parking = parser.parse('gửi xe 5k');
      expect(parking.categoryId, equals(CategoryId.transport));
      expect(parking.brandLogo, equals('parking'));

      expect(parser.detectBrand('Petrolimex A95', CategoryId.transport).logoKey, 'petrolimex');
      expect(parser.detectBrand('Mixue kem tươi', CategoryId.food).logoKey, 'mixue');
      expect(parser.detectBrand('Cắt tóc 30Shine', CategoryId.shopping).logoKey, '30shine');
      expect(parser.detectBrand('Nhà thuốc Long Châu', CategoryId.health).logoKey, 'longchau');
      expect(parser.detectBrand('ChatGPT Plus', CategoryId.bills).logoKey, 'chatgpt');
      expect(parser.detectBrand('Claude Pro', CategoryId.bills).logoKey, 'claude');
      expect(parser.detectBrand('Gemini Advanced', CategoryId.bills).logoKey, 'gemini');
      expect(parser.detectBrand('Internet FPT', CategoryId.bills).logoKey, 'fpt');
      expect(parser.detectBrand('Tiền điện EVN', CategoryId.bills).logoKey, 'evn');
    });

    test('resolves official Vietnamese bank specs dynamically for cards', () {
      expect(KovaBankSpec.resolve('MB Bank')?.id, equals('mb'));
      expect(KovaBankSpec.resolve('Vietcombank')?.id, equals('vcb'));
      expect(KovaBankSpec.resolve('Techcombank')?.id, equals('tcb'));
      expect(KovaBankSpec.resolve('MoMo')?.id, equals('momo'));
      expect(KovaBankSpec.resolve('ZaloPay')?.id, equals('zalopay'));
      expect(KovaBankSpec.resolve('TPBank')?.id, equals('tpbank'));
      expect(KovaBankSpec.resolve('BIDV')?.id, equals('bidv'));
      expect(KovaBankSpec.resolve('ACB')?.id, equals('acb'));
      expect(KovaBankSpec.resolve('VIB')?.id, equals('vib'));
      expect(KovaBankSpec.resolve('Viettel Money')?.id, equals('vtlmoney'));
      expect(KovaBankSpec.catalog.where((b) => b.hasAssetLogo).length, equals(22));
    });
  });
}
