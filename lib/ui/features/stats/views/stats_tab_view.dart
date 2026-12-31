import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

const _calNotes = <int, String>{
  5: 'Ăn tối cuối tuần',
  13: 'Mua sắm cuối tuần',
  20: 'Cà phê & xem phim',
  22: 'Uniqlo Vincom',
  27: 'Petrolimex & Gửi xe',
  28: 'WinMart+ siêu thị',
  30: 'Điện lực EVN & Wifi',
  31: 'Highlands, Grab, Cơm trưa',
};

class StatsTabView extends StatelessWidget {
  const StatsTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = viewModel;
    final cats = vm.expenseCategoryStats;
    final totalCats = cats.fold<int>(0, (s, c) => s + c.totalAmount);
    final curve = vm.dailyCurve;
    final activeIdx = (vm.scrubIndex ?? (curve.length > 5 ? 5 : 0))
        .clamp(0, math.max(0, curve.length - 1))
        .toInt();
    final activePt = curve.isNotEmpty
        ? curve[activeIdx]
        : const DailySpendPoint(dayLabel: '01', amount: 0);

    final heroValue = switch (vm.statsSegment) {
      StatsSegment.income => vm.totalIncome,
      StatsSegment.net => vm.netSavings,
      StatsSegment.expense => vm.totalExpense,
    };
    final heroTitle = switch (vm.statsSegment) {
      StatsSegment.income => 'Tổng thu tháng ${vm.selectedMonth}',
      StatsSegment.net => 'Tiết kiệm ròng',
      StatsSegment.expense => 'Tổng chi tháng ${vm.selectedMonth}',
    };

    final calDay = vm.activeCalDay
        .clamp(1, math.max(1, vm.calendarSpendK.length))
        .toInt();
    final calSpend = vm.calendarSpendK.isEmpty
        ? 0
        : vm.calendarSpendK[calDay - 1] * 1000;
    final calNote = _calNotes[calDay] ?? 'Chi tiêu sinh hoạt hằng ngày';

