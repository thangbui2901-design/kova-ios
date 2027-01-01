import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/utils/vn_format.dart';

/// Shared Apple iOS 26/27 Spring Physics & Native Motion constants.
class KovaMotion {
  KovaMotion._();

  /// Weighted Apple spring with subtle ~2.5% organic overshoot.
  static const SpringDescription appleSpring = SpringDescription(
    mass: 1.0,
    stiffness: 320.0,
    damping: 24.0,
  );

  /// Slightly livelier spring for Liquid Glass dock droplet & icon hops.
  static const SpringDescription dockSpring = SpringDescription(
    mass: 1.0,
    stiffness: 340.0,
    damping: 23.0,
  );

  /// Apple iOS subtle overshoot spring curve for implicit widgets.
  static const Curve springCurve = Cubic(0.22, 1.10, 0.34, 1.0);

  /// Official iOS navigation & full-screen fluid sheet curve.
  static const Curve fluidCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Crisp snappy spring curve for micro-interactions.
  static const Curve crispCurve = Cubic(0.20, 0.90, 0.28, 1.0);
}

/// Weighted Apple Wallet spring press wrapper (`scale 0.945` -> spring bounce).
class KovaSpringTap extends StatefulWidget {
  const KovaSpringTap({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.pressedScale = 0.95,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool haptic;

  @override
  State<KovaSpringTap> createState() => _KovaSpringTapState();
}

class _KovaSpringTapState extends State<KovaSpringTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _down = false);
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      onTapCancel: () {
        if (_down) setState(() => _down = false);
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (_down) setState(() => _down = false);
              HapticFeedback.mediumImpact();
              widget.onLongPress!();
            },
      child: AnimatedScale(
        duration: Duration(milliseconds: _down ? 105 : 260),
        curve: _down ? Curves.easeOutCubic : KovaMotion.springCurve,
        scale: _down ? widget.pressedScale : 1.0,
        child: widget.child,
      ),
    );
  }
}

/// Apple Stocks vertical wheel-rolling VND odometer currency display.
/// Each numeric digit column slides vertically (0..9) with staggered spring feel.
class AppleOdometerVndText extends StatelessWidget {
  const AppleOdometerVndText({
    super.key,
    required this.amount,
    required this.style,
    this.suffixStyle,
    this.showCurrency = true,
    this.signed = false,
  });

  final int amount;
  final TextStyle style;
  final TextStyle? suffixStyle;
  final bool showCurrency;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final prefix = amount < 0 ? '−' : (signed && amount > 0 ? '+' : '');
    final formatted = VnFormat.vnd(amount.abs());
    final chars = formatted.split('');
    final fontSize = style.fontSize ?? 32.0;
    final lineHeight = fontSize * (style.height ?? 1.12);

    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (prefix.isNotEmpty) Text(prefix, style: style),
          for (var i = 0; i < chars.length; i++)
            _buildCharSlot(chars[i], i, chars.length, lineHeight),
          if (showCurrency)
            Text(
              ' ₫',
              style:
                  suffixStyle ??
                  style.copyWith(fontSize: fontSize * 0.56),
            ),
        ],
      ),
    );
  }

  Widget _buildCharSlot(String ch, int idx, int total, double slotHeight) {
    final digit = int.tryParse(ch);
    if (digit == null) {
      return Text(ch, style: style);
    }
    // Stagger duration gently from left (MSB) to right (LSB)
    final staggerMs = ((total - 1 - idx) * 24).clamp(0, 180);
    return _OdometerDigitReel(
      key: ValueKey('odo_col_${total - idx}'),
      digit: digit,
      style: style,
      slotHeight: slotHeight,
      duration: Duration(milliseconds: 340 + staggerMs),
    );
  }
}

class _OdometerDigitReel extends StatelessWidget {
  const _OdometerDigitReel({
    super.key,
    required this.digit,
    required this.style,
    required this.slotHeight,
    required this.duration,
  });

