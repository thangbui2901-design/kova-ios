import 'dart:math' as math;
import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/finance_models.dart';
import '../theme/kova_theme.dart';
import 'kova_apple_motion.dart';

class _TabSpec {
  const _TabSpec({
    required this.label,
    required this.outlineIcon,
    required this.filledIcon,
  });

  final String label;
  final IconData outlineIcon;
  final IconData filledIcon;
}

const _tabs = [
  _TabSpec(
    label: 'Tổng',
    outlineIcon: CupertinoIcons.house,
    filledIcon: CupertinoIcons.house_fill,
  ),
  _TabSpec(
    label: 'Số liệu',
    outlineIcon: CupertinoIcons.chart_bar,
    filledIcon: CupertinoIcons.chart_bar_fill,
  ),
  _TabSpec(
    label: 'Thẻ ví',
    outlineIcon: CupertinoIcons.creditcard,
    filledIcon: CupertinoIcons.creditcard_fill,
  ),
  _TabSpec(
    label: 'Quỹ',
    outlineIcon: CupertinoIcons.chart_pie,
    filledIcon: CupertinoIcons.chart_pie_fill,
  ),
];

/// Borderless Floating Apple iOS 26/27 Liquid Glass Bottom Dock:
/// - Real harmonic `SpringSimulation` frosted droplet pill that stretches
///   horizontally proportional to flight velocity
/// - SF Symbol Bounce on tapped tab icons
/// - Adaptive blur sigma (13px on compact iOS 15 / iPhone 7 -> 3× lighter GPU)
class LiquidGlassDock extends StatefulWidget {
  const LiquidGlassDock({
    super.key,
    required this.activeIndex,
    required this.style,
    required this.onSelectTab,
    required this.onTapAdd,
    this.onLongPressAdd,
    this.onRetapActiveTab,
  });

  final int activeIndex;
  final BottomBarStyle style;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapAdd;
  final VoidCallback? onLongPressAdd;
  final ValueChanged<int>? onRetapActiveTab;

  @override
  State<LiquidGlassDock> createState() => _LiquidGlassDockState();
}

