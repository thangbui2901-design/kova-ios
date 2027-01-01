import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';

/// Authentic offline service & bank badges using official bundled logos
/// (`assets/services/` and `assets/banks/`) plus glossy Apple-style daily icons.
class BrandSquircleBadge extends StatelessWidget {
  const BrandSquircleBadge({
    super.key,
    required this.logoKey,
    required this.colorValue,
    this.gradientColors,
    this.size = 44,
  });

  final String logoKey;
  final int colorValue;
  final List<int>? gradientColors;
  final double size;

  /// 59 real official App Store icons bundled offline in `assets/services/`.
  static const Set<String> officialServiceAssets = {
    '30shine',
    'apple',
    'bachhoaxanh',
    'be',
    'busmap',
    'canva',
    'capcut',
    'cellphones',
    'cgv',
    'chatgpt',
    'circlek',
    'claude',
    'coffeehouse',
    'discord',
    'dsvn',
    'epass',
    'evn',
    'fpt',
    'futa',
    'galaxycinema',
    'gemini',
    'grab',
    'gs25',
    'hanoimetro',
    'hasaki',
    'highlands',
    'jollibee',
    'katinat',
    'kfc',
    'lazada',
    'longchau',
    'lottecinema',
    'lotteria',
    'mcdonalds',
    'mixue',
    'mymobifone',
    'myvnpt',
    'netflix',
    'notion',
    'petrolimex',
    'shopee',
    'shopeefood',
    'spotify',
    'starbucks',
    'steam',
    'thevebus',
    'tiki',
    'tiktok',
    'timbuyt',
    'traveloka',
    'uniqlo',
    'vetc',
    'vexere',
    'vietjet',
    'vietnamairlines',
    'vinbus',
    'xanhsm',
    'youtube',
    'zalo',
  };

  /// 22 real official transparent Vietnamese bank & e-wallet PNGs in `assets/banks/`.
  static const Set<String> officialBankAssets = {
    'acb',
    'agribank',
    'bidv',
    'cake',
    'hdbank',
    'lpbank',
    'mb',
    'momo',
    'msb',
    'ocb',
    'sacombank',
    'shb',
    'shinhan',
    'tcb',
    'timo',
    'tpbank',
    'vcb',
    'vib',
    'vpbank',
    'vtb',
    'vtlmoney',
    'zalopay',
  };

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    final key = logoKey.toLowerCase();

