import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';

/// Authentic offline vector brand badges for popular Vietnamese & global services.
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
    final base = _brandBgColor(logoKey, colorValue);
    final colors = gradientColors != null && gradientColors!.length >= 2
        ? gradientColors!.map(Color.new).toList()
        : _brandGradient(logoKey, base);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: 0.24),
            blurRadius: 10,
            spreadRadius: -3,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(child: _buildGlyph(size)),
    );
  }

  static Color _brandBgColor(String key, int fallback) => switch (key) {
    'spotify' => const Color(0xFF1DB954),
    'netflix' => const Color(0xFF141414),
    'youtube' => const Color(0xFFFF0000),
    'icloud' => const Color(0xFF0A84FF),
    'apple' => const Color(0xFF1C1C1E),
    'shopee' => const Color(0xFFEE4D2D),
    'lazada' => const Color(0xFF0F146D),
    'uniqlo' => const Color(0xFFE60012),
    'grab' => const Color(0xFF00B14F),
    'xanhsm' => const Color(0xFF00B5AD),
    'highlands' => const Color(0xFFB22830),
    'starbucks' => const Color(0xFF00704A),
    'cgv' => const Color(0xFFE71A0F),
    'momo' => const Color(0xFFA50064),
    'zalopay' => const Color(0xFF0068FF),
    'vcb' => const Color(0xFF007B40),
    'tcb' => const Color(0xFFE11D48),
    'mb' => const Color(0xFF1D4ED8),
    'acb' => const Color(0xFF0284C7),
    'tpbank' => const Color(0xFF7C3AED),
    'vpbank' => const Color(0xFF15803D),
    'ai' => const Color(0xFF10A37F),
    _ => Color(fallback),
  };

  static List<Color> _brandGradient(String key, Color base) => switch (key) {
    'icloud' => const [Color(0xFF5AC8FA), Color(0xFF007AFF)],
    'spotify' => const [Color(0xFF1ED760), Color(0xFF159B43)],
    'shopee' => const [Color(0xFFFF6633), Color(0xFFEE4D2D)],
    'momo' => const [Color(0xFFD82D8B), Color(0xFFA50064)],
    'vcb' => const [Color(0xFF00914C), Color(0xFF006133)],
    _ => [base, Color.lerp(base, Colors.black, 0.14) ?? base],
  };

  Widget _buildGlyph(double s) {
    final gSize = s * 0.6;
    switch (logoKey) {
      case 'spotify':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _SpotifyLogoPainter(),
        );
      case 'netflix':
        return CustomPaint(
          size: Size(gSize * 0.72, gSize),
          painter: _NetflixLogoPainter(),
        );
      case 'youtube':
        return CustomPaint(
          size: Size(gSize * 1.05, gSize * 0.75),
          painter: _YouTubeLogoPainter(),
        );
      case 'icloud':
        return CustomPaint(
          size: Size(gSize * 1.05, gSize * 0.8),
          painter: _ICloudLogoPainter(),
        );
      case 'apple':
        return CustomPaint(
          size: Size(gSize * 0.85, gSize),
          painter: _AppleLogoPainter(),
        );
      case 'shopee':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _ShopeeLogoPainter(),
        );
      case 'lazada':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _LazadaLogoPainter(),
        );
      case 'grab':
        return CustomPaint(
          size: Size(s * 0.78, s * 0.44),
          painter: _GrabWordmarkPainter(),
        );
      case 'highlands':
        return CustomPaint(
          size: Size(gSize * 1.08, gSize * 0.84),
          painter: _HighlandsLogoPainter(),
        );
      case 'starbucks':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _StarbucksLogoPainter(),
        );
      case 'uniqlo':
        return CustomPaint(
          size: Size(gSize * 0.96, gSize * 0.96),
          painter: _UniqloLogoPainter(),
        );
      case 'cgv':
        return CustomPaint(
          size: Size(s * 0.76, s * 0.56),
          painter: _CgvLogoPainter(),
        );
      case 'momo':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _MomoLogoPainter(),
        );
      case 'zalopay':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _ZaloPayLogoPainter(),
        );
      case 'vcb':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _VcbLogoPainter(),
        );
      case 'tcb':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _TcbLogoPainter(),
        );
      case 'ai':
        return CustomPaint(
          size: Size(gSize, gSize),
          painter: _SparkleLogoPainter(),
        );
      case 'xanhsm':
        return const Text(
          'GSM',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        );
      case 'homeRent':
        return const Icon(
          CupertinoIcons.house_fill,
          color: Colors.white,
          size: 20,
        );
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
      case 'health':
        return const Icon(
          CupertinoIcons.heart_fill,
          color: Colors.white,
          size: 19,
        );
      case 'education':
        return const Icon(
          CupertinoIcons.book_fill,
          color: Colors.white,
          size: 19,
        );
      case 'family':
        return const Icon(
          CupertinoIcons.person_2_fill,
          color: Colors.white,
          size: 20,
        );
      case 'invest':
        return const Icon(
          CupertinoIcons.graph_square_fill,
          color: Colors.white,
          size: 20,
        );
      case 'gift':
        return const Icon(
          CupertinoIcons.gift_fill,
          color: Colors.white,
          size: 19,
        );
      case 'transfer':
        return const Icon(
          CupertinoIcons.arrow_right_arrow_left,
          color: Colors.white,
          size: 19,
        );
      case 'other':
        return const Icon(
          CupertinoIcons.square_grid_2x2_fill,
          color: Colors.white,
          size: 19,
        );
      case 'mb':
        return const Text(
          'MB',
          style: TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        );
      case 'acb':
        return const Text(
          'ACB',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        );
      case 'tpbank':
        return const Text(
          'TPB',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        );
      case 'vpbank':
        return const Text(
          'VPB',
          style: TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
          ),
        );
      case 'star':
        return const Icon(
          CupertinoIcons.star_fill,
          color: Colors.white,
          size: 19,
        );
      case 'airplane':
        return const Icon(
          CupertinoIcons.airplane,
          color: Colors.white,
          size: 20,
        );
      case 'paw':
        return const Icon(
          CupertinoIcons.paw,
          color: Colors.white,
          size: 19,
        );
      case 'briefcase':
        return const Icon(
          CupertinoIcons.briefcase_fill,
          color: Colors.white,
          size: 19,
        );
      case 'music':
        return const Icon(
          CupertinoIcons.music_note_2,
          color: Colors.white,
          size: 19,
        );
      case 'game':
        return const Icon(
          CupertinoIcons.game_controller_solid,
          color: Colors.white,
          size: 19,
        );
      case 'wrench':
        return const Icon(
          CupertinoIcons.wrench_fill,
          color: Colors.white,
          size: 19,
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

class _SpotifyLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    p.strokeWidth = w * 0.13;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.1, h * 0.32)
        ..quadraticBezierTo(w * 0.52, h * 0.16, w * 0.9, h * 0.37),
      p,
    );
    p.strokeWidth = w * 0.11;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.17, h * 0.54)
        ..quadraticBezierTo(w * 0.52, h * 0.41, w * 0.84, h * 0.58),
      p,
    );
    p.strokeWidth = w * 0.095;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.24, h * 0.74)
        ..quadraticBezierTo(w * 0.52, h * 0.65, w * 0.77, h * 0.78),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NetflixLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Left vertical bar (darker red)
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w * 0.32, h),
      Paint()..color = const Color(0xFFB1060F),
    );
    // Right vertical bar (darker red)
    canvas.drawRect(
      Rect.fromLTWH(w * 0.68, 0, w * 0.32, h),
      Paint()..color = const Color(0xFFB1060F),
    );
    // Bright crimson diagonal ribbon
    final ribbon = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.32, 0)
      ..lineTo(w, h)
      ..lineTo(w * 0.68, h)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = const Color(0xFFE50914));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _YouTubeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, w, h),
        Radius.circular(h * 0.32),
      ),
      Paint()..color = Colors.white,
    );
    final play = Path()
      ..moveTo(w * 0.4, h * 0.27)
      ..lineTo(w * 0.68, h * 0.5)
      ..lineTo(w * 0.4, h * 0.73)
      ..close();
    canvas.drawPath(play, Paint()..color = const Color(0xFFFF0000));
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