  final int digit;
  final TextStyle style;
  final double slotHeight;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: SizedBox(
        height: slotHeight,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: digit.toDouble()),
          duration: duration,
          curve: KovaMotion.springCurve,
          builder: (context, val, _) {
            final lower = val.floor().clamp(0, 9);
            final upper = (lower + 1).clamp(0, 9);
            final frac = (val - lower).clamp(0.0, 1.0);
            if (frac < 0.001 || lower == upper) {
              return SizedBox(
                height: slotHeight,
                child: Align(
                  alignment: Alignment.center,
                  child: Text('$lower', style: style),
                ),
              );
            }
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -frac * slotHeight),
                  child: Opacity(
                    opacity: (1.0 - frac * 0.75).clamp(0.0, 1.0),
                    child: SizedBox(
                      height: slotHeight,
                      child: Center(child: Text('$lower', style: style)),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, (1.0 - frac) * slotHeight),
                  child: Opacity(
                    opacity: (0.25 + frac * 0.75).clamp(0.0, 1.0),
                    child: SizedBox(
                      height: slotHeight,
                      child: Center(child: Text('$upper', style: style)),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Apple Pay morphing CTA button: wide pill -> compact emerald circle
/// with stroke-drawn checkmark + expanding radial shockwave ring.
class ApplePayMorphSaveButton extends StatefulWidget {
  const ApplePayMorphSaveButton({
    super.key,
    required this.saved,
    required this.enabled,
    required this.label,
    required this.idleColor,
    required this.idleFgColor,
    required this.successColor,
    required this.height,
    required this.onTap,
    required this.textStyle,
    this.boxShadow,
  });

  final bool saved;
  final bool enabled;
  final String label;
  final Color idleColor;
  final Color idleFgColor;
  final Color successColor;
  final double height;
  final VoidCallback onTap;
  final TextStyle textStyle;
  final List<BoxShadow>? boxShadow;

  @override
  State<ApplePayMorphSaveButton> createState() =>
      _ApplePayMorphSaveButtonState();
}

class _ApplePayMorphSaveButtonState extends State<ApplePayMorphSaveButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkCtrl;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );
    if (widget.saved) _checkCtrl.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant ApplePayMorphSaveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.saved && !oldWidget.saved) {
      _checkCtrl.forward(from: 0.0);
    } else if (!widget.saved && oldWidget.saved) {
      _checkCtrl.reset();
    }
  }

