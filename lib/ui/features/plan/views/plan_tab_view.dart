import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class PlanTabView extends StatelessWidget {
  const PlanTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
    required this.onTapGoal,
    required this.onCreateGoal,
    required this.onAddDebt,
    required this.onTapDebt,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;
  final ValueChanged<SavingGoal> onTapGoal;
  final VoidCallback onCreateGoal;
  final VoidCallback onAddDebt;
  final ValueChanged<DebtRecord> onTapDebt;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = viewModel;
    final budget = vm.totalBudget;
    final expense = vm.totalExpense;
    final remain = budget - expense;
    final spentPct = budget <= 0
        ? 0
        : ((expense / budget) * 100).round().clamp(0, 100);
    final monthElapsedPct = vm.elapsedMonthPercent;
    final onTrack = budget == 0 || spentPct <= monthElapsedPct + 6;
    final totalSaved = vm.goals.fold<int>(0, (s, g) => s + g.currentAmount);
    final expenseCats = vm.expenseCategories;
    final activeDebts = vm.debts.where((d) => !d.isSettled).toList();
    final settledDebts = vm.debts.where((d) => d.isSettled).toList();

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
                    'Quỹ & Hạn mức',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 26, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: budget == 0
                    ? p.cardSub
                    : (onTrack ? p.posSoft : p.negSoft),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                budget == 0
                    ? 'Chưa đặt mức'
                    : (onTrack ? 'Đúng nhịp' : 'Chi hơi nhanh'),
                style: p.textStyle(
                  size: 12,
                  weight: FontWeight.w600,
                  color: budget == 0 ? p.muted : (onTrack ? p.pos : p.neg),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // 1. Hero Budget Runway Card with real today pace pin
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
                          budget > 0
                              ? 'Hạn mức còn lại · Tháng ${vm.selectedMonth}'
                              : 'Hạn mức chi tiêu tháng ${vm.selectedMonth}',
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: PrivacyBlurMorph(
                            isPrivate: vm.isPrivate,
                            child: AppleOdometerVndText(
                              amount: budget > 0 ? remain : 0,
                              style: p.textStyle(
                                size: 30,
                                weight: FontWeight.w700,
                                tabular: true,
                              ),
                              suffixStyle: p.textStyle(
                                size: 16,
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
                        '${VnFormat.shortVnd(vm.dailySafeSpend)} / ngày',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.accent,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Còn ${vm.remainingDaysInMonth} ngày',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _OverBudgetShakeWrapper(
                overBudget: budget > 0 && remain < 0,
                child: SizedBox(
                  height: 24,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: 12,
                            width: box.maxWidth,
                            decoration: BoxDecoration(
                              color: p.cardSub,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutQuart,
                                width: box.maxWidth * (spentPct / 100.0),
                                decoration: BoxDecoration(
                                  color: (budget > 0 && remain < 0)
                                      ? p.neg
                                      : p.accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left:
                                (box.maxWidth * (monthElapsedPct / 100.0) - 1)
                                    .clamp(0.0, box.maxWidth - 2),
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 2,
                              decoration: BoxDecoration(
                                color: p.text,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: p.textStyle(
                          size: 12,
                          color: p.muted,
                          tabular: true,
                        ),
                        children: [
                          const TextSpan(text: 'Đã chi '),
                          TextSpan(
                            text: VnFormat.shortVnd(expense),
                            style: p.textStyle(
                              size: 12,
                              weight: FontWeight.w700,
                              tabular: true,
                            ),
                          ),
                          TextSpan(
                            text: budget > 0
                                ? ' / ${VnFormat.shortVnd(budget)}'
                                : ' · Bấm "Chỉnh"',
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Mốc hôm nay ($monthElapsedPct%)',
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
        ),

        const SizedBox(height: 22),

        // 2. Saving Pots Bento Grid (supports Top-up, Withdraw, Edit & Deadline!)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hũ tích lũy',
              style: p.textStyle(size: 14.5, weight: FontWeight.w700),
            ),
            PrivacyBlurMorph(
              isPrivate: vm.isPrivate,
              child: Text(
                'Tổng ${VnFormat.shortVnd(totalSaved)}',
                style: p.textStyle(
                  size: 12,
                  weight: FontWeight.w600,
                  color: p.muted,
                  tabular: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: vm.goals.length + 1,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, idx) {
            if (idx == vm.goals.length) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onCreateGoal();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.card,
                          boxShadow: p.elevBtn,
                        ),
                        child: Icon(
                          CupertinoIcons.plus,
                          size: 18,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tạo hũ mới',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final g = vm.goals[idx];
            final pct = (g.progress * 100).round();
            final color = Color(g.colorValue);
            final deadlineDays = g.deadline?.difference(DateTime.now()).inDays;
            return KovaSpringTap(
              onTap: () => onTapGoal(g),
              pressedScale: 0.96,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    KovaSurfaceCard(
                      radius: 24,
                      padding: EdgeInsets.zero,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Living dual-sine liquid fill wave (sleeps automatically off-tab!)
                          Positioned.fill(
                            child: LiquidWavePotFill(
                              progress: g.progress,
                              color: color,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              MicroRingGauge(
                                percent: pct,
                                color: color,
                                size: 36,
                                strokeWidth: 3.0,
                                showLabel: false,
                                centerDot: true,
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  pct >= 100 ? 'Đạt 100%' : '$pct%',
                                  style: p.textStyle(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: color,
                                    tabular: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(
                                  size: 14,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                deadlineDays != null && deadlineDays >= 0
                                    ? 'Còn $deadlineDays ngày'
                                    : g.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(size: 11.5, color: p.muted),
                              ),
                              const SizedBox(height: 6),
                              PrivacyBlurMorph(
                                isPrivate: vm.isPrivate,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: VnFormat.shortVnd(
                                          g.currentAmount,
                                        ),
                                        style: p.textStyle(
                                          size: 13.5,
                                          weight: FontWeight.w700,
                                          tabular: true,
                                        ),
                                      ),
                                      TextSpan(
                                        text:
                                            ' / ${VnFormat.shortVnd(g.targetAmount)}',
                                        style: p.textStyle(
                                          size: 11.5,
                                          color: p.muted,
                                          tabular: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
                    if (vm.shimmerGoalId == g.id)
                      const Positioned.fill(child: ShimmerSweepOverlay()),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 22),

        // 3. Sổ Vay / Cho mượn (Personal Debts & Loans)
        KovaSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Sổ vay / Cho mượn',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(size: 14.5, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onAddDebt();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '+ Ghi mới',
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.posSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Người khác nợ bạn',
                            style: p.textStyle(size: 11, color: p.pos),
                          ),
                          const SizedBox(height: 2),
                          PrivacyBlurMorph(
                            isPrivate: vm.isPrivate,
                            child: Text(
                              '${VnFormat.shortVnd(vm.totalOwedToMe)} ₫',
                              style: p.textStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: p.pos,
                                tabular: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.negSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bạn đang nợ',
                            style: p.textStyle(size: 11, color: p.neg),
                          ),
                          const SizedBox(height: 2),
                          PrivacyBlurMorph(
                            isPrivate: vm.isPrivate,
                            child: Text(
                              '${VnFormat.shortVnd(vm.totalIOwe)} ₫',
                              style: p.textStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: p.neg,
                                tabular: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (activeDebts.isEmpty && settledDebts.isEmpty) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Không có khoản vay mượn nào đang mở.',
                    style: p.textStyle(size: 12.5, color: p.muted),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 12),
                for (var i = 0; i < activeDebts.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildDebtRow(p, vm, activeDebts[i]),
                ],
                if (settledDebts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Đã tất toán (${settledDebts.length})',
                    style: p.textStyle(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: p.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final sd in settledDebts.take(3)) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: GestureDetector(
                        onTap: () => onTapDebt(sd),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${sd.personName} · ${sd.direction.label}',
                              style: p.textStyle(size: 12.5, color: p.muted),
                            ),
                            Text(
                              'Đã xong · ${VnFormat.shortVnd(sd.amount)}',
                              style: p.textStyle(
                                size: 12,
                                color: p.pos,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ],
          ),
        ),

        const SizedBox(height: 22),

        // 4. Category Limits (Built-in + Custom categories with 80%/100% badges!)
        KovaSurfaceCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Hạn mức từng nhóm',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(size: 14.5, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.toggleEditBudgets();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: vm.editingBudgets ? p.brand : p.cardSub,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        vm.editingBudgets ? 'Xong' : 'Chỉnh',
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: vm.editingBudgets ? p.brandFg : p.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < expenseCats.length; i++) ...[
                if (i > 0) const SizedBox(height: 14),
                _buildCategoryLimitRow(p, vm, expenseCats[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDebtRow(KovaPalette p, KovaViewModel vm, DebtRecord debt) {
    final isLend = debt.direction == DebtDirection.lend;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTapDebt(debt);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: p.cardSub,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isLend ? p.posSoft : p.negSoft,
              ),
              child: Center(
                child: Text(
                  debt.personName.isNotEmpty
                      ? debt.personName[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: isLend ? p.pos : p.neg,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    debt.personName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 13.5, weight: FontWeight.w700),
                  ),
                  Text(
                    '${debt.direction.label}'
                    '${debt.dueDate != null ? ' · Hẹn ${debt.dueDate!.day}/${debt.dueDate!.month}' : ''}'
                    '${debt.note.isNotEmpty ? ' · ${debt.note}' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 11.5, color: p.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${VnFormat.shortVnd(debt.remainingAmount)} ₫',
                  style: p.textStyle(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: isLend ? p.pos : p.neg,
                    tabular: true,
                  ),
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    vm.settleDebt(debt.id);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Tất toán',
                      style: p.textStyle(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: p.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryLimitRow(
    KovaPalette p,
    KovaViewModel vm,
    CategoryDescriptor cat,
  ) {
    final spent = vm.spentByCategoryKey(cat.key);
    final limit = vm.budgetForKey(cat.key);
    final ratio = limit <= 0 ? 0.0 : spent / limit;
    final over = limit > 0 && spent >= limit;
    final warn = limit > 0 && !over && ratio >= 0.8;
    final catColor = Color(cat.colorValue);
    final barColor = over
        ? p.neg
        : (warn ? const Color(0xFFF59E0B) : catColor);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: catColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      cat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(size: 13.5, weight: FontWeight.w600),
                    ),
                  ),
                  if (over || warn) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: over
                            ? p.negSoft
                            : const Color(0x26F59E0B),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        over ? 'Vượt mức' : '${(ratio * 100).round()}%',
                        style: p.textStyle(
                          size: 10,
                          weight: FontWeight.w700,
                          color: over ? p.neg : const Color(0xFFD97706),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text.rich(
              TextSpan(
                style: p.textStyle(
                  size: 12,
                  color: over ? p.neg : p.muted,
                  tabular: true,
                ),
                children: [
                  TextSpan(
                    text: VnFormat.shortVnd(spent),
                    style: p.textStyle(
                      size: 12,
                      weight: FontWeight.w700,
                      color: over ? p.neg : p.text,
                      tabular: true,
                    ),
                  ),
                  TextSpan(
                    text: limit > 0
                        ? ' / ${VnFormat.shortVnd(limit)}'
                        : ' · Chưa đặt',
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (vm.editingBudgets)
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: barColor,
              inactiveTrackColor: p.cardSub,
              thumbColor: p.brand,
              trackHeight: 5,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            ),
            child: Slider(
              min: 0,
              max: 10000000,
              divisions: 20,
              value: limit.clamp(0, 10000000).toDouble(),
              onChanged: (v) {
                vm.updateBudgetByKey(cat.key, (v / 500000).round() * 500000);
              },
            ),
          )
        else
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: p.cardSub,
              valueColor: AlwaysStoppedAnimation(barColor),
            ),
          ),
      ],
    );
  }
}

class _OverBudgetShakeWrapper extends StatefulWidget {
  const _OverBudgetShakeWrapper({
    required this.overBudget,
    required this.child,
  });

  final bool overBudget;
  final Widget child;

  @override
  State<_OverBudgetShakeWrapper> createState() =>
      _OverBudgetShakeWrapperState();
}

class _OverBudgetShakeWrapperState extends State<_OverBudgetShakeWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    if (widget.overBudget) _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant _OverBudgetShakeWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.overBudget && !oldWidget.overBudget) {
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
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final dx = math.sin(_ctrl.value * math.pi * 4) * (1 - _ctrl.value) * 5;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
