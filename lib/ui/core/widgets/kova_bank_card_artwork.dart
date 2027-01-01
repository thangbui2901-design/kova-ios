import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/finance_models.dart';

/// Sculpted 3D metallic relief motif derived from each bank's signature logo.
enum BankReliefMotif {
  starPetals,
  twinWing,
  twinDiamonds,
  concentricArcs,
  diamondFacets,
  flowerBlossom,
  waveRibbons,
  roundedSquares,
  speedChevrons,
  minimalOrb,
}

/// Official metadata & Platinum 3D card design spec for 22 Vietnamese banks & e-wallets.
@immutable
class KovaBankSpec {
  const KovaBankSpec({
    required this.id,
    required this.name,
    required this.shortName,
    required this.defaultLabel,
    required this.defaultNetwork,
    required this.brandColor,
    required this.cardGradient,
    required this.reliefTop,
    required this.reliefSide,
    required this.reliefRim,
    required this.motif,
    required this.aliases,
    this.hasAssetLogo = true,
  });

  final String id;
  final String name;
  final String shortName;
  final String defaultLabel;
  final CardNetwork defaultNetwork;
  final int brandColor;
  final List<int> cardGradient;
  final int reliefTop;
  final int reliefSide;
  final int reliefRim;
  final BankReliefMotif motif;
  final List<String> aliases;
  final bool hasAssetLogo;

  String get assetPath => 'assets/banks/$id.png';

