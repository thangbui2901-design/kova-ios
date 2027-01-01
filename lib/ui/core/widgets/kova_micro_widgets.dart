import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../domain/utils/vn_format.dart';
import '../theme/kova_theme.dart';
import 'kova_apple_motion.dart';

/// Pure borderless elevated card following Kova's two-tier surface elevation spec.
class KovaSurfaceCard extends StatelessWidget {
  const KovaSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 28,
    this.hero = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool hero;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return RepaintBoundary(
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? p.card,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: hero ? p.elev2 : p.elev1,
        ),
        child: child,
      ),
    );
  }
}

/// GPU-cached crystalline privacy mist morph with Apple Cash spring breathe.
class PrivacyBlurMorph extends StatelessWidget {
  const PrivacyBlurMorph({
    super.key,
    required this.isPrivate,
    required this.child,
  });

  final bool isPrivate;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: isPrivate ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 280),
        curve: KovaMotion.springCurve,
        builder: (context, value, inner) {
          final clamped = value.clamp(0.0, 1.0);
          if (clamped <= 0.01) return inner!;
          final sigma = clamped * 8.0;
          final scale = 1.0 - (clamped * 0.045);
          final opacity = 1.0 - (clamped * 0.34);
          return Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                child: inner,
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }
}

/// Smooth cubic-eased rolling VND currency ticker.
class RollingVndText extends StatelessWidget {
  const RollingVndText({
    super.key,
    required this.amount,
    required this.style,
    this.suffixStyle,
    this.showCurrency = true,
    this.duration = const Duration(milliseconds: 420),
  });

  final int amount;
  final TextStyle style;
  final TextStyle? suffixStyle;
  final bool showCurrency;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount.toDouble()),
      duration: duration,
      curve: Curves.easeOutQuart,
      builder: (context, value, _) {
        final rounded = value.round();
        final prefix = rounded < 0 ? '−' : '';
        final formatted = '$prefix${VnFormat.vnd(rounded)}';
        if (!showCurrency) {
          return Text(formatted, style: style);
        }
        return Text.rich(
          TextSpan(
            children: [
              TextSpan(text: formatted, style: style),
              TextSpan(
                text: ' ₫',
                style:
                    suffixStyle ??
                    style.copyWith(fontSize: (style.fontSize ?? 24) * 0.56),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        );
      },
    );
  }
}

/// Thin animated circular micro-ring gauge used in Analytics & Saving Pots.
class MicroRingGauge extends StatelessWidget {
  const MicroRingGauge({
    super.key,
    required this.percent,
    required this.color,
    this.size = 44,
    this.strokeWidth = 2.6,
    this.showLabel = true,
    this.centerDot = false,
  });