    // 1. Official real App Store service logo (clipped to continuous iOS squircle)
    if (officialServiceAssets.contains(key)) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: size >= 36 ? 10 : 5,
              spreadRadius: -3,
              offset: Offset(0, size >= 36 ? 4 : 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.asset(
            'assets/services/$key.jpg',
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => _buildFallbackSquircle(key, radius),
          ),
        ),
      );
    }

    // 2. Official real transparent bank / e-wallet PNG logo on clean porcelain squircle
    if (officialBankAssets.contains(key)) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: size >= 36 ? 10 : 5,
              spreadRadius: -3,
              offset: Offset(0, size >= 36 ? 4 : 2),
            ),
          ],
        ),
        child: Center(
          child: Image.asset(
            'assets/banks/$key.png',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => _buildFallbackSquircle(key, radius),
          ),
        ),
      );
    }

    // 3. Glossy Apple-style squircle for daily transit, bills & lifestyle categories
    return _buildFallbackSquircle(key, radius);
  }

  Widget _buildFallbackSquircle(String key, double radius) {
    final base = _brandBgColor(key, colorValue);
    final colors = gradientColors != null && gradientColors!.length >= 2
        ? gradientColors!.map(Color.new).toList()
        : _brandGradient(key, base);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: 0.24),
            blurRadius: size >= 36 ? 10 : 5,
            spreadRadius: -3,
            offset: Offset(0, size >= 36 ? 4 : 2),
          ),
        ],
      ),
      child: Center(child: _buildGlyph(key, size)),
    );
  }

  static Color _brandBgColor(String key, int fallback) => switch (key) {
    'bus_ticket' => const Color(0xFF10B981),
    'bus_pass' => const Color(0xFF0EA5E9),
    'metro_daily' => const Color(0xFF2563EB),
    'parking' => const Color(0xFF007AFF),
    'car_wash' => const Color(0xFF06B6D4),
    'boba' => const Color(0xFFEC4899),
    'coffee_daily' => const Color(0xFF92400E),
    'beer' => const Color(0xFFEAB308),
    'barber' => const Color(0xFF6366F1),
    'gym' => const Color(0xFFEF4444),
    'water' => const Color(0xFF06B6D4),
    'icloud' => const Color(0xFF0A84FF),
    'ai' => const Color(0xFF10A37F),
    'fuel' => const Color(0xFFF97316),
    'homerent' => const Color(0xFF059669),
    'salary' => const Color(0xFF047857),
    _ => Color(fallback),
  };

  static List<Color> _brandGradient(String key, Color base) => switch (key) {
    'bus_ticket' => const [Color(0xFF10B981), Color(0xFF047857)],
    'bus_pass' => const [Color(0xFF38BDF8), Color(0xFF0369A1)],
    'metro_daily' => const [Color(0xFF3B82F6), Color(0xFF1E3A8A)],
    'parking' => const [Color(0xFF0A84FF), Color(0xFF0051B3)],
    'car_wash' => const [Color(0xFF22D3EE), Color(0xFF0E7490)],
    'boba' => const [Color(0xFFF472B6), Color(0xFFBE185D)],
    'coffee_daily' => const [Color(0xFFB45309), Color(0xFF451A03)],
    'beer' => const [Color(0xFFFACC15), Color(0xFFB45309)],
    'barber' => const [Color(0xFF818CF8), Color(0xFF4338CA)],
    'gym' => const [Color(0xFFF87171), Color(0xFFB91C1C)],
    'water' => const [Color(0xFF22D3EE), Color(0xFF0284C7)],
    'icloud' => const [Color(0xFF5AC8FA), Color(0xFF007AFF)],
    'fuel' => const [Color(0xFFFB923C), Color(0xFFC2410C)],
    'homerent' => const [Color(0xFF10B981), Color(0xFF065F46)],
    _ => [base, Color.lerp(base, Colors.black, 0.16) ?? base],
  };

  Widget _buildGlyph(String key, double s) {
    final gSize = s * 0.58;
    final iconSize = (s * 0.48).clamp(11.0, 26.0);
    switch (key) {
      case 'bus_ticket':
        return Icon(
          Icons.directions_bus_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'bus_pass':
        return Icon(
          CupertinoIcons.ticket_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'metro_daily':
        return Icon(
          Icons.subway_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'parking':
        return Icon(
          Icons.local_parking_rounded,
          color: Colors.white,
          size: iconSize * 1.06,
        );
      case 'car_wash':
        return Icon(
          Icons.local_car_wash_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'boba':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _BobaCupPainter(),
        );
      case 'coffee_daily':
        return Icon(
          Icons.coffee_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'beer':
        return Icon(
          Icons.sports_bar_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'barber':
        return Icon(
          Icons.content_cut_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'gym':
        return Icon(
          Icons.fitness_center_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'water':
        return Icon(
          CupertinoIcons.drop_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'icloud':
        return CustomPaint(
          size: Size(gSize * 1.05, gSize * 0.8),
          painter: _ICloudLogoPainter(),
        );
      case 'ai':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _SparkleLogoPainter(),
        );
      case 'homerent':
        return Icon(
          CupertinoIcons.house_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'food':
        return Icon(
          Icons.restaurant_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'cart':
        return Icon(
          CupertinoIcons.cart_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'fuel':
        return Icon(
          Icons.local_gas_station_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'salary':
        return Icon(
          Icons.account_balance_rounded,
          color: Colors.white,
          size: iconSize,
        );
      case 'health':
        return Icon(
          CupertinoIcons.heart_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'education':
        return Icon(
          CupertinoIcons.book_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'family':
        return Icon(
          CupertinoIcons.person_2_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'invest':
        return Icon(
          CupertinoIcons.graph_square_fill,
          color: Colors.white,
          size: iconSize,
        );
      case 'gift':
        return Icon(
          CupertinoIcons.gift_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'transfer':
        return Icon(
          CupertinoIcons.arrow_right_arrow_left,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'other':
        return Icon(
          CupertinoIcons.square_grid_2x2_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'star':
        return Icon(
          CupertinoIcons.star_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'airplane':
        return Icon(
          CupertinoIcons.airplane,
          color: Colors.white,
          size: iconSize,
        );
      case 'paw':
        return Icon(
          CupertinoIcons.paw,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'briefcase':
        return Icon(
          CupertinoIcons.briefcase_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'music':
        return Icon(
          CupertinoIcons.music_note_2,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'game':
        return Icon(
          CupertinoIcons.game_controller_solid,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      case 'wrench':
        return Icon(
          CupertinoIcons.wrench_fill,
          color: Colors.white,
          size: iconSize * 0.95,
        );
      default:
        return Icon(
          CupertinoIcons.bag_fill,
          color: Colors.white,
          size: iconSize,
        );
    }
  }
}

class _BobaCupPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final white = Paint()..color = Colors.white;
    // Straw
    canvas.drawLine(
      Offset(w * 0.56, h * 0.04),
      Offset(w * 0.48, h * 0.30),
      Paint()
        ..color = Colors.white
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round,
    );
    // Lid
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.16, h * 0.26, w * 0.68, h * 0.11),
        Radius.circular(h * 0.055),
      ),
      white,
    );
    // Cup body
    final cup = Path()
      ..moveTo(w * 0.22, h * 0.40)
      ..lineTo(w * 0.78, h * 0.40)
      ..lineTo(w * 0.70, h * 0.92)
      ..quadraticBezierTo(w * 0.68, h * 0.98, w * 0.60, h * 0.98)
      ..lineTo(w * 0.40, h * 0.98)
      ..quadraticBezierTo(w * 0.32, h * 0.98, w * 0.30, h * 0.92)
      ..close();
    canvas.drawPath(cup, white);
    // Pearls
    final pearl = Paint()..color = const Color(0xFFBE185D);
    canvas.drawCircle(Offset(w * 0.40, h * 0.80), w * 0.065, pearl);
    canvas.drawCircle(Offset(w * 0.54, h * 0.84), w * 0.065, pearl);
    canvas.drawCircle(Offset(w * 0.62, h * 0.72), w * 0.06, pearl);
    canvas.drawCircle(Offset(w * 0.45, h * 0.67), w * 0.055, pearl);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ICloudLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.45, w * 0.84, h * 0.48),
        Radius.circular(h * 0.24),
      ),
      p,
    );
    canvas.drawCircle(Offset(w * 0.32, h * 0.52), h * 0.27, p);
    canvas.drawCircle(Offset(w * 0.58, h * 0.36), h * 0.32, p);
    canvas.drawCircle(Offset(w * 0.78, h * 0.58), h * 0.22, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SparkleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brushed champagne-gold EMV chip for bank & Kova Private Metal cards.
class EmvChipBadge extends StatelessWidget {
  const EmvChipBadge({super.key, this.width = 36, this.height = 26});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, height),
      painter: _EmvChipPainter(),
    );
  }
}

class _EmvChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5.5));
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFCE9B8), Color(0xFFD9A94E), Color(0xFFB8862D)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x8CFFF4D6),
    );

    final line = Paint()
      ..color = const Color(0x47142819)
      ..strokeWidth = 0.9;
    final x1 = size.width * 0.34;
    final x2 = size.width * 0.66;
    final y1 = size.height * 0.36;
    final y2 = size.height * 0.64;
    canvas.drawLine(Offset(x1, 1), Offset(x1, size.height - 1), line);
    canvas.drawLine(Offset(x2, 1), Offset(x2, size.height - 1), line);
    canvas.drawLine(Offset(1, y1), Offset(x1, y1), line);
    canvas.drawLine(Offset(1, y2), Offset(x1, y2), line);
    canvas.drawLine(Offset(x2, y1), Offset(size.width - 1, y1), line);
    canvas.drawLine(Offset(x2, y2), Offset(size.width - 1, y2), line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ContactlessWaveIcon extends StatelessWidget {
  const ContactlessWaveIcon({
    super.key,
    this.color = const Color(0xB8FFFFFF),
    this.size = 16,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: math.pi / 2,
      child: Icon(CupertinoIcons.wifi, size: size, color: color),
    );
  }
}

class CardNetworkMark extends StatelessWidget {
  const CardNetworkMark({super.key, required this.network});

  final CardNetwork network;

  @override
  Widget build(BuildContext context) {
    switch (network) {
      case CardNetwork.mastercard:
        return SizedBox(
          width: 34,
          height: 22,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 2,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xE0EB001B),
                  ),
                ),
              ),
              Positioned(
                left: 11,
                top: 2,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xE0F79E1B),
                  ),
                ),
              ),
            ],
          ),
        );
      case CardNetwork.visa:
        return const Text(
          'VISA',
          style: TextStyle(
            color: Color(0xEBFFFFFF),
            fontSize: 15,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            letterSpacing: -0.4,
          ),
        );
      case CardNetwork.ewallet:
        return const Icon(
          CupertinoIcons.qrcode,
          color: Color(0xCCFFFFFF),
          size: 20,
        );
    }
  }
}