class _AppleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()..color = Colors.white;
    // Leaf
    final leaf = Path()
      ..moveTo(w * 0.5, h * 0.22)
      ..quadraticBezierTo(w * 0.52, h * 0.04, w * 0.72, h * 0.02)
      ..quadraticBezierTo(w * 0.72, h * 0.2, w * 0.5, h * 0.22)
      ..close();
    canvas.drawPath(leaf, p);
    // Body with signature right bite
    canvas.saveLayer(Rect.fromLTWH(0, 0, w, h), Paint());
    final body = Path()
      ..moveTo(w * 0.5, h * 0.3)
      ..cubicTo(w * 0.26, h * 0.2, w * 0.05, h * 0.38, w * 0.08, h * 0.64)
      ..cubicTo(w * 0.12, h * 0.88, w * 0.3, h * 1.0, w * 0.43, h * 0.94)
      ..quadraticBezierTo(w * 0.5, h * 0.9, w * 0.57, h * 0.94)
      ..cubicTo(w * 0.7, h * 1.0, w * 0.88, h * 0.88, w * 0.92, h * 0.64)
      ..cubicTo(w * 0.95, h * 0.38, w * 0.74, h * 0.2, w * 0.5, h * 0.3)
      ..close();
    canvas.drawPath(body, p);
    canvas.drawCircle(
      Offset(w * 0.96, h * 0.53),
      w * 0.22,
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ShopeeLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Bag handle
    canvas.drawArc(
      Rect.fromLTWH(w * 0.28, h * 0.04, w * 0.44, h * 0.38),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.09
        ..strokeCap = StrokeCap.round,
    );
    // Bag body
    final bag = Path()
      ..moveTo(w * 0.12, h * 0.26)
      ..lineTo(w * 0.88, h * 0.26)
      ..lineTo(w * 0.83, h * 0.94)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w * 0.76, h * 0.98)
      ..lineTo(w * 0.24, h * 0.98)
      ..quadraticBezierTo(w * 0.18, h * 0.98, w * 0.17, h * 0.94)
      ..close();
    canvas.drawPath(bag, Paint()..color = Colors.white);

    // Signature 'S' letter
    final tp = TextPainter(
      text: TextSpan(
        text: 'S',
        style: TextStyle(
          color: const Color(0xFFEE4D2D),
          fontSize: h * 0.5,
          fontWeight: FontWeight.w800,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(w * 0.5 - tp.width / 2, h * 0.62 - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LazadaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Left facet
    final left = Path()
      ..moveTo(w * 0.5, h * 0.92)
      ..lineTo(w * 0.1, h * 0.45)
      ..lineTo(w * 0.28, h * 0.16)
      ..lineTo(w * 0.5, h * 0.34)
      ..close();
    canvas.drawPath(left, Paint()..color = const Color(0xFFFF6B00));
    // Right facet
    final right = Path()
      ..moveTo(w * 0.5, h * 0.92)
      ..lineTo(w * 0.9, h * 0.45)
      ..lineTo(w * 0.72, h * 0.16)
      ..lineTo(w * 0.5, h * 0.34)
      ..close();
    canvas.drawPath(right, Paint()..color = const Color(0xFFFF007A));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GrabWordmarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(
        text: 'Grab',
        style: TextStyle(
          color: Colors.white,
          fontSize: size.height * 0.72,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: -0.6,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HighlandsLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Iconic Highlands cream oval crest with highland mountain + coffee waves
    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.08, w * 0.92, h * 0.84),
      Paint()
        ..color = const Color(0xFFFDF3DC)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final mountain = Path()
      ..moveTo(w * 0.16, h * 0.62)
      ..quadraticBezierTo(w * 0.38, h * 0.24, w * 0.52, h * 0.52)
      ..quadraticBezierTo(w * 0.66, h * 0.3, w * 0.84, h * 0.62)
      ..close();
    canvas.drawPath(mountain, Paint()..color = const Color(0xFFFDF3DC));
    canvas.drawLine(
      Offset(w * 0.22, h * 0.74),
      Offset(w * 0.78, h * 0.74),
      Paint()
        ..color = const Color(0xFFFDF3DC)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarbucksLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // 5-point crown star
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r * 0.64 : r * 0.28;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(c.dx + math.cos(angle) * rad, c.dy + math.sin(angle) * rad);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UniqloLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    void paintLine(String text, double yFactor) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: Colors.white,
            fontSize: size.height * 0.36,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.0,
            height: 1.0,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, size.height * yFactor - tp.height / 2),
      );
    }

    paintLine('UNI', 0.3);
    paintLine('QLO', 0.72);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CgvLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Classic CGV curved top arch + bold letters
    canvas.drawArc(
      Rect.fromLTWH(size.width * 0.12, 0, size.width * 0.76, size.height * 0.44),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'CGV',
        style: TextStyle(
          color: Colors.white,
          fontSize: size.height * 0.52,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset((size.width - tp.width) / 2, size.height * 0.58 - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MomoLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Iconic 2x2 MoMo grid ('m' + 'o' / 'm' + 'o')
    canvas.drawCircle(Offset(w * 0.74, h * 0.28), w * 0.14, p);
    canvas.drawCircle(Offset(w * 0.74, h * 0.72), w * 0.14, p);
    void drawM(double topY) {
      final path = Path()
        ..moveTo(w * 0.12, topY + h * 0.28)
        ..lineTo(w * 0.12, topY + h * 0.08)
        ..quadraticBezierTo(w * 0.22, topY, w * 0.3, topY + h * 0.14)
        ..quadraticBezierTo(w * 0.38, topY, w * 0.48, topY + h * 0.08)
        ..lineTo(w * 0.48, topY + h * 0.28);
      canvas.drawPath(path, p);
    }

    drawM(h * 0.12);
    drawM(h * 0.56);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ZaloPayLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.2, h * 0.22)
        ..lineTo(w * 0.8, h * 0.22)
        ..lineTo(w * 0.2, h * 0.78)
        ..lineTo(w * 0.8, h * 0.78),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.15
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _VcbLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Vietcombank iconic angled green-lime twin wing V-heart
    final path = Path()
      ..moveTo(w * 0.14, h * 0.26)
      ..quadraticBezierTo(w * 0.36, h * 0.1, w * 0.5, h * 0.4)
      ..quadraticBezierTo(w * 0.64, h * 0.1, w * 0.86, h * 0.26)
      ..lineTo(w * 0.5, h * 0.88)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFB4F272));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TcbLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Techcombank iconic twin interlocking diamonds
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeJoin = StrokeJoin.miter;
    Path diamond(double cx) => Path()
      ..moveTo(cx, h * 0.18)
      ..lineTo(cx + w * 0.24, h * 0.5)
      ..lineTo(cx, h * 0.82)
      ..lineTo(cx - w * 0.24, h * 0.5)
      ..close();
    canvas.drawPath(diamond(w * 0.37), p);
    canvas.drawPath(diamond(w * 0.63), p);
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