  static const List<KovaBankSpec> catalog = [
    KovaBankSpec(
      id: 'mb',
      name: 'MB Bank',
      shortName: 'MB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF141E2F,
      cardGradient: [0xFF283449, 0xFF182233, 0xFF0E1522],
      reliefTop: 0xFF253247,
      reliefSide: 0xFF090E18,
      reliefRim: 0xFF64799C,
      motif: BankReliefMotif.starPetals,
      aliases: ['mb bank', 'mbbank', 'mb', 'quân đội'],
    ),
    KovaBankSpec(
      id: 'vcb',
      name: 'Vietcombank',
      shortName: 'VCB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF0A4D33,
      cardGradient: [0xFF164731, 0xFF0C2D1F, 0xFF071B12],
      reliefTop: 0xFF184A34,
      reliefSide: 0xFF06160F,
      reliefRim: 0xFF56A37D,
      motif: BankReliefMotif.twinWing,
      aliases: ['vietcombank', 'vcb'],
    ),
    KovaBankSpec(
      id: 'tcb',
      name: 'Techcombank',
      shortName: 'TCB',
      defaultLabel: 'Priority Debit',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF881337,
      cardGradient: [0xFF3E1922, 0xFF240D13, 0xFF13060A],
      reliefTop: 0xFF3C1922,
      reliefSide: 0xFF100407,
      reliefRim: 0xFFA84C63,
      motif: BankReliefMotif.twinDiamonds,
      aliases: ['techcombank', 'tcb'],
    ),
    KovaBankSpec(
      id: 'acb',
      name: 'ACB',
      shortName: 'ACB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF0E4B8A,
      cardGradient: [0xFF173D6E, 0xFF0D264A, 0xFF07162E],
      reliefTop: 0xFF194072,
      reliefSide: 0xFF061224,
      reliefRim: 0xFF5D96D8,
      motif: BankReliefMotif.concentricArcs,
      aliases: ['acb', 'á châu'],
    ),
    KovaBankSpec(
      id: 'tpbank',
      name: 'TPBank',
      shortName: 'TPB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF5B21B6,
      cardGradient: [0xFF36205E, 0xFF21123C, 0xFF120923],
      reliefTop: 0xFF392363,
      reliefSide: 0xFF110820,
      reliefRim: 0xFF9B79D9,
      motif: BankReliefMotif.diamondFacets,
      aliases: ['tpbank', 'tpb', 'tiên phong'],
    ),
    KovaBankSpec(
      id: 'vpbank',
      name: 'VPBank',
      shortName: 'VPB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.mastercard,
      brandColor: 0xFF0F6A3B,
      cardGradient: [0xFF154533, 0xFF0B2A1E, 0xFF061811],
      reliefTop: 0xFF174936,
      reliefSide: 0xFF05140E,
      reliefRim: 0xFF52AF84,
      motif: BankReliefMotif.flowerBlossom,
      aliases: ['vpbank', 'vpb', 'việt nam thịnh vượng'],
    ),
    KovaBankSpec(
      id: 'bidv',
      name: 'BIDV',
      shortName: 'BIDV',
      defaultLabel: 'Smart Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF0E5A5C,
      cardGradient: [0xFF14484B, 0xFF0B2C2F, 0xFF06191B],
      reliefTop: 0xFF174C50,
      reliefSide: 0xFF051416,
      reliefRim: 0xFF58A8AC,
      motif: BankReliefMotif.flowerBlossom,
      aliases: ['bidv'],
    ),
    KovaBankSpec(
      id: 'vtb',
      name: 'VietinBank',
      shortName: 'VTB',
      defaultLabel: 'Eliv3 Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF154B8A,
      cardGradient: [0xFF1B3A63, 0xFF0F2442, 0xFF081427],
      reliefTop: 0xFF1E3E68,
      reliefSide: 0xFF071121,
      reliefRim: 0xFF6897D1,
      motif: BankReliefMotif.twinWing,
      aliases: ['vietinbank', 'vietin', 'vtb', 'ctg'],
    ),
    KovaBankSpec(
      id: 'vib',
      name: 'VIB',
      shortName: 'VIB',
      defaultLabel: 'Online Plus',
      defaultNetwork: CardNetwork.mastercard,
      brandColor: 0xFF1E3A8A,
      cardGradient: [0xFF213159, 0xFF131E3A, 0xFF0A1124],
      reliefTop: 0xFF253763,
      reliefSide: 0xFF090F20,
      reliefRim: 0xFF708ED4,
      motif: BankReliefMotif.waveRibbons,
      aliases: ['vib', 'quốc tế'],
    ),
    KovaBankSpec(
      id: 'momo',
      name: 'MoMo',
      shortName: 'MoMo',
      defaultLabel: 'Ví điện tử',
      defaultNetwork: CardNetwork.ewallet,
      brandColor: 0xFFA50064,
      cardGradient: [0xFF52183C, 0xFF330D25, 0xFF1C0614],
      reliefTop: 0xFF581B41,
      reliefSide: 0xFF170410,
      reliefRim: 0xFFC86CA4,
      motif: BankReliefMotif.roundedSquares,
      aliases: ['momo', 'ví momo'],
    ),
    KovaBankSpec(
      id: 'zalopay',
      name: 'ZaloPay',
      shortName: 'ZLP',
      defaultLabel: 'Ví điện tử',
      defaultNetwork: CardNetwork.ewallet,
      brandColor: 0xFF0068FF,
      cardGradient: [0xFF153B6E, 0xFF0C254A, 0xFF06152B],
      reliefTop: 0xFF184178,
      reliefSide: 0xFF051123,
      reliefRim: 0xFF5EA0F0,
      motif: BankReliefMotif.speedChevrons,
      aliases: ['zalopay', 'zlp'],
    ),
    KovaBankSpec(
      id: 'vtlmoney',
      name: 'Viettel Money',
      shortName: 'VTL',
      defaultLabel: 'Ví điện tử',
      defaultNetwork: CardNetwork.ewallet,
      brandColor: 0xFFCC002B,
      cardGradient: [0xFF471522, 0xFF2B0B14, 0xFF18050A],
      reliefTop: 0xFF4D1826,
      reliefSide: 0xFF140409,
      reliefRim: 0xFFC45C73,
      motif: BankReliefMotif.speedChevrons,
      aliases: ['viettel money', 'viettelpay', 'vtlmoney'],
    ),
    KovaBankSpec(
      id: 'sacombank',
      name: 'Sacombank',
      shortName: 'STB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF164E96,
      cardGradient: [0xFF1B3C69, 0xFF0F2442, 0xFF081426],
      reliefTop: 0xFF1E4170,
      reliefSide: 0xFF071121,
      reliefRim: 0xFF6B9AD6,
      motif: BankReliefMotif.waveRibbons,
      aliases: ['sacombank', 'stb'],
    ),
    KovaBankSpec(
      id: 'agribank',
      name: 'Agribank',
      shortName: 'AGRI',
      defaultLabel: 'Plus Success',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF8C1D2E,
      cardGradient: [0xFF451921, 0xFF2B0E14, 0xFF18070A],
      reliefTop: 0xFF4B1C24,
      reliefSide: 0xFF140508,
      reliefRim: 0xFFB86371,
      motif: BankReliefMotif.starPetals,
      aliases: ['agribank', 'agri'],
    ),
    KovaBankSpec(
      id: 'hdbank',
      name: 'HDBank',
      shortName: 'HDB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF9E1C22,
      cardGradient: [0xFF441A1D, 0xFF290E11, 0xFF170709],
      reliefTop: 0xFF4A1D21,
      reliefSide: 0xFF140608,
      reliefRim: 0xFFBF666D,
      motif: BankReliefMotif.waveRibbons,
      aliases: ['hdbank', 'hdb'],
    ),
    KovaBankSpec(
      id: 'shb',
      name: 'SHB',
      shortName: 'SHB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.mastercard,
      brandColor: 0xFF9A3412,
      cardGradient: [0xFF3E261A, 0xFF25160E, 0xFF150C07],
      reliefTop: 0xFF442A1D,
      reliefSide: 0xFF120A06,
      reliefRim: 0xFFC48660,
      motif: BankReliefMotif.starPetals,
      aliases: ['shb'],
    ),
    KovaBankSpec(
      id: 'ocb',
      name: 'OCB',
      shortName: 'OCB',
      defaultLabel: 'OMNI Platinum',
      defaultNetwork: CardNetwork.mastercard,
      brandColor: 0xFF166534,
      cardGradient: [0xFF18422B, 0xFF0E291A, 0xFF08170E],
      reliefTop: 0xFF1B4830,
      reliefSide: 0xFF06130B,
      reliefRim: 0xFF63AF85,
      motif: BankReliefMotif.diamondFacets,
      aliases: ['ocb', 'phương đông', 'omni'],
    ),
    KovaBankSpec(
      id: 'msb',
      name: 'MSB',
      shortName: 'MSB',
      defaultLabel: 'M-Pro Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFFB45309,
      cardGradient: [0xFF422417, 0xFF28150D, 0xFF160B07],
      reliefTop: 0xFF49291B,
      reliefSide: 0xFF120905,
      reliefRim: 0xFFC9805D,
      motif: BankReliefMotif.concentricArcs,
      aliases: ['msb', 'maritime'],
    ),
    KovaBankSpec(
      id: 'lpbank',
      name: 'LPBank',
      shortName: 'LPB',
      defaultLabel: 'Debit Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF92400E,
      cardGradient: [0xFF3E2918, 0xFF26180E, 0xFF160E07],
      reliefTop: 0xFF452E1B,
      reliefSide: 0xFF120B06,
      reliefRim: 0xFFC49461,
      motif: BankReliefMotif.flowerBlossom,
      aliases: ['lpbank', 'lpb', 'liên việt', 'lienvietpostbank'],
    ),
    KovaBankSpec(
      id: 'shinhan',
      name: 'Shinhan Bank',
      shortName: 'SHIN',
      defaultLabel: 'Hi-Point Platinum',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF1D4ED8,
      cardGradient: [0xFF1A355E, 0xFF0F213D, 0xFF081326],
      reliefTop: 0xFF1E3C69,
      reliefSide: 0xFF071020,
      reliefRim: 0xFF6B94D4,
      motif: BankReliefMotif.concentricArcs,
      aliases: ['shinhan'],
    ),
    KovaBankSpec(
      id: 'cake',
      name: 'Cake by VPBank',
      shortName: 'CAKE',
      defaultLabel: 'Digital Card',
      defaultNetwork: CardNetwork.mastercard,
      brandColor: 0xFFBE185D,
      cardGradient: [0xFF4A1B3A, 0xFF2E0F24, 0xFF1A0814],
      reliefTop: 0xFF521E40,
      reliefSide: 0xFF160611,
      reliefRim: 0xFFD472B0,
      motif: BankReliefMotif.roundedSquares,
      aliases: ['cake'],
    ),
    KovaBankSpec(
      id: 'timo',
      name: 'Timo Digital',
      shortName: 'TIMO',
      defaultLabel: 'Digital Card',
      defaultNetwork: CardNetwork.visa,
      brandColor: 0xFF6D28D9,
      cardGradient: [0xFF33215C, 0xFF1F133A, 0xFF110A22],
      reliefTop: 0xFF382564,
      reliefSide: 0xFF0E081D,
      reliefRim: 0xFF9F84DE,
      motif: BankReliefMotif.roundedSquares,
      aliases: ['timo'],
    ),
    KovaBankSpec(
      id: 'cash',
      name: 'Tiền mặt',
      shortName: 'TM',
      defaultLabel: 'Ví cá nhân',
      defaultNetwork: CardNetwork.ewallet,
      brandColor: 0xFFB45309,
      cardGradient: [0xFF3D2E1D, 0xFF251B11, 0xFF150F09],
      reliefTop: 0xFF443320,
      reliefSide: 0xFF120C07,
      reliefRim: 0xFFC9A472,
      motif: BankReliefMotif.minimalOrb,
      aliases: ['tiền mặt', 'cash', 'ví cá nhân'],
      hasAssetLogo: false,
    ),
  ];