  final int percent;
  final Color color;
  final double size;
  final double strokeWidth;
  final bool showLabel;
  final bool centerDot;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final clamped = percent.clamp(0, 100);
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped / 100.0),
          duration: const Duration(milliseconds: 560),
          curve: Curves.easeOutQuart,
          builder: (context, progress, _) {
            return CustomPaint(
              painter: _RingPainter(
                progress: progress,
                trackColor: p.cardSub,
                activeColor: color,
                strokeWidth: strokeWidth,
              ),
              child: Center(
                child: centerDot
                    ? Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color,
                        ),
                      )
                    : showLabel
                    ? Text(
                        '$clamped%',
                        style: p.textStyle(
                          size: 11,
                          weight: FontWeight.w600,
                          tabular: true,
                        ),
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.activeColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color activeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = activeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.activeColor != activeColor;
}

/// One-shot metallic diagonal shimmer sweep across cards or saving pots.
class ShimmerSweepOverlay extends StatefulWidget {
  const ShimmerSweepOverlay({super.key});

  @override
  State<ShimmerSweepOverlay> createState() => _ShimmerSweepOverlayState();
}

class _ShimmerSweepOverlayState extends State<ShimmerSweepOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final x = -1.4 + Curves.easeOutQuart.transform(_ctrl.value) * 3.2;
            final alpha = math.sin(_ctrl.value * math.pi).clamp(0.0, 1.0) * 0.34;
            return ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: FractionalTranslation(
                translation: Offset(x, 0),
                child: Transform(
                  transform: Matrix4.skewX(-0.3),
                  child: Container(
                    width: 140,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: alpha),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Minimalist 24-particle confetti burst when a Saving Pot hits 100%.
class ConfettiBurstOverlay extends StatefulWidget {
  const ConfettiBurstOverlay({super.key, required this.tick});

  final int tick;

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late List<_ConfettiBit> _bits;

  static const _palette = [
    Color(0xFF10B981),
    Color(0xFF3B82F6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF8B5CF6),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _bits = _generateBits();
  }

  List<_ConfettiBit> _generateBits() {
    final rng = math.Random();
    return List.generate(24, (i) {
      final angle = (math.pi * 2 * i) / 24 + (rng.nextDouble() - 0.5) * 0.32;
      final dist = 70 + rng.nextDouble() * 105;
      return _ConfettiBit(
        dx: math.cos(angle) * dist,
        dy: math.sin(angle) * dist - 22,
        rot: (rng.nextDouble() - 0.5) * math.pi * 2,
        color: _palette[i % _palette.length],
      );
    });
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tick != oldWidget.tick && widget.tick > 0) {
      _bits = _generateBits();
      _ctrl
        ..reset()
        ..forward();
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
            if (!_ctrl.isAnimating && _ctrl.value == 1.0) {
              return const SizedBox.shrink();
            }
            final t = Curves.easeOutQuart.transform(_ctrl.value);
            final opacity = (1.0 - _ctrl.value).clamp(0.0, 1.0);
            return CustomPaint(
              painter: _ConfettiPainter(bits: _bits, t: t, opacity: opacity),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _ConfettiBit {
  const _ConfettiBit({
    required this.dx,
    required this.dy,
    required this.rot,
    required this.color,
  });

  final double dx;
  final double dy;
  final double rot;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({
    required this.bits,
    required this.t,
    required this.opacity,
  });

  final List<_ConfettiBit> bits;
  final double t;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, size.height * 0.45);
    for (final b in bits) {
      canvas.save();
      canvas.translate(origin.dx + b.dx * t, origin.dy + b.dy * t);
      canvas.rotate(b.rot * t);
      final s = 7.0 * (1.0 - t * 0.55);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: s, height: s),
          const Radius.circular(2),
        ),
        Paint()..color = b.color.withValues(alpha: opacity),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.opacity != opacity;
}

/// Floating Toast with optional Undo pill button.
class KovaDynamicToast extends StatelessWidget {
  const KovaDynamicToast({
    super.key,
    required this.message,
    required this.hasUndo,
    required this.onUndo,
  });

  final String? message;
  final bool hasUndo;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final visible = message != null;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 340),
        curve: visible ? KovaMotion.springCurve : Curves.easeInCubic,
        offset: visible ? Offset.zero : const Offset(0, -0.75),
        child: AnimatedScale(
          duration: const Duration(milliseconds: 320),
          curve: visible ? KovaMotion.springCurve : Curves.easeInCubic,
          scale: visible ? 1.0 : 0.88,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: visible ? 1 : 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: p.brand,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: p.elev2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        message ?? '',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.brandFg,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hasUndo) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: onUndo,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Hoàn tác',
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Borderless elevated circular icon button with tactile spring press,
/// halo pulse feedback, and smooth icon morphing.
class KovaCircleButton extends StatefulWidget {
  const KovaCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 38,
    this.color,
    this.backgroundColor,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final Color? color;
  final Color? backgroundColor;
  final String? tooltip;
  final bool active;

  @override
  State<KovaCircleButton> createState() => _KovaCircleButtonState();
}

class _KovaCircleButtonState extends State<KovaCircleButton>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final tint = widget.color ?? (widget.active ? p.accent : p.text);
    final bg =
        widget.backgroundColor ?? (widget.active ? p.accentSoft : p.card);

    final btn = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        _pulseCtrl.forward(from: 0);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Expanding translucent tap ring burst
            AnimatedBuilder(
              animation: _pulseCtrl,
              builder: (context, _) {
                if (!_pulseCtrl.isAnimating && _pulseCtrl.value == 0) {
                  return const SizedBox.shrink();
                }
                final t = Curves.easeOutCubic.transform(_pulseCtrl.value);
                final alpha = (1.0 - t) * 0.34;
                return IgnorePointer(
                  child: Transform.scale(
                    scale: 1.0 + 0.42 * t,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tint.withValues(alpha: alpha),
                          width: 2.0 * (1.0 - t * 0.5),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            AnimatedScale(
              duration: const Duration(milliseconds: 115),
              curve: Curves.easeOutCubic,
              scale: _down ? 0.86 : 1.0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bg,
                  boxShadow: p.elevBtn,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: Tween<double>(begin: 0.72, end: 1.0).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    widget.icon,
                    key: ValueKey(widget.icon.codePoint),
                    size: widget.size * 0.48,
                    color: tint,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}
