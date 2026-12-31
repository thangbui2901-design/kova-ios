import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';

/// Apple app-icon squircle with authentic merchant brand marks & SF-style glyphs.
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

  @override
  Widget build(BuildContext context) {
    final base = Color(colorValue);
    final colors = gradientColors != null && gradientColors!.length >= 2
        ? gradientColors!.map(Color.new).toList()
        : [base, base.withValues(alpha: 0.86)];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: 0.28),
            blurRadius: 12,
            spreadRadius: -3,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(child: _buildGlyph()),
    );
  }

  Widget _buildGlyph() {
    switch (logoKey) {
      case 'uniqlo':
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'UNI',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                height: 1.0,
                letterSpacing: 0.6,
              ),
            ),
            SizedBox(height: 1),
            Text(
              'QLO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                height: 1.0,
                letterSpacing: 0.6,
              ),
            ),
          ],
        );
      case 'grab':
        return const Text(
          'Grab',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        );
      case 'cgv':
        return const Text(
          'CGV',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
          ),
        );
      case 'spotify':
        return CustomPaint(
          size: const Size(22, 22),
          painter: _SpotifyWavePainter(),
        );
      case 'icloud':
        return const Icon(
          CupertinoIcons.cloud_fill,
          color: Colors.white,
          size: 22,
        );
      case 'homeRent':
        return const Icon(
          CupertinoIcons.house_fill,
          color: Colors.white,
          size: 20,
        );
      case 'highlands':
        return const Icon(Icons.coffee_rounded, color: Colors.white, size: 20);
      case 'food':
        return const Icon(
          Icons.restaurant_rounded,
          color: Colors.white,
          size: 20,
        );
      case 'evn':
        return const Icon(
          CupertinoIcons.bolt_fill,
          color: Colors.white,
          size: 21,
        );
      case 'cart':
        return const Icon(
          CupertinoIcons.cart_fill,
          color: Colors.white,
          size: 20,
        );
      case 'fuel':
        return const Icon(
          Icons.local_gas_station_rounded,
          color: Colors.white,
          size: 20,
        );
      case 'salary':
        return const Icon(
          Icons.account_balance_rounded,
          color: Colors.white,
          size: 20,
        );
      default:
        return const Icon(
          CupertinoIcons.bag_fill,
          color: Colors.white,
          size: 20,
        );
    }
  }
}

class _SpotifyWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    p.strokeWidth = 2.4;
    final path1 = Path()
      ..moveTo(w * 0.16, h * 0.34)
      ..quadraticBezierTo(w * 0.52, h * 0.2, w * 0.86, h * 0.38);
    canvas.drawPath(path1, p);

    p.strokeWidth = 2.1;
    final path2 = Path()
      ..moveTo(w * 0.22, h * 0.54)
      ..quadraticBezierTo(w * 0.52, h * 0.42, w * 0.8, h * 0.58);
    canvas.drawPath(path2, p);

    p.strokeWidth = 1.8;
    final path3 = Path()
      ..moveTo(w * 0.28, h * 0.72)
      ..quadraticBezierTo(w * 0.52, h * 0.64, w * 0.74, h * 0.76);
    canvas.drawPath(path3, p);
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
      angle: 1.5708,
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
