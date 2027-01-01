import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class StatsTabView extends StatelessWidget {
  const StatsTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
    required this.onOpenMonthlyRecap,
    this.onOpenTransactionDetail,
    this.onOpenCategoryDrilldown,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;
  final VoidCallback onOpenMonthlyRecap;
  final ValueChanged<FinanceTransaction>? onOpenTransactionDetail;
  final ValueChanged<CategoryStat>? onOpenCategoryDrilldown;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = viewModel;
    final cats = vm.expenseCategoryStats
        .where((c) => c.totalAmount > 0)
        .toList();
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

    final dailySpend = vm.calendarDailySpendVnd;
    final calDay = vm.activeCalDay
        .clamp(1, math.max(1, dailySpend.length))
        .toInt();
    final calSpend = dailySpend.isEmpty ? 0 : dailySpend[calDay - 1];
    final calNote = vm.calendarSummaryForDay(calDay);
    final selectedDayTxs = vm.transactionsForDay(calDay);
    final firstWeekdayOffset =
        DateTime(vm.selectedYear, vm.selectedMonth, 1).weekday - 1;
    final todayNow = DateTime.now();
    final isSelectedCurrentMonth =
        vm.selectedYear == todayNow.year && vm.selectedMonth == todayNow.month;

    final deltaPrev = vm.expenseDeltaVsPrevMonthPercent;
    final sixMonths = vm.lastSixMonthsSummary;
    final savingsRate = vm.totalIncome <= 0
        ? 0
        : ((vm.netSavings / vm.totalIncome) * 100).round();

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
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          vm.stepMonth(-1);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(
                            CupertinoIcons.chevron_left,
                            size: 13,
                            color: p.muted,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          'Tháng ${vm.selectedMonth}, ${vm.selectedYear}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          vm.stepMonth(1);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Icon(
                            CupertinoIcons.chevron_right,
                            size: 13,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ],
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

        const SizedBox(height: 16),

        // Monthly Recap Banner (Apple Spring Tap + Full-screen Borderless Recap)
        KovaSpringTap(
          onTap: onOpenMonthlyRecap,
          pressedScale: 0.965,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.isDark
                    ? const [Color(0xFF0F3D2E), Color(0xFF0A241C)]
                    : const [Color(0xFF0B3B2B), Color(0xFF14532D)],
              ),
              boxShadow: p.elevBtn,
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    CupertinoIcons.sparkles,
                    size: 18,
                    color: Color(0xFF6EE7B7),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tổng kết Tháng ${vm.selectedMonth}/${vm.selectedYear}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Xem báo cáo chi tiêu, chuỗi ngân sách & quán quen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: Colors.white.withValues(alpha: 0.75),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Dynamic Area Curve Card + Month-over-Month Comparison Badge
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
                            child: AppleOdometerVndText(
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
                        if (deltaPrev != null &&
                            vm.statsSegment == StatsSegment.expense) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: deltaPrev <= 0 ? p.posSoft : p.negSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              deltaPrev <= 0
                                  ? '↓ Giảm ${deltaPrev.abs()}% so với tháng trước'
                                  : '↑ Tăng $deltaPrev% so với tháng trước',
                              style: p.textStyle(
                                size: 11,
                                weight: FontWeight.w600,
                                color: deltaPrev <= 0 ? p.pos : p.neg,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Mốc ${activePt.dayLabel}/${vm.selectedMonth}',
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

                    final frac = curve.length > 1
                        ? (activeIdx / (curve.length - 1)).clamp(0.0, 1.0)
                        : 0.5;
                    const tipW = 104.0;
                    final tipLeft = (frac * box.maxWidth - tipW / 2)
                        .clamp(0.0, math.max(0.0, box.maxWidth - tipW))
                        .toDouble();

                    return GestureDetector(
                      onTapDown: (d) => handleScrub(d.localPosition.dx),
                      onHorizontalDragUpdate: (d) =>
                          handleScrub(d.localPosition.dx),
                      child: RepaintBoundary(
                        child: SizedBox(
                          height: 128,
                          width: double.infinity,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 102,
                                child: CustomPaint(
                                  painter: _AreaCurvePainter(
                                    points: curve,
                                    activeIdx: activeIdx,
                                    accent: p.accent,
                                    cardColor: p.card,
                                  ),
                                ),
                              ),
                              // Floating Apple Health Spring Scrub Tooltip Pill
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 220),
                                curve: KovaMotion.springCurve,
                                left: tipLeft,
                                top: 0,
                                width: tipW,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.brand,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: p.elevBtn,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${activePt.dayLabel}/${vm.selectedMonth} · ${VnFormat.shortVnd(activePt.amount)}',
                                      style: p.textStyle(
                                        size: 10.5,
                                        weight: FontWeight.w700,
                                        color: p.brandFg,
                                        tabular: true,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final label in [
                    '01',
                    '10',
                    '20',
                    '${vm.daysInSelectedMonth}',
                  ])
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

        // 6-Month Income vs Expense Grouped Bar Chart
        KovaSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thu vs Chi · 6 tháng gần đây',
                          style: p.textStyle(
                            size: 14.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          vm.totalIncome > 0
                              ? 'Tỷ lệ tiết kiệm tháng ${vm.selectedMonth}: $savingsRate%'
                              : 'Chạm cột tháng để xem chi tiết',
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _legendDot(p, p.pos, 'Thu'),
                      const SizedBox(width: 10),
                      _legendDot(p, p.accent, 'Chi'),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SixMonthBarChart(
                points: sixMonths,
                selectedYear: vm.selectedYear,
                selectedMonth: vm.selectedMonth,
                onSelectMonth: (y, m) {
                  HapticFeedback.selectionClick();
                  vm.setSelectedMonth(y, m);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Dynamic Apple Calendar Spending Rhythm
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
                          style: p.textStyle(
                            size: 14.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          calNote,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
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

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: firstWeekdayOffset + dailySpend.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, idx) {
                  if (idx < firstWeekdayOffset) {
                    return const SizedBox.shrink();
                  }
                  final dayIdx = idx - firstWeekdayOffset;
                  final day = dayIdx + 1;
                  final val = dailySpend[dayIdx];
                  final active = calDay == day;
                  final isToday =
                      isSelectedCurrentMonth && todayNow.day == day;
                  final Color dotColor;
                  final double dotAlpha;
                  if (val >= 900000) {
                    dotColor = const Color(0xFFFB7185);
                    dotAlpha = 1.0;
                  } else if (val >= 250000) {
                    dotColor = p.accent;
                    dotAlpha = 1.0;
                  } else if (val > 0) {
                    dotColor = p.muted;
                    dotAlpha = 0.55;
                  } else {
                    dotColor = p.muted;
                    dotAlpha = 0.14;
                  }

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.setActiveCalDay(day);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? p.brand : Colors.transparent,
                        border: isToday && !active
                            ? Border.all(
                                color: p.accent.withValues(alpha: 0.7),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: p.textStyle(
                              size: 12.5,
                              weight: (active || isToday)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: active
                                  ? p.brandFg
                                  : (isToday ? p.accent : p.text),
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
                  _legendDot(p, p.muted.withValues(alpha: 0.45), 'Thấp'),
                  const SizedBox(width: 14),
                  _legendDot(p, p.accent, 'Vừa'),
                  const SizedBox(width: 14),
                  _legendDot(p, const Color(0xFFFB7185), 'Chi cao'),
                ],
              ),

              if (selectedDayTxs.isNotEmpty) ...[
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: p.muted.withValues(alpha: 0.14),
                ),
                const SizedBox(height: 10),
                for (final tx in selectedDayTxs.take(5))
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onOpenTransactionDetail == null
                        ? null
                        : () => onOpenTransactionDetail!(tx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          BrandSquircleBadge(
                            logoKey: tx.brandLogo,
                            colorValue: tx.brandColorValue,
                            size: 34,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.textStyle(
                                    size: 13,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${vm.walletById(tx.walletId)?.name ?? 'Ví'} · ${tx.timeLabel}',
                                  style: p.textStyle(
                                    size: 11,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            tx.type == TransactionType.transfer
                                ? '⇄ ${VnFormat.shortVnd(tx.amount)} ₫'
                                : '${tx.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(tx.amount)} ₫',
                            style: p.textStyle(
                              size: 13,
                              weight: FontWeight.w700,
                              color: tx.type == TransactionType.income
                                  ? p.pos
                                  : p.text,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Category Breakdown (Built-in + Custom categories)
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
              if (cats.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Chưa có khoản chi trong tháng ${vm.selectedMonth}.',
                    style: p.textStyle(size: 12.5, color: p.muted),
                  ),
                )
              else
                for (final c in cats)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onOpenCategoryDrilldown == null
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            onOpenCategoryDrilldown!(c);
                          },
                    child: Padding(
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
                            color: Color(c.colorValue),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: p.textStyle(
                                          size: 14,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (c.deltaPercent != null) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.deltaPercent! > 0
                                              ? p.negSoft
                                              : p.posSoft,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          '${c.deltaPercent! > 0 ? '+' : ''}${c.deltaPercent}%',
                                          style: p.textStyle(
                                            size: 10.5,
                                            weight: FontWeight.w700,
                                            color: c.deltaPercent! > 0
                                                ? p.neg
                                                : p.pos,
                                            tabular: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${c.count} giao dịch · Chạm xem chi tiết',
                                  style: p.textStyle(size: 11.5, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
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
        duration: const Duration(milliseconds: 180),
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

class _SixMonthBarChart extends StatelessWidget {
  const _SixMonthBarChart({
    required this.points,
    required this.selectedYear,
    required this.selectedMonth,
    required this.onSelectMonth,
  });

  final List<MonthlySummaryPoint> points;
  final int selectedYear;
  final int selectedMonth;
  final void Function(int year, int month) onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    var maxVal = 1;
    for (final pt in points) {
      if (pt.income > maxVal) maxVal = pt.income;
      if (pt.expense > maxVal) maxVal = pt.expense;
    }

    return SizedBox(
      height: 128,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: points.map((pt) {
          final isSelected =
              pt.year == selectedYear && pt.month == selectedMonth;
          final incH = (pt.income / maxVal) * 86.0;
          final expH = (pt.expense / maxVal) * 86.0;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelectMonth(pt.year, pt.month),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 92,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutQuart,
                          width: 9,
                          height: math.max(4, incH),
                          decoration: BoxDecoration(
                            color: p.pos.withValues(
                              alpha: isSelected ? 1.0 : 0.48,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutQuart,
                          width: 9,
                          height: math.max(4, expH),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(
                              alpha: isSelected ? 1.0 : 0.48,
                            ),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? p.brand : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pt.shortLabel,
                      style: p.textStyle(
                        size: 11,
                        weight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? p.brandFg : p.muted,
                        tabular: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AreaCurvePainter extends CustomPainter {
  const _AreaCurvePainter({
    required this.points,
    required this.activeIdx,
    required this.accent,
    required this.cardColor,
  });

  final List<DailySpendPoint> points;
  final int activeIdx;
  final Color accent;
  final Color cardColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const padX = 8.0;
    const padY = 14.0;
    final maxRaw = points.map((e) => e.amount).reduce(math.max);
    final safeMax = maxRaw <= 0 ? 1.0 : maxRaw * 1.15;

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = padX + (i / (points.length - 1)) * (size.width - padX * 2);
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
          colors: [accent.withValues(alpha: 0.22), accent.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      curvePath,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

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
      oldDelegate.accent != accent ||
      oldDelegate.points != points;
}
