import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Frameless animated Kova wallet-coin-leaves vector crest matching the user's
/// Light Cream/Forest-Green & Dark Deep-Forest/Mint icon artwork.
class KovaBrandLogo extends StatelessWidget {
  const KovaBrandLogo({
    super.key,
    required this.isDark,
    this.size = 132,
    this.progress = 1.0,
  });

  final bool isDark;
  final double size;

  /// Normalized entrance timeline `0.0 -> 1.0` driving sequential part animations:
  /// wallet pop -> coin drop -> sparkle rays burst -> two leaves unfurl.
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KovaLogoPainter(isDark: isDark, t: progress.clamp(0.0, 1.0)),
      ),
    );
  }
}

class _KovaLogoPainter extends CustomPainter {
  const _KovaLogoPainter({required this.isDark, required this.t});

  final bool isDark;
  final double t;

  double _seg(double start, double end) {
    if (t <= start) return 0;
    if (t >= end) return 1;
    return (t - start) / (end - start);
  }

  double _easeOutCubic(double x) => 1 - math.pow(1 - x, 3).toDouble();

  double _easeOutBack(double x, [double s = 1.55]) {
    final p = x - 1;
    return 1 + (s + 1) * p * p * p + s * p * p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 120.0;
    canvas.save();
    canvas.scale(scale, scale);

    final swooshFill =
        isDark ? const Color(0xFFC8F4D4) : const Color(0xFF69BE86);
    final walletLip =
        isDark ? const Color(0xFFA5EBB8) : const Color(0xFF2E7D54);
    final claspFill =
        isDark ? const Color(0xFF0D3822) : const Color(0xFF10492F);
    final claspDot =
        isDark ? const Color(0xFF8CE0A5) : const Color(0xFFFEFBF3);
    final leafLFill =
        isDark ? const Color(0xFF58BE7E) : const Color(0xFF6EC088);

    // 1. Left Leaf (0.38 -> 0.88)
    final pLeafL = _seg(0.38, 0.88);
    if (pLeafL > 0) {
      final s = _easeOutBack(pLeafL, 1.6);
      final rot = (1 - _easeOutCubic(pLeafL)) * 0.42;
      canvas.save();
      canvas.translate(80, 48);
      canvas.rotate(rot);
      canvas.scale(s, s);
      canvas.translate(-80, -48);
      final path = Path()
        ..moveTo(80, 48)
        ..cubicTo(65, 44, 62, 29, 66, 20)
        ..cubicTo(78, 23, 84, 36, 80, 48)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = leafLFill.withValues(alpha: pLeafL.clamp(0.0, 1.0)),
      );
      canvas.restore();
    }