  @override
  void dispose() {
    _checkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 220.0;
        final targetWidth = widget.saved ? widget.height : fullWidth;

        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) {
              setState(() => _down = false);
              widget.onTap();
            },
            onTapCancel: () => setState(() => _down = false),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (widget.saved)
                  AnimatedBuilder(
                    animation: _checkCtrl,
                    builder: (context, _) {
                      final t = Curves.easeOutCubic.transform(_checkCtrl.value);
                      return IgnorePointer(
                        child: Transform.scale(
                          scale: 0.9 + 0.95 * t,
                          child: Container(
                            width: widget.height,
                            height: widget.height,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: widget.successColor.withValues(
                                  alpha: (1.0 - t) * 0.65,
                                ),
                                width: 2.4 * (1.0 - t * 0.4),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                AnimatedScale(
                  duration: Duration(milliseconds: _down ? 95 : 220),
                  curve: _down ? Curves.easeOutCubic : KovaMotion.springCurve,
                  scale: _down ? 0.94 : 1.0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: KovaMotion.springCurve,
                    width: targetWidth,
                    height: widget.height,
                    decoration: BoxDecoration(
                      color: widget.saved
                          ? widget.successColor
                          : widget.idleColor.withValues(
                              alpha: widget.enabled ? 1.0 : 0.45,
                            ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: widget.saved
                          ? [
                              BoxShadow(
                                color: widget.successColor.withValues(
                                  alpha: 0.45,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : widget.boxShadow,
                    ),
                    child: Center(
                      child: widget.saved
                          ? AnimatedBuilder(
                              animation: _checkCtrl,
                              builder: (context, _) {
                                final p = Curves.easeOutCubic.transform(
                                  ((_checkCtrl.value - 0.12) / 0.72).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                );
                                return CustomPaint(
                                  size: const Size(22, 22),
                                  painter: _ApplePayCheckPainter(
                                    progress: p,
                                    color: Colors.white,
                                  ),
                                );
                              },
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  widget.label,
                                  style: widget.textStyle.copyWith(
                                    color: widget.idleFgColor,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ApplePayCheckPainter extends CustomPainter {
  const _ApplePayCheckPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final p1 = Offset(size.width * 0.18, size.height * 0.52);
    final p2 = Offset(size.width * 0.42, size.height * 0.75);
    final p3 = Offset(size.width * 0.84, size.height * 0.26);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress < 0.42) {
      final t = progress / 0.42;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      final t = ((progress - 0.42) / 0.58).clamp(0.0, 1.0);
      path
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(
          p2.dx + (p3.dx - p2.dx) * t,
          p2.dy + (p3.dy - p2.dy) * t,
        );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ApplePayCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Circular expanding theme/accent ripple wave overlay when changing themes.
class CircularThemeRippleOverlay extends StatefulWidget {
  const CircularThemeRippleOverlay({
    super.key,
    required this.tick,
    required this.rippleColor,
    required this.accentGlow,
  });

  final int tick;
  final Color rippleColor;
  final Color accentGlow;

  @override
  State<CircularThemeRippleOverlay> createState() =>
      _CircularThemeRippleOverlayState();
}

class _CircularThemeRippleOverlayState extends State<CircularThemeRippleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
  }

  @override
  void didUpdateWidget(covariant CircularThemeRippleOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tick != oldWidget.tick && widget.tick > 0) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tick == 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            if (!_ctrl.isAnimating &&
                (_ctrl.value == 0.0 || _ctrl.value == 1.0)) {
              return const SizedBox.shrink();
            }
            final t = Curves.easeOutCubic.transform(_ctrl.value);
            final fade = (1.0 - Curves.easeInCubic.transform(
              ((_ctrl.value - 0.35) / 0.65).clamp(0.0, 1.0),
            ));
            return Opacity(
              opacity: fade.clamp(0.0, 1.0),
              child: ClipPath(
                clipper: _RadialRevealClipper(fraction: t),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.15),
                      radius: 1.05,
                      colors: [
                        widget.accentGlow.withValues(alpha: 0.42),
                        widget.rippleColor.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RadialRevealClipper extends CustomClipper<Path> {
  const _RadialRevealClipper({required this.fraction});

  final double fraction;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.35);
    final maxR = math.sqrt(size.width * size.width + size.height * size.height);
    return Path()..addOval(Rect.fromCircle(center: center, radius: maxR * fraction));
  }

  @override
  bool shouldReclip(covariant _RadialRevealClipper oldClipper) =>
      oldClipper.fraction != fraction;
}

/// Dual-sine living liquid fill wave for Saving Pot cards.
/// Automatically sleeps via TickerMode when tab is inactive (0% background CPU).
class LiquidWavePotFill extends StatefulWidget {
  const LiquidWavePotFill({
    super.key,
    required this.progress,
    required this.color,
  });

  final double progress;
  final Color color;

  @override
  State<LiquidWavePotFill> createState() => _LiquidWavePotFillState();
}

class _LiquidWavePotFillState extends State<LiquidWavePotFill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clamped = widget.progress.clamp(0.0, 1.0);
    if (clamped <= 0.005) return const SizedBox.shrink();

    return RepaintBoundary(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clamped),
          duration: const Duration(milliseconds: 620),
          curve: KovaMotion.springCurve,
          builder: (context, level, _) {
            return AnimatedBuilder(
              animation: _waveCtrl,
              builder: (context, _) {
                return CustomPaint(
                  painter: _LiquidWavePainter(
                    phase: _waveCtrl.value * math.pi * 2,
                    fillFraction: level,
                    color: widget.color,
                  ),
                  size: Size.infinite,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  const _LiquidWavePainter({
    required this.phase,
    required this.fillFraction,
    required this.color,
  });

  final double phase;
  final double fillFraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final effectiveFill = (0.14 + fillFraction * 0.86).clamp(0.0, 1.0);
    final baseY = size.height * (1.0 - effectiveFill);

    // Back wave
    final pathBack = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 6) {
      final y = baseY + math.sin((x / size.width) * math.pi * 2 - phase) * 3.8;
      pathBack.lineTo(x, y);
    }
    pathBack
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      pathBack,
      Paint()..color = color.withValues(alpha: 0.14),
    );

    // Front wave with soft vertical fade
    final pathFront = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x += 6) {
      final y =
          baseY + math.sin((x / size.width) * math.pi * 2 + phase + 1.2) * 3.2;
      pathFront.lineTo(x, y);
    }
    pathFront
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      pathFront,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.24),
            color.withValues(alpha: 0.09),
          ],
        ).createShader(Rect.fromLTWH(0, baseY, size.width, size.height - baseY)),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.fillFraction != fillFraction ||
      oldDelegate.color != color;
}

/// Glowing currency droplet arc flowing between two wallets during transfer.
class WalletTransferParticleFlow extends StatefulWidget {
  const WalletTransferParticleFlow({
    super.key,
    required this.active,
    required this.color,
  });

  final bool active;
  final Color color;

  @override
  State<WalletTransferParticleFlow> createState() =>
      _WalletTransferParticleFlowState();
}

class _WalletTransferParticleFlowState extends State<WalletTransferParticleFlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant WalletTransferParticleFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 28,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            return CustomPaint(
              painter: _TransferArcPainter(
                t: _ctrl.value,
                color: widget.color,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _TransferArcPainter extends CustomPainter {
  const _TransferArcPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p0 = Offset(14, size.height * 0.78);
    final p1 = Offset(size.width * 0.5, 2);
    final p2 = Offset(size.width - 14, size.height * 0.78);

    // Subtle dotted arc track
    final track = Path()
      ..moveTo(p0.dx, p0.dy)
      ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy);
    canvas.drawPath(
      track,
      Paint()
        ..color = color.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );

    // 4 staggered luminous droplets flowing smoothly along the Bezier curve
    for (var i = 0; i < 4; i++) {
      final u = (t + i * 0.25) % 1.0;
      final inv = 1.0 - u;
      final x = inv * inv * p0.dx + 2 * inv * u * p1.dx + u * u * p2.dx;
      final y = inv * inv * p0.dy + 2 * inv * u * p1.dy + u * u * p2.dy;
      final fade = math.sin(u * math.pi).clamp(0.0, 1.0);
      final r = 2.6 + 1.8 * fade;
      canvas.drawCircle(
        Offset(x, y),
        r * 2.1,
        Paint()..color = color.withValues(alpha: 0.22 * fade),
      );
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = color.withValues(alpha: 0.92 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TransferArcPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.color != color;
}