  /// Looks up a matching bank spec dynamically by wallet name or badge.
  static KovaBankSpec? resolve(String name, {String? badge}) {
    final lower = name.toLowerCase().trim();
    final lowerBadge = (badge ?? '').toLowerCase().trim();
    for (final spec in catalog) {
      if (lower == spec.id || lowerBadge == spec.id) return spec;
      for (final alias in spec.aliases) {
        if (alias.length <= 3) {
          final rx = RegExp('(^|\\b)${RegExp.escape(alias)}(\\b|\$)');
          if (rx.hasMatch(lower) || lowerBadge == alias) return spec;
        } else if (lower.contains(alias)) {
          return spec;
        }
      }
    }
    return null;
  }

  static KovaBankSpec? byId(String id) {
    final lower = id.toLowerCase().trim();
    for (final spec in catalog) {
      if (spec.id == lower) return spec;
    }
    return null;
  }
}

/// Renders an official transparent bank PNG logo from `assets/banks/`.
///
/// When [platinumSilver] is true (default for dark metallic Platinum cards),
/// applies a crisp brushed-silver tint matching Apple Pay / MB Debit Platinum.
class BankLogoImage extends StatelessWidget {
  const BankLogoImage({
    super.key,
    required this.spec,
    this.height = 24,
    this.maxWidth = 96,
    this.platinumSilver = true,
  });