    return ListView(
      controller: scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 14,
        20,
        120,
      ),
      children: [
        // Header + Chi / Thu / Ròng Segmented Pill
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tháng ${vm.selectedMonth}, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 12, color: p.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Số liệu',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 26, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(999),
                boxShadow: p.elevBtn,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _segPill(p, 'Chi', StatsSegment.expense, vm),
                  _segPill(p, 'Thu', StatsSegment.income, vm),
                  _segPill(p, 'Ròng', StatsSegment.net, vm),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // Apple Stocks Scrubbed Smooth Area Curve Card
        KovaSurfaceCard(
          hero: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          heroTitle,
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: PrivacyBlurMorph(
                            isPrivate: vm.isPrivate,
                            child: RollingVndText(
                              amount: heroValue,
                              style: p.textStyle(
                                size: 28,
                                weight: FontWeight.w700,
                                tabular: true,
                              ),
                              suffixStyle: p.textStyle(
                                size: 15,
                                weight: FontWeight.w500,
                                color: p.muted,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Ngày ${activePt.dayLabel}/${vm.selectedMonth}',
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: p.accent,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        VnFormat.shortVnd(activePt.amount),
                        style: p.textStyle(
                          size: 12,
                          color: p.muted,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (curve.isNotEmpty)
                LayoutBuilder(
                  builder: (context, box) {
                    void handleScrub(double localX) {
                      final ratio = (localX / box.maxWidth).clamp(0.0, 1.0);
                      final idx = (ratio * (curve.length - 1)).round();
                      if (idx != vm.scrubIndex) {
                        HapticFeedback.selectionClick();
                        vm.setScrubIndex(idx);
                      }
                    }

                    return GestureDetector(
                      onTapDown: (d) => handleScrub(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) =>
                          handleScrub(d.localPosition.dx),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 780),
                        curve: Curves.easeOutCubic,
                        builder: (context, drawProgress, _) {
                          return SizedBox(
                            height: 108,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _AreaCurvePainter(
                                points: curve,
                                activeIdx: activeIdx,
                                drawProgress: drawProgress,
                                accent: p.accent,
                                cardColor: p.card,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in ['01', '10', '20', '31'])
                    Text(
                      '$label/${vm.selectedMonth}',
                      style: p.textStyle(
                        size: 11,
                        color: p.muted,
                        tabular: true,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Clean Apple Calendar Spending Rhythm (Always Crisp Legible Numbers!)
        KovaSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lịch chi tiêu',
                          style: p.textStyle(size: 14.5, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          calNote,
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${VnFormat.vnd(calSpend)} ₫',
                        style: p.textStyle(
                          size: 14,
                          weight: FontWeight.w700,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ngày $calDay/${vm.selectedMonth}',
                        style: p.textStyle(
                          size: 11.5,
                          color: p.muted,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Weekday header
              Row(
                children: ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN']
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w500,
                              color: p.muted,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),

              // Crisp 7-column calendar grid with subtle intensity dots
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: vm.calendarSpendK.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, idx) {
                  final day = idx + 1;
                  final valK = vm.calendarSpendK[idx];
                  final active = calDay == day;
                  final Color dotColor;
                  final double dotAlpha;
                  if (valK >= 900) {
                    dotColor = const Color(0xFFFB7185);
                    dotAlpha = 1.0;
                  } else if (valK >= 450) {
                    dotColor = p.accent;
                    dotAlpha = 1.0;
                  } else {
                    dotColor = p.muted;
                    dotAlpha = 0.28;
                  }

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.setActiveCalDay(day);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? p.brand : Colors.transparent,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: p.textStyle(
                              size: 12.5,
                              weight: active
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: active ? p.brandFg : p.text,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (active ? p.brandFg : dotColor).withValues(
                                alpha: active ? 0.85 : dotAlpha,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _legendDot(p, p.muted.withValues(alpha: 0.38), 'Thấp'),
                  const SizedBox(width: 14),
                  _legendDot(p, p.accent, 'Vừa'),
                  const SizedBox(width: 14),
                  _legendDot(p, const Color(0xFFFB7185), 'Chi cao'),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Luxury Minimal Category Breakdown (Thin Percentage Micro-Rings)
        KovaSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Phân bổ danh mục',
                      style: p.textStyle(size: 14.5, weight: FontWeight.w700),
                    ),
                    Text(
                      '${cats.length} nhóm',
                      style: p.textStyle(
                        size: 12,
                        color: p.muted,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              for (final c in cats)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      MicroRingGauge(
                        percent: totalCats == 0
                            ? 0
                            : ((c.totalAmount / totalCats) * 100).round(),
                        color: Color(c.category.colorValue),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.category.displayName,
                              style: p.textStyle(
                                size: 14,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.count} giao dịch',
                              style: p.textStyle(size: 12, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${VnFormat.vnd(c.totalAmount)} ₫',
                            style: p.textStyle(
                              size: 14,
                              weight: FontWeight.w700,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'TB ${VnFormat.shortVnd((c.totalAmount / math.max(1, c.count)).round())}',
                            style: p.textStyle(
                              size: 11.5,
                              color: p.muted,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _segPill(
    KovaPalette p,
    String label,
    StatsSegment seg,
    KovaViewModel vm,
  ) {
    final on = vm.statsSegment == seg;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        vm.setStatsSegment(seg);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.brand : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: p.textStyle(
            size: 12,
            weight: FontWeight.w600,
            color: on ? p.brandFg : p.muted,
          ),
        ),
      ),
    );
  }

  Widget _legendDot(KovaPalette p, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 5),
        Text(label, style: p.textStyle(size: 11.5, color: p.muted)),
      ],
    );
  }
}

class _AreaCurvePainter extends CustomPainter {
  const _AreaCurvePainter({
    required this.points,
    required this.activeIdx,
    required this.drawProgress,
    required this.accent,
    required this.cardColor,
  });

  final List<DailySpendPoint> points;
  final int activeIdx;
  final double drawProgress;
  final Color accent;
  final Color cardColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const padX = 8.0;
    const padY = 14.0;
    final maxVal =
        points.map((e) => e.amount).reduce(math.max).toDouble() * 1.12;
    final safeMax = maxVal <= 0 ? 1.0 : maxVal;

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x =
          padX + (i / (points.length - 1)) * (size.width - padX * 2);
      final y =
          size.height -
          padY -
          (points[i].amount / safeMax) * (size.height - padY * 2);
      coords.add(Offset(x, y));
    }

    final curvePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 0; i < coords.length - 1; i++) {
      final cx = (coords[i].dx + coords[i + 1].dx) / 2;
      curvePath.cubicTo(
        cx,
        coords[i].dy,
        cx,
        coords[i + 1].dy,
        coords[i + 1].dx,
        coords[i + 1].dy,
      );
    }

    // Soft vertical area fill
    final areaPath = Path.from(curvePath)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.24 * drawProgress),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    // Animated curve stroke
    final metric = curvePath.computeMetrics().first;
    final drawnPath = metric.extractPath(0, metric.length * drawProgress);
    canvas.drawPath(
      drawnPath,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Active scrub crosshair & handle
    final active = coords[activeIdx.clamp(0, coords.length - 1)];
    final dashPaint = Paint()
      ..color = accent.withValues(alpha: 0.35)
      ..strokeWidth = 1.2;
    for (double y = 6; y < size.height; y += 6) {
      canvas.drawLine(
        Offset(active.dx, y),
        Offset(active.dx, math.min(y + 3, size.height)),
        dashPaint,
      );
    }
    canvas.drawCircle(active, 5.5, Paint()..color = cardColor);
    canvas.drawCircle(
      active,
      5.5,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
  }

  @override
  bool shouldRepaint(covariant _AreaCurvePainter oldDelegate) =>
      oldDelegate.activeIdx != activeIdx ||
      oldDelegate.drawProgress != drawProgress ||
      oldDelegate.accent != accent;
}
