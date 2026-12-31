import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/finance_models.dart';
import '../theme/kova_theme.dart';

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

/// Floating iOS 26 Liquid Glass Bottom Dock with spring-animated sliding pill
/// + detached matching translucent `+` button (plus Native & Minimal presets).
class LiquidGlassDock extends StatelessWidget {
  const LiquidGlassDock({
    super.key,
    required this.activeIndex,
    required this.style,
    required this.minimized,
    required this.onSelectTab,
    required this.onTapAdd,
  });

  final int activeIndex;
  final BottomBarStyle style;
  final bool minimized;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapAdd;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnimatedSlide(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      offset: minimized ? const Offset(0, 0.24) : Offset.zero,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 260),
        opacity: minimized ? 0.72 : 1.0,
        child: switch (style) {
          BottomBarStyle.liquidGlass => _buildLiquidGlass(p, bottomInset),
          BottomBarStyle.native => _buildNativeBar(p, bottomInset),
          BottomBarStyle.minimal => _buildMinimalCapsule(p, bottomInset),
        },
      ),
    );
  }

  Widget _buildLiquidGlass(KovaPalette p, double bottomInset) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset + 14),
      child: Row(
        children: [
          Expanded(
            child: _GlassShell(
              height: 56,
              radius: 999,
              palette: p,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final slotWidth = constraints.maxWidth / _tabs.length;
                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 340),
                          curve: Curves.easeOutBack,
                          left: activeIndex * slotWidth,
                          top: 0,
                          bottom: 0,
                          width: slotWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              color: p.dockSlider,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(
                                  alpha: p.isDark ? 0.12 : 0.65,
                                ),
                                width: 0.7,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(_tabs.length, (i) {
                            final tab = _tabs[i];
                            final active = i == activeIndex;
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelectTab(i);
                                },
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedScale(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOutBack,
                                      scale: active ? 1.08 : 1.0,
                                      child: Icon(
                                        active
                                            ? tab.filledIcon
                                            : tab.outlineIcon,
                                        size: 20,
                                        color: active ? p.text : p.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tab.label,
                                      maxLines: 1,
                                      style: p.textStyle(
                                        size: 10.5,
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
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Detached matching Liquid Glass '+' circle with delicate stroke
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onTapAdd();
            },
            child: _GlassShell(
              height: 56,
              width: 56,
              radius: 999,
              palette: p,
              child: Center(
                child: CustomPaint(
                  size: const Size(20, 20),
                  painter: _DelicatePlusPainter(color: p.accent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNativeBar(KovaPalette p, double bottomInset) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset + 10),
          decoration: BoxDecoration(
            color: p.dockBg,
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: p.isDark ? 0.08 : 0.45),
                width: 0.8,
              ),
            ),
          ),
          child: Row(
            children: [
              _nativeTab(p, 0),
              _nativeTab(p, 1),
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onTapAdd();
                    },
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.accentSoft,
                      ),
                      child: Center(
                        child: CustomPaint(
                          size: const Size(19, 19),
                          painter: _DelicatePlusPainter(color: p.accent),
                        ),
                      ),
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
    final active = index == activeIndex;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onSelectTab(index);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                active ? tab.filledIcon : tab.outlineIcon,
                size: 21,
                color: active ? p.accent : p.muted,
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

  Widget _buildMinimalCapsule(KovaPalette p, double bottomInset) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset + 14),
      child: Center(
        child: _GlassShell(
          height: 54,
          width: 268,
          radius: 999,
          palette: p,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth / _tabs.length;
                      return Stack(
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 340),
                            curve: Curves.easeOutBack,
                            left: activeIndex * w,
                            top: 0,
                            bottom: 0,
                            width: w,
                            child: Container(
                              decoration: BoxDecoration(
                                color: p.dockSlider,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          Row(
                            children: List.generate(_tabs.length, (i) {
                              final tab = _tabs[i];
                              final active = i == activeIndex;
                              return Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    onSelectTab(i);
                                  },
                                  child: Center(
                                    child: Icon(
                                      active
                                          ? tab.filledIcon
                                          : tab.outlineIcon,
                                      size: 21,
                                      color: active ? p.text : p.muted,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTapAdd();
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.accentSoft,
                    ),
                    child: Center(
                      child: CustomPaint(
                        size: const Size(19, 19),
                        painter: _DelicatePlusPainter(color: p.accent),
                      ),
                    ),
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
  });

  final double height;
  final double? width;
  final double radius;
  final KovaPalette palette;
  final Widget child;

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
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            decoration: BoxDecoration(
              color: palette.dockBg,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: palette.isDark ? 0.16 : 0.78,
                ),
                width: 1.0,
              ),
            ),
            child: child,
          ),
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