  final KovaBankSpec spec;
  final double height;
  final double maxWidth;
  final bool platinumSilver;

  @override
  Widget build(BuildContext context) {
    if (!spec.hasAssetLogo) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.money_dollar_circle_fill,
            size: height * 0.88,
            color: platinumSilver
                ? const Color(0xFFE8EEF5)
                : Color(spec.brandColor),
          ),
          const SizedBox(width: 6),
          Text(
            spec.name,
            style: TextStyle(
              color: platinumSilver ? const Color(0xFFE8EEF5) : null,
              fontSize: height * 0.62,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ],
      );
    }

    final img = Image.asset(
      spec.assetPath,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => Text(
        spec.shortName,
        style: TextStyle(
          color: platinumSilver
              ? const Color(0xFFE8EEF5)
              : Color(spec.brandColor),
          fontSize: height * 0.66,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: height),
      child: platinumSilver
          ? ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Color(0xFFEAEFF7),
                BlendMode.srcIn,
              ),
              child: img,
            )
          : img,
    );
  }
}

/// Sculpted 3D matte metallic card face with bespoke logo-derived extruded relief blocks.
///
/// Static [CustomPainter] wrapped inside a [RepaintBoundary] so iPhone 7 renders at 60fps.
class BankPlatinumReliefBackdrop extends StatelessWidget {
  const BankPlatinumReliefBackdrop({
    super.key,
    required this.spec,
    this.compact = false,
  });