    // 2. Right Leaf (0.46 -> 0.96)
    final pLeafR = _seg(0.46, 0.96);
    if (pLeafR > 0) {
      final s = _easeOutBack(pLeafR, 1.6);
      final rot = -(1 - _easeOutCubic(pLeafR)) * 0.44;
      canvas.save();
      canvas.translate(79, 51);
      canvas.rotate(rot);
      canvas.scale(s, s);
      canvas.translate(-79, -51);
      final path = Path()
        ..moveTo(79, 51)
        ..cubicTo(80, 35, 92, 26, 105, 27)
        ..cubicTo(105, 41, 95, 51, 79, 51)
        ..close();
      final leafPaint = Paint();
      if (isDark) {
        leafPaint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9BEAB2), Color(0xFF439E68)],
        ).createShader(const Rect.fromLTWH(78, 22, 28, 30));
      } else {
        leafPaint.color = const Color(0xFF175B3A);
      }
      leafPaint.color = leafPaint.color.withValues(
        alpha: pLeafR.clamp(0.0, 1.0),
      );
      canvas.drawPath(path, leafPaint);
      canvas.restore();
    }

    // 3. Two Golden Sparkle Rays (0.42 -> 0.84)
    final pRays = _seg(0.42, 0.84);
    if (pRays > 0) {
      final s = _easeOutBack(pRays, 1.8);
      final dx = (1 - _easeOutCubic(pRays)) * 6;
      final dy = (1 - _easeOutCubic(pRays)) * 6;
      canvas.save();
      canvas.translate(36 + dx, 46 + dy);
      canvas.scale(s, s);
      canvas.translate(-36, -46);
      final rayPaint = Paint()
        ..color = const Color(0xFFF7B742).withValues(alpha: pRays);

      canvas.save();
      canvas.translate(29, 27);
      canvas.rotate(-28 * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 6.2, 14),
          const Radius.circular(3.1),
        ),
        rayPaint,
      );
      canvas.restore();

      canvas.save();
      canvas.translate(19, 42);
      canvas.rotate(-60 * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(0, 0, 6, 13),
          const Radius.circular(3),
        ),
        rayPaint,
      );
      canvas.restore();
      canvas.restore();
    }

    // 4. Golden '$' Coin Dropping into Wallet Pocket (0.22 -> 0.78)
    final pCoin = _seg(0.22, 0.78);
    if (pCoin > 0) {
      final dropY = (1 - _easeOutBack(pCoin, 1.35)) * -26;
      final coinScale = 0.84 + 0.16 * _easeOutCubic(pCoin);
      canvas.save();
      canvas.translate(56, 56 + dropY);
      canvas.scale(coinScale, coinScale);
      canvas.translate(-56, -56);

      final coinPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFCD068), Color(0xFFF3A932)],
        ).createShader(const Rect.fromLTWH(36, 36, 40, 40));
      canvas.drawCircle(const Offset(56, 56), 20.5, coinPaint);

      // Subtle inner specular arc on coin
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xD9FDE59B);
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(56, 56), radius: 16.5),
        math.pi * 1.08,
        math.pi * 0.52,
        false,
        arcPaint,
      );

      // Crisp white '$' glyph
      final tp = TextPainter(
        text: const TextSpan(
          text: r'$',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(56 - tp.width / 2, 56 - tp.height / 2));

      canvas.restore();
    }

    // 5. Wallet Body + Curved Ribbon + True Transparent Cutout Clasp (0.04 -> 0.56)
    final pWallet = _seg(0.04, 0.56);
    if (pWallet > 0) {
      final eased = _easeOutCubic(pWallet);
      final dy = (1 - eased) * 14;
      final sc = 0.88 + 0.12 * eased;

      canvas.save();
      canvas.translate(58, 99 + dy);
      canvas.scale(sc, sc);
      canvas.translate(-58, -99);

      // Bottom curved swoosh ribbon
      final swoosh = Path()
        ..moveTo(31, 58)
        ..cubicTo(14, 68, 13, 91, 32, 99)
        ..cubicTo(52, 107, 78, 100, 89, 89)
        ..cubicTo(69, 97, 42, 95, 31, 82)
        ..cubicTo(23, 73, 24, 64, 31, 58)
        ..close();
      canvas.drawPath(
        swoosh,
        Paint()..color = swooshFill.withValues(alpha: pWallet.clamp(0.0, 1.0)),
      );

      // Wallet main body with real transparent cutout for clasp notch
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 120, 120), Paint());
      final walletPath = Path()
        ..moveTo(27, 65)
        ..cubicTo(27, 59, 46, 56, 77, 50)
        ..cubicTo(88, 48, 95, 53, 95, 62)
        ..lineTo(95, 83)
        ..cubicTo(95, 93, 86, 99, 73, 99)
        ..lineTo(49, 99)
        ..cubicTo(33, 99, 25, 87, 27, 65)
        ..close();

      final walletPaint = Paint();
      if (isDark) {
        walletPaint.shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7AD49B), Color(0xFF35945E)],
        ).createShader(const Rect.fromLTWH(25, 48, 70, 52));
      } else {
        walletPaint.color = const Color(0xFF145C3B);
      }
      canvas.drawPath(walletPath, walletPaint);

      // Subtle lip highlight
      final lipPath = Path()
        ..moveTo(31, 64)
        ..cubicTo(47, 60, 66, 56, 86, 52);
      canvas.drawPath(
        lipPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = walletLip.withValues(alpha: 0.75),
      );

      // Clear cutout around clasp so background breathes through naturally
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(70, 66, 32, 20),
          const Radius.circular(10),
        ),
        Paint()..blendMode = BlendMode.clear,
      );
      canvas.restore();

      // Clasp pill & dot
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(73, 69, 26, 14),
          const Radius.circular(7),
        ),
        Paint()..color = claspFill,
      );
      canvas.drawCircle(const Offset(80.5, 76), 3.4, Paint()..color = claspDot);

      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KovaLogoPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.t != t;
}