class _LiquidGlassDockState extends State<LiquidGlassDock>
    with TickerProviderStateMixin {
  late final AnimationController _pillCtrl;
  late final AnimationController _iconBounceCtrl;
  double? _dragSlotPos;
  int? _dragHoveredIdx;
  int _bouncingTabIdx = -1;

  @override
  void initState() {
    super.initState();
    _pillCtrl = AnimationController.unbounded(
      vsync: this,
      value: widget.activeIndex.toDouble(),
    );
    _iconBounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(covariant LiquidGlassDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex && _dragSlotPos == null) {
      _springPillTo(widget.activeIndex.toDouble());
      _triggerIconBounce(widget.activeIndex);
    }
  }

  @override
  void dispose() {
    _pillCtrl.dispose();
    _iconBounceCtrl.dispose();
    super.dispose();
  }

  void _springPillTo(double target) {
    final sim = SpringSimulation(
      KovaMotion.dockSpring,
      _pillCtrl.value,
      target,
      _pillCtrl.velocity.clamp(-14.0, 14.0),
    );
    _pillCtrl.animateWith(sim);
  }

  void _triggerIconBounce(int idx) {
    _bouncingTabIdx = idx;
    _iconBounceCtrl.forward(from: 0.0);
  }

  void _handleTabTap(int i) {
    HapticFeedback.selectionClick();
    _triggerIconBounce(i);
    if (i == widget.activeIndex) {
      widget.onRetapActiveTab?.call(i);
    } else {
      widget.onSelectTab(i);
    }
  }

  void _onPillDragStart(DragStartDetails d, double maxWidth) {
    _pillCtrl.stop();
    final slotW = maxWidth / _tabs.length;
    final slotPos = ((d.localPosition.dx - slotW / 2) / slotW).clamp(
      0.0,
      (_tabs.length - 1).toDouble(),
    );
    final idx = (d.localPosition.dx / slotW)
        .floor()
        .clamp(0, _tabs.length - 1);
    setState(() {
      _dragSlotPos = slotPos;
      _dragHoveredIdx = idx;
    });
    if (idx != widget.activeIndex) {
      HapticFeedback.selectionClick();
    }
  }

  void _onPillDragUpdate(DragUpdateDetails d, double maxWidth) {
    final slotW = maxWidth / _tabs.length;
    final slotPos = ((d.localPosition.dx - slotW / 2) / slotW).clamp(
      0.0,
      (_tabs.length - 1).toDouble(),
    );
    final idx = (d.localPosition.dx / slotW)
        .floor()
        .clamp(0, _tabs.length - 1);
    if (idx != _dragHoveredIdx) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _dragSlotPos = slotPos;
      _dragHoveredIdx = idx;
    });
  }

  void _onPillDragEnd() {
    final fromPos = _dragSlotPos ?? widget.activeIndex.toDouble();
    final target = _dragHoveredIdx ?? widget.activeIndex;
    _pillCtrl.value = fromPos;
    setState(() {
      _dragSlotPos = null;
      _dragHoveredIdx = null;
    });
    _springPillTo(target.toDouble());
    if (target != widget.activeIndex) {
      _triggerIconBounce(target);
      widget.onSelectTab(target);
    }
  }

  Widget _buildAnimatedDroplet({
    required double slotWidth,
    required Color color,
  }) {
    final isDragging = _dragSlotPos != null;
    return AnimatedBuilder(
      animation: _pillCtrl,
      builder: (context, child) {
        final pos = isDragging ? _dragSlotPos! : _pillCtrl.value;
        final vel = isDragging ? 0.0 : _pillCtrl.velocity.abs();
        final speed = (vel / 12.0).clamp(0.0, 1.0);
        // Liquid Glass droplet stretches horizontally in flight!
        final scaleX = isDragging ? 1.06 : (1.0 + speed * 0.22);
        final scaleY = isDragging ? 0.94 : (1.0 - speed * 0.10);

        return Positioned(
          left: (pos * slotWidth).clamp(
            -slotWidth * 0.08,
            slotWidth * (_tabs.length - 1 + 0.08),
          ),
          top: 0,
          bottom: 0,
          width: slotWidth,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
            child: child,
          ),
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }

  Widget _buildSfBounceIcon({
    required int index,
    required IconData icon,
    required double size,
    required Color color,
    required bool active,
  }) {
    return AnimatedBuilder(
      animation: _iconBounceCtrl,
      builder: (context, child) {
        double scale = active ? 1.05 : 1.0;
        double dy = 0.0;
        if (_bouncingTabIdx == index && _iconBounceCtrl.isAnimating) {
          final t = _iconBounceCtrl.value;
          // Apple SF Symbol Bounce: brief press-dip -> crisp upward hop -> settle
          if (t < 0.25) {
            final u = t / 0.25;
            scale = 1.0 - 0.12 * u;
            dy = 1.2 * u;
          } else {
            final u = (t - 0.25) / 0.75;
            final hop = math.sin(u * math.pi);
            scale = 1.05 + 0.13 * hop;
            dy = -3.2 * hop;
          }
        }
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: Icon(icon, size: size, color: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isCompact = MediaQuery.sizeOf(context).width < 380;

    return RepaintBoundary(
      child: switch (widget.style) {
        BottomBarStyle.liquidGlass => _buildLiquidGlass(
          p,
          bottomInset,
          isCompact,
        ),
        BottomBarStyle.native => _buildNativeBar(p, bottomInset, isCompact),
        BottomBarStyle.minimal => _buildMinimalCapsule(
          p,
          bottomInset,
          isCompact,
        ),
      },
    );
  }

  Widget _buildLiquidGlass(KovaPalette p, double bottomInset, bool isCompact) {
    final barHeight = isCompact ? 52.0 : 56.0;
    final effectiveIdx = _dragHoveredIdx ?? widget.activeIndex;
    final blurSigma = isCompact ? 13.0 : 22.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 12 : 16,
        0,
        isCompact ? 12 : 16,
        bottomInset + 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: _GlassShell(
              height: barHeight,
              radius: 999,
              palette: p,
              blurSigma: blurSigma,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slotWidth = constraints.maxWidth / _tabs.length;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: (d) =>
                          _onPillDragStart(d, constraints.maxWidth),
                      onHorizontalDragUpdate: (d) =>
                          _onPillDragUpdate(d, constraints.maxWidth),
                      onHorizontalDragEnd: (_) => _onPillDragEnd(),
                      onHorizontalDragCancel: _onPillDragEnd,
                      child: Stack(
                        children: [
                          _buildAnimatedDroplet(
                            slotWidth: slotWidth,
                            color: p.dockSlider,
                          ),
                          Row(
                            children: List.generate(_tabs.length, (i) {
                              final tab = _tabs[i];
                              final active = i == effectiveIdx;
                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _handleTabTap(i),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _buildSfBounceIcon(
                                        index: i,
                                        icon: active
                                            ? tab.filledIcon
                                            : tab.outlineIcon,
                                        size: isCompact ? 18.5 : 20,
                                        color: active ? p.text : p.muted,
                                        active: active,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        tab.label,
                                        maxLines: 1,
                                        style: p.textStyle(
                                          size: isCompact ? 10 : 10.5,
                                          weight: active
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: active ? p.text : p.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SizedBox(width: isCompact ? 8 : 10),
          // Detached borderless frosted glass '+' circle with spring spin + pulse!
          _AnimatedDockPlusButton(
            size: barHeight,
            iconSize: isCompact ? 18 : 20,
            color: p.accent,
            onTap: widget.onTapAdd,
            onLongPress: widget.onLongPressAdd,
            shellBuilder: (child) => _GlassShell(
              height: barHeight,
              width: barHeight,
              radius: 999,
              palette: p,
              blurSigma: blurSigma,
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNativeBar(KovaPalette p, double bottomInset, bool isCompact) {
    final blurSigma = isCompact ? 14.0 : 22.0;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset + 10),
          color: p.dockBg,
          child: Row(
            children: [
              _nativeTab(p, 0),
              _nativeTab(p, 1),
              Expanded(
                child: Center(
                  child: _AnimatedDockPlusButton(
                    size: 42,
                    iconSize: 19,
                    color: p.accent,
                    onTap: widget.onTapAdd,
                    onLongPress: widget.onLongPressAdd,
                    shellBuilder: (child) => Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.accentSoft,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
              _nativeTab(p, 2),
              _nativeTab(p, 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nativeTab(KovaPalette p, int index) {
    final tab = _tabs[index];
    final active = index == widget.activeIndex;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleTabTap(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSfBounceIcon(
                index: index,
                icon: active ? tab.filledIcon : tab.outlineIcon,
                size: 21,
                color: active ? p.accent : p.muted,
                active: active,
              ),
              const SizedBox(height: 3),
              Text(
                tab.label,
                style: p.textStyle(
                  size: 10.5,
                  weight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? p.accent : p.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalCapsule(
    KovaPalette p,
    double bottomInset,
    bool isCompact,
  ) {
    final effectiveIdx = _dragHoveredIdx ?? widget.activeIndex;
    final blurSigma = isCompact ? 13.0 : 22.0;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset + 12),
      child: Center(
        child: _GlassShell(
          height: isCompact ? 50 : 54,
          width: isCompact ? 250 : 268,
          radius: 999,
          palette: p,
          blurSigma: blurSigma,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth / _tabs.length;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragStart: (d) =>
                            _onPillDragStart(d, constraints.maxWidth),
                        onHorizontalDragUpdate: (d) =>
                            _onPillDragUpdate(d, constraints.maxWidth),
                        onHorizontalDragEnd: (_) => _onPillDragEnd(),
                        onHorizontalDragCancel: _onPillDragEnd,
                        child: Stack(
                          children: [
                            _buildAnimatedDroplet(
                              slotWidth: w,
                              color: p.dockSlider,
                            ),
                            Row(
                              children: List.generate(_tabs.length, (i) {
                                final tab = _tabs[i];
                                final active = i == effectiveIdx;
                                return Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _handleTabTap(i),
                                    child: Center(
                                      child: _buildSfBounceIcon(
                                        index: i,
                                        icon: active
                                            ? tab.filledIcon
                                            : tab.outlineIcon,
                                        size: 21,
                                        color: active ? p.text : p.muted,
                                        active: active,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 4),
                _AnimatedDockPlusButton(
                  size: isCompact ? 42 : 44,
                  iconSize: 19,
                  color: p.accent,
                  onTap: widget.onTapAdd,
                  onLongPress: widget.onLongPressAdd,
                  shellBuilder: (child) => Container(
                    width: isCompact ? 42 : 44,
                    height: isCompact ? 42 : 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.accentSoft,
                    ),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassShell extends StatelessWidget {
  const _GlassShell({
    required this.height,
    required this.radius,
    required this.palette,
    required this.child,
    this.width,
    this.blurSigma = 20.0,
  });

  final double height;
  final double? width;
  final double radius;
  final KovaPalette palette;
  final Widget child;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: palette.elevDock,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: ColoredBox(color: palette.dockBg, child: child),
        ),
      ),
    );
  }
}

class _AnimatedDockPlusButton extends StatefulWidget {
  const _AnimatedDockPlusButton({
    required this.size,
    required this.iconSize,
    required this.color,
    required this.onTap,
    required this.shellBuilder,
    this.onLongPress,
  });

  final double size;
  final double iconSize;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget Function(Widget child) shellBuilder;

  @override
  State<_AnimatedDockPlusButton> createState() =>
      _AnimatedDockPlusButtonState();
}

class _AnimatedDockPlusButtonState extends State<_AnimatedDockPlusButton>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _spinBurstCtrl;

  @override
  void initState() {
    super.initState();
    _spinBurstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _spinBurstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        HapticFeedback.lightImpact();
        _spinBurstCtrl.forward(from: 0);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              setState(() => _down = false);
              HapticFeedback.heavyImpact();
              _spinBurstCtrl.forward(from: 0);
              widget.onLongPress!();
            },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _spinBurstCtrl,
              builder: (context, _) {
                if (!_spinBurstCtrl.isAnimating && _spinBurstCtrl.value == 0) {
                  return const SizedBox.shrink();
                }
                final t = Curves.easeOutCubic.transform(_spinBurstCtrl.value);
                return IgnorePointer(
                  child: Transform.scale(
                    scale: 1.0 + 0.46 * t,
                    child: Container(
                      width: widget.size,
                      height: widget.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.color.withValues(
                            alpha: (1.0 - t) * 0.45,
                          ),
                          width: 2.2 * (1.0 - t * 0.5),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            AnimatedScale(
              duration: Duration(milliseconds: _down ? 100 : 260),
              curve: _down ? Curves.easeOutCubic : KovaMotion.springCurve,
              scale: _down ? 0.84 : 1.0,
              child: widget.shellBuilder(
                Center(
                  child: AnimatedBuilder(
                    animation: _spinBurstCtrl,
                    builder: (context, child) {
                      final turns =
                          KovaMotion.springCurve.transform(
                            _spinBurstCtrl.value.clamp(0.0, 1.0),
                          ) *
                          0.25;
                      return Transform.rotate(
                        angle: turns * math.pi * 2,
                        child: child,
                      );
                    },
                    child: CustomPaint(
                      size: Size(widget.iconSize, widget.iconSize),
                      painter: _DelicatePlusPainter(color: widget.color),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DelicatePlusPainter extends CustomPainter {
  const _DelicatePlusPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    final c = size.width / 2;
    canvas.drawLine(Offset(c, 3), Offset(c, size.height - 3), p);
    canvas.drawLine(Offset(3, c), Offset(size.width - 3, c), p);
  }

  @override
  bool shouldRepaint(covariant _DelicatePlusPainter oldDelegate) =>
      oldDelegate.color != color;
}