  final KovaBankSpec? spec;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = spec;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _PlatinumReliefPainter(
          motif: s?.motif ?? BankReliefMotif.minimalOrb,
          topColor: Color(s?.reliefTop ?? 0xFF283449),
          sideColor: Color(s?.reliefSide ?? 0xFF0A0F18),
          rimColor: Color(s?.reliefRim ?? 0xFF6B7F9E),
          compact: compact,
        ),
      ),
    );
  }
}

class _PlatinumReliefPainter extends CustomPainter {
  const _PlatinumReliefPainter({
    required this.motif,
    required this.topColor,
    required this.sideColor,
    required this.rimColor,
    required this.compact,
  });

  final BankReliefMotif motif;
  final Color topColor;
  final Color sideColor;
  final Color rimColor;
  final bool compact;

  /// Draws a single 3D beveled matte metallic extruded shape (shadow + side wall + glossy rim + top face).
  void _drawSculptedBlock(
    Canvas canvas,
    Path shape, {
    double depthY = 12,
    double depthX = 2.5,
  }) {
    final bounds = shape.getBounds();

    // 1. Soft dark ambient drop shadow beneath extrusion
    canvas.save();
    canvas.translate(depthX * 1.6, depthY * 1.55);
    canvas.drawPath(
      shape,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.42)
        ..maskFilter = compact
            ? null
            : const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.restore();

    // 2. Layered vertical beveled metallic wall (4 crisp stacked slices — fast on A10 GPU)
    const steps = 4;
    for (var i = steps; i >= 1; i--) {
      final frac = i / steps;
      canvas.save();
      canvas.translate(depthX * frac, depthY * frac);
      final sideTone = Color.lerp(
        sideColor,
        Color.lerp(topColor, Colors.black, 0.58)!,
        1.0 - frac * 0.7,
      )!;
      canvas.drawPath(shape, Paint()..color = sideTone);
      canvas.restore();
    }

    // 3. Specular vertical highlight streak along left-bottom wall edge
    canvas.save();
    canvas.translate(depthX * 0.55, depthY * 0.55);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 1.1 : 1.7
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            rimColor.withValues(alpha: 0.52),
            Colors.transparent,
            rimColor.withValues(alpha: 0.22),
          ],
        ).createShader(bounds),
    );
    canvas.restore();

    // 4. Matte anodized top face gradient
    canvas.drawPath(
      shape,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(topColor, rimColor, 0.26)!,
            topColor,
            Color.lerp(topColor, sideColor, 0.38)!,
          ],
        ).createShader(bounds),
    );

    // 5. Hairline machined top bevel highlight
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = compact ? 0.75 : 1.05
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            rimColor.withValues(alpha: 0.55),
            rimColor.withValues(alpha: 0.08),
            rimColor.withValues(alpha: 0.26),
          ],
        ).createShader(bounds),
    );
  }

  /// Creates a tapered teardrop/capsule petal matching MB Bank's iconic Platinum Debit 3D blocks.
  Path _taperedPetal({
    required Offset origin,
    required double length,
    required double rStart,
    required double rEnd,
    required double angleRad,
  }) {
    final p = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: rStart));
    final body = Path()
      ..moveTo(0, -rStart)
      ..lineTo(length, -rEnd)
      ..arcToPoint(
        Offset(length, rEnd),
        radius: Radius.circular(rEnd),
        clockwise: true,
      )
      ..lineTo(0, rStart)
      ..arcToPoint(
        Offset(0, -rStart),
        radius: Radius.circular(rStart),
        clockwise: true,
      )
      ..close();
    final combined = Path.combine(PathOperation.union, p, body);
    final m = Matrix4.identity()
      ..translateByDouble(origin.dx, origin.dy, 0, 1)
      ..rotateZ(angleRad);
    return combined.transform(m.storage);
  }

  Path _roundedPoly(List<Offset> pts, {double cornerRadius = 10}) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final prev = pts[(i - 1 + pts.length) % pts.length];
      final curr = pts[i];
      final next = pts[(i + 1) % pts.length];
      final v1 = prev - curr;
      final v2 = next - curr;
      final d1 = v1.distance;
      final d2 = v2.distance;
      final r = math.min(cornerRadius, math.min(d1, d2) * 0.42);
      final p1 = curr + (v1 / (d1 == 0 ? 1 : d1)) * r;
      final p2 = curr + (v2 / (d2 == 0 ? 1 : d2)) * r;
      if (i == 0) {
        path.moveTo(p1.dx, p1.dy);
      } else {
        path.lineTo(p1.dx, p1.dy);
      }
      path.quadraticBezierTo(curr.dx, curr.dy, p2.dx, p2.dy);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final d = compact ? 5.5 : 11.5;

    // Subtle soft ambient top-left metallic sheen across the card face
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.55, -0.7),
          radius: 1.15,
          colors: [
            rimColor.withValues(alpha: 0.16),
            Colors.transparent,
          ],
        ).createShader(Offset.zero & size),
    );

    switch (motif) {
      case BankReliefMotif.starPetals:
        // Directly mirrors MB Bank Visa Debit Platinum 3D floating capsule rays!
        _drawSculptedBlock(
          canvas,
          _taperedPetal(
            origin: Offset(w * 0.46, -h * 0.04),
            length: w * 0.24,
            rStart: h * 0.105,
            rEnd: h * 0.072,
            angleRad: 1.48,
          ),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _taperedPetal(
            origin: Offset(w * 0.62, h * 0.10),
            length: w * 0.30,
            rStart: h * 0.095,
            rEnd: h * 0.068,
            angleRad: -0.42,
          ),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _taperedPetal(
            origin: Offset(w * 0.26, h * 0.36),
            length: w * 0.34,
            rStart: h * 0.11,
            rEnd: h * 0.065,
            angleRad: 0.40,
          ),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _taperedPetal(
            origin: Offset(w * 0.54, h * 0.72),
            length: w * 0.35,
            rStart: h * 0.115,
            rEnd: h * 0.075,
            angleRad: -0.32,
          ),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _taperedPetal(
            origin: Offset(w * 0.96, h * 0.38),
            length: w * 0.22,
            rStart: h * 0.10,
            rEnd: h * 0.068,
            angleRad: 1.32,
          ),
          depthY: d,
        );

      case BankReliefMotif.twinWing:
        // Sculpted angled V-wings (Vietcombank / VietinBank)
        _drawSculptedBlock(
          canvas,
          _roundedPoly([
            Offset(w * 0.30, h * 0.22),
            Offset(w * 0.52, h * 0.16),
            Offset(w * 0.66, h * 0.74),
            Offset(w * 0.46, h * 0.80),
          ], cornerRadius: 16),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _roundedPoly([
            Offset(w * 0.66, h * 0.14),
            Offset(w * 0.88, h * 0.22),
            Offset(w * 0.72, h * 0.82),
            Offset(w * 0.54, h * 0.74),
          ], cornerRadius: 16),
          depthY: d,
        );

      case BankReliefMotif.twinDiamonds:
        // Sculpted interlocking Techcombank twin diamonds
        Path diamond(double cx, double cy, double rx, double ry) =>
            _roundedPoly([
              Offset(cx, cy - ry),
              Offset(cx + rx, cy),
              Offset(cx, cy + ry),
              Offset(cx - rx, cy),
            ], cornerRadius: compact ? 8 : 14);
        _drawSculptedBlock(
          canvas,
          diamond(w * 0.52, h * 0.54, w * 0.18, h * 0.36),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          diamond(w * 0.77, h * 0.46, w * 0.19, h * 0.38),
          depthY: d,
        );

      case BankReliefMotif.concentricArcs:
        // Sculpted layered orbital rings (ACB / Shinhan / MSB)
        for (final cfg in [
          (Offset(w * 0.74, h * 0.46), h * 0.52, h * 0.28),
          (Offset(w * 0.36, h * 0.68), h * 0.24, 0.0),
        ]) {
          final outer = Path()
            ..addOval(Rect.fromCircle(center: cfg.$1, radius: cfg.$2));
          final shape = cfg.$3 > 0
              ? Path.combine(
                  PathOperation.difference,
                  outer,
                  Path()
                    ..addOval(Rect.fromCircle(center: cfg.$1, radius: cfg.$3)),
                )
              : outer;
          _drawSculptedBlock(canvas, shape, depthY: d);
        }

      case BankReliefMotif.diamondFacets:
        // Sculpted geometric triangular facets (TPBank / OCB)
        _drawSculptedBlock(
          canvas,
          _roundedPoly([
            Offset(w * 0.40, h * 0.16),
            Offset(w * 0.70, h * 0.24),
            Offset(w * 0.50, h * 0.68),
          ], cornerRadius: 14),
          depthY: d,
        );
        _drawSculptedBlock(
          canvas,
          _roundedPoly([
            Offset(w * 0.72, h * 0.26),
            Offset(w * 0.96, h * 0.66),
            Offset(w * 0.56, h * 0.80),
          ], cornerRadius: 14),
          depthY: d,
        );

      case BankReliefMotif.flowerBlossom:
        // Sculpted 3-petal blossom (VPBank / BIDV / LPBank)
        for (final a in [-1.15, 0.15, 1.35]) {
          _drawSculptedBlock(
            canvas,
            _taperedPetal(
              origin: Offset(w * 0.64, h * 0.48),
              length: w * 0.26,
              rStart: h * 0.09,
              rEnd: h * 0.13,
              angleRad: a,
            ),
            depthY: d,
          );
        }

      case BankReliefMotif.waveRibbons:
        // Sculpted diagonal sleek wave bars (VIB / Sacombank / HDBank)
        for (var i = 0; i < 3; i++) {
          final dx = w * (0.28 + i * 0.22);
          final dy = h * (0.18 + i * 0.16);
          _drawSculptedBlock(
            canvas,
            _taperedPetal(
              origin: Offset(dx, dy),
              length: w * 0.30,
              rStart: h * 0.095,
              rEnd: h * 0.095,
              angleRad: -0.48,
            ),
            depthY: d,
          );
        }

      case BankReliefMotif.roundedSquares:
        // Sculpted modern squircle tiles (MoMo / Cake / Timo)
        for (final r in [
          Rect.fromCenter(
            center: Offset(w * 0.56, h * 0.34),
            width: h * 0.36,
            height: h * 0.36,
          ),
          Rect.fromCenter(
            center: Offset(w * 0.80, h * 0.54),
            width: h * 0.40,
            height: h * 0.40,
          ),
          Rect.fromCenter(
            center: Offset(w * 0.40, h * 0.68),
            width: h * 0.30,
            height: h * 0.30,
          ),
        ]) {
          _drawSculptedBlock(
            canvas,
            Path()
              ..addRRect(
                RRect.fromRectAndRadius(r, Radius.circular(compact ? 10 : 18)),
              ),
            depthY: d,
          );
        }

      case BankReliefMotif.speedChevrons:
        // Sculpted twin forward chevrons (ZaloPay / Viettel Money)
        for (final ox in [w * 0.44, w * 0.68]) {
          _drawSculptedBlock(
            canvas,
            _roundedPoly([
              Offset(ox, h * 0.18),
              Offset(ox + w * 0.12, h * 0.18),
              Offset(ox + w * 0.24, h * 0.52),
              Offset(ox + w * 0.12, h * 0.84),
              Offset(ox, h * 0.84),
              Offset(ox + w * 0.12, h * 0.52),
            ], cornerRadius: compact ? 6 : 12),
            depthY: d,
          );
        }

      case BankReliefMotif.minimalOrb:
        _drawSculptedBlock(
          canvas,
          Path()
            ..addOval(
              Rect.fromCircle(
                center: Offset(w * 0.78, h * 0.54),
                radius: h * 0.44,
              ),
            ),
          depthY: d,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _PlatinumReliefPainter oldDelegate) =>
      oldDelegate.motif != motif ||
      oldDelegate.topColor != topColor ||
      oldDelegate.sideColor != sideColor ||
      oldDelegate.rimColor != rimColor ||
      oldDelegate.compact != compact;
}
