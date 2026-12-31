import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class HomeTabView extends StatefulWidget {
  const HomeTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
    required this.onOpenAdd,
    required this.onOpenTransfer,
    required this.onOpenMonthPicker,
    required this.onOpenAddWallet,
    required this.onOpenSettings,
    required this.onOpenTransactionDetail,
    required this.onOpenTransactionContext,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;
  final void Function({
    TransactionType type,
    bool focusSmart,
    String? walletId,
  })
  onOpenAdd;
  final VoidCallback onOpenTransfer;
  final VoidCallback onOpenMonthPicker;
  final VoidCallback onOpenAddWallet;
  final VoidCallback onOpenSettings;
  final ValueChanged<FinanceTransaction> onOpenTransactionDetail;
  final ValueChanged<FinanceTransaction> onOpenTransactionContext;

  @override
  State<HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends State<HomeTabView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final cats = vm.expenseCategoryStats.where((c) => c.totalAmount > 0).toList();
    final totCat = cats.fold<int>(0, (s, c) => s + c.totalAmount);
    final focusedCat = cats
        .where((c) => c.category == vm.activePulseCategory)
        .firstOrNull;
    final filtered = vm.filteredTransactions;

    final grouped = <String, List<FinanceTransaction>>{};
    for (final tx in filtered) {
      grouped.putIfAbsent(tx.dayLabel, () => []).add(tx);
    }

    return ListView(
      controller: widget.scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 12,
        20,
        120,
      ),
      children: [
        // Top Header Bar with crisp Gear Settings icon
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onOpenMonthPicker();
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: p.elevBtn,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.accent,
                        ),
                        child: const Center(
                          child: Text(
                            'T',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Tháng ${vm.selectedMonth}, ${vm.selectedYear}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 12.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        CupertinoIcons.chevron_down,
                        size: 13,
                        color: p.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KovaCircleButton(
                  icon: CupertinoIcons.search,
                  size: 36,
                  color: vm.searchOpen ? p.accent : p.text,
                  tooltip: 'Tìm giao dịch',
                  onTap: () {
                    vm.toggleSearch();
                    if (!vm.searchOpen) _searchCtrl.clear();
                  },
                ),
                const SizedBox(width: 6),
                KovaCircleButton(
                  icon: vm.isPrivate
                      ? CupertinoIcons.eye
                      : CupertinoIcons.eye_slash,
                  size: 36,
                  tooltip: 'Ẩn/hiện số dư',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    vm.togglePrivate();
                  },
                ),
                const SizedBox(width: 6),
                // Crisp native iOS Settings Gear icon (Ảnh 1!)
                KovaCircleButton(
                  icon: CupertinoIcons.gear_alt_fill,
                  size: 36,
                  tooltip: 'Cài đặt',
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 22),

        if (vm.searchOpen)
          KovaSurfaceCard(
            hero: true,
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              children: [
                Icon(CupertinoIcons.search, size: 17, color: p.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    onChanged: vm.setSearchQuery,
                    style: p.textStyle(size: 14),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Tìm Highlands, Grab, Shopee...',
                      hintStyle: p.textStyle(size: 14, color: p.muted),
                    ),
                  ),
                ),
                if (vm.searchQuery.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      vm.setSearchQuery('');
                    },
                    child: Text(
                      'Xóa',
                      style: p.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: p.muted,
                      ),
                    ),
                  ),
              ],
            ),
          )
        else ...[
          // Open Flagship Balance Hero
          Column(
            children: [
              Text(
                'Tổng số dư khả dụng',
                style: p.textStyle(
                  size: 12.5,
                  weight: FontWeight.w500,
                  color: p.muted,
                ),
              ),
              const SizedBox(height: 6),
              PrivacyBlurMorph(
                isPrivate: vm.isPrivate,
                child: RollingVndText(
                  amount: vm.totalBalance,
                  style: p.textStyle(
                    size: 40,
                    weight: FontWeight.w700,
                    letterSpacing: -1.1,
                    height: 1.05,
                    tabular: true,
                  ),
                  suffixStyle: p.textStyle(
                    size: 22,
                    weight: FontWeight.w500,
                    color: p.muted,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Compact clickable cashflow pills
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () {
                      vm.setStatsSegment(StatsSegment.income);
                      vm.setActiveTab(1);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.posSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: PrivacyBlurMorph(
                        isPrivate: vm.isPrivate,
                        child: Text(
                          '↓ +${VnFormat.shortVnd(vm.totalIncome)}',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: p.pos,
                            tabular: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      vm.setStatsSegment(StatsSegment.expense);
                      vm.setActiveTab(1);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.card,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: p.elevBtn,
                      ),
                      child: PrivacyBlurMorph(
                        isPrivate: vm.isPrivate,
                        child: Text(
                          '↑ −${VnFormat.shortVnd(vm.totalExpense)}',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: p.muted,
                            tabular: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // 4 Signature iOS Circular Action Buttons — ALL wired to real actions!
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _QuickActionCircle(
                    label: 'Ghi chi',
                    icon: CupertinoIcons.arrow_up_right,
                    background: p.brand,
                    iconColor: p.brandFg,
                    onTap: () => widget.onOpenAdd(type: TransactionType.expense),
                  ),
                  _QuickActionCircle(
                    label: 'Ghi thu',
                    icon: CupertinoIcons.arrow_down_left,
                    background: p.card,
                    iconColor: p.pos,
                    onTap: () => widget.onOpenAdd(type: TransactionType.income),
                  ),
                  _QuickActionCircle(
                    label: 'Chuyển',
                    icon: CupertinoIcons.arrow_right_arrow_left,
                    background: p.card,
                    iconColor: p.text,
                    onTap: widget.onOpenTransfer,
                  ),
                  _QuickActionCircle(
                    label: 'Gõ nhanh',
                    icon: CupertinoIcons.bolt_fill,
                    background: p.card,
                    iconColor: p.accent,
                    onTap: () => widget.onOpenAdd(
                      type: TransactionType.expense,
                      focusSmart: true,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Spending Pulse Hero Card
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
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: focusedCat != null
                                      ? Color(focusedCat.category.colorValue)
                                      : p.pos,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  focusedCat != null
                                      ? '${focusedCat.category.displayName} · Tháng ${vm.selectedMonth}'
                                      : 'Chi tiêu tháng ${vm.selectedMonth}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.textStyle(
                                    size: 12,
                                    weight: FontWeight.w500,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: PrivacyBlurMorph(
                              isPrivate: vm.isPrivate,
                              child: RollingVndText(
                                amount:
                                    focusedCat?.totalAmount ?? vm.totalExpense,
                                style: p.textStyle(
                                  size: 24,
                                  weight: FontWeight.w700,
                                  tabular: true,
                                ),
                                suffixStyle: p.textStyle(
                                  size: 14,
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            focusedCat != null && totCat > 0
                                ? '${((focusedCat.totalAmount / totCat) * 100).round()}% tổng chi'
                                : vm.totalBudget > 0
                                ? '${VnFormat.shortVnd(vm.dailySafeSpend)} / ngày'
                                : 'Chưa đặt mức',
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: p.accent,
                              tabular: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          vm.totalBudget > 0
                              ? 'Mức ${VnFormat.shortVnd(vm.totalBudget)}'
                              : 'Cài ở tab Quỹ',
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

                if (cats.isEmpty)
                  Container(
                    height: 12,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 14,
                    child: Row(
                      children: [
                        for (var i = 0; i < cats.length; i++) ...[
                          if (i > 0) const SizedBox(width: 5),
                          Expanded(
                            flex: ((cats[i].totalAmount /
                                        (totCat == 0 ? 1 : totCat)) *
                                    100)
                                .round()
                                .clamp(8, 100),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                vm.togglePulseCategory(cats[i].category);
                              },
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  end: vm.activePulseCategory ==
                                          cats[i].category
                                      ? 1.24
                                      : 1.0,
                                ),
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutQuart,
                                builder: (context, sy, child) =>
                                    Transform.scale(scaleY: sy, child: child),
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 180),
                                  opacity:
                                      vm.activePulseCategory != null &&
                                          vm.activePulseCategory !=
                                              cats[i].category
                                      ? 0.25
                                      : 1.0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Color(cats[i].category.colorValue),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: cats.take(4).map((c) {
                      final pct = totCat == 0
                          ? 0
                          : ((c.totalAmount / totCat) * 100).round();
                      final selected = vm.activePulseCategory == c.category;
                      return GestureDetector(
                        onTap: () => vm.togglePulseCategory(c.category),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(c.category.colorValue),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${c.category.displayName} ',
                              style: p.textStyle(
                                size: 12,
                                weight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: selected ? p.text : p.muted,
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: p.textStyle(
                                size: 12,
                                weight: FontWeight.w700,
                                tabular: true,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 22),

          // My Wallets Mini Carousel (or clean Empty CTA)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ví của tôi',
                style: p.textStyle(size: 14.5, weight: FontWeight.w700),
              ),
              GestureDetector(
                onTap: () {
                  if (vm.walletFilterId != null) {
                    vm.toggleWalletFilter(null);
                  } else if (vm.wallets.isEmpty) {
                    widget.onOpenAddWallet();
                  } else {
                    vm.setActiveTab(2);
                  }
                },
                child: Text(
                  vm.walletFilterId != null
                      ? 'Hiện tất cả'
                      : (vm.wallets.isEmpty ? '+ Thêm ví' : 'Xem tất cả'),
                  style: p.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: (vm.walletFilterId != null || vm.wallets.isEmpty)
                        ? p.accent
                        : p.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (vm.wallets.isEmpty)
            GestureDetector(
              onTap: widget.onOpenAddWallet,
              child: KovaSurfaceCard(
                radius: 22,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        CupertinoIcons.plus,
                        size: 19,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thêm ví hoặc thẻ ngân hàng',
                            style: p.textStyle(
                              size: 13.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Vietcombank, MoMo, Techcombank, Tiền mặt...',
                            style: p.textStyle(size: 12, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    Icon(CupertinoIcons.chevron_right, size: 15, color: p.muted),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: vm.wallets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final w = vm.wallets[idx];
                  final selected = vm.walletFilterId == w.id;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.toggleWalletFilter(w.id);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 150,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: w.gradientColors.map(Color.new).toList(),
                        ),
                        border: selected
                            ? Border.all(color: p.accent, width: 2.2)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Color(w.colorValue).withValues(alpha: 0.26),
                            blurRadius: 16,
                            spreadRadius: -5,
                            offset: const Offset(0, 9),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  w.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                w.cardNumber.length >= 4
                                    ? w.cardNumber.substring(
                                        w.cardNumber.length - 4,
                                      )
                                    : w.cardNumber,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                w.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 2),
                              PrivacyBlurMorph(
                                isPrivate: vm.isPrivate,
                                child: Text(
                                  '${w.balance < 0 ? '−' : ''}${VnFormat.shortVnd(w.balance)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],

        const SizedBox(height: 22),

        // Grouped Transactions Feed (or clean Empty State)
        if (grouped.isEmpty)
          KovaSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                Text(
                  vm.searchQuery.isNotEmpty
                      ? 'Không tìm thấy giao dịch phù hợp'
                      : 'Chưa có giao dịch trong tháng ${vm.selectedMonth}',
                  style: p.textStyle(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Chạm nút + bên dưới hoặc "Gõ nhanh" để ghi khoản thu chi đầu tiên.',
                  textAlign: TextAlign.center,
                  style: p.textStyle(size: 12.5, color: p.muted, height: 1.4),
                ),
              ],
            ),
          )
        else
          for (final entry in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key,
                    style: p.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                      color: p.muted,
                    ),
                  ),
                  Text(
                    VnFormat.signedVnd(
                      entry.value.fold<int>(
                        0,
                        (s, x) =>
                            s +
                            (x.type == TransactionType.income
                                ? x.amount
                                : -x.amount),
                      ),
                    ),
                    style: p.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                      color: p.muted,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
            KovaSurfaceCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: entry.value.map((tx) {
                  final walletName = vm.walletById(tx.walletId)?.name ?? 'Ví';
                  return _SwipeableTransactionRow(
                    key: ValueKey(tx.id),
                    tx: tx,
                    walletName: walletName,
                    isNew: vm.lastNewTxId == tx.id,
                    onTap: () => widget.onOpenTransactionDetail(tx),
                    onContextMenu: () => widget.onOpenTransactionContext(tx),
                    onDuplicate: () => vm.duplicateTransaction(tx.id),
                    onDelete: () => vm.deleteTransactionWithUndo(tx.id),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
          ],
      ],
    );
  }
}

class _QuickActionCircle extends StatelessWidget {
  const _QuickActionCircle({
    required this.label,
    required this.icon,
    required this.background,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
              boxShadow: p.elevBtn,
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(height: 7),
          Text(label, style: p.textStyle(size: 12, weight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _SwipeableTransactionRow extends StatefulWidget {
  const _SwipeableTransactionRow({
    super.key,
    required this.tx,
    required this.walletName,
    required this.isNew,
    required this.onTap,
    required this.onContextMenu,
    required this.onDuplicate,
    required this.onDelete,
  });

  final FinanceTransaction tx;
  final String walletName;
  final bool isNew;
  final VoidCallback onTap;
  final VoidCallback onContextMenu;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  State<_SwipeableTransactionRow> createState() =>
      _SwipeableTransactionRowState();
}

class _SwipeableTransactionRowState extends State<_SwipeableTransactionRow> {
  double _dragOffset = 0;

  void _closeSwipe() {
    if (_dragOffset != 0) setState(() => _dragOffset = 0);
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final tx = widget.tx;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    _closeSwipe();
                    widget.onDuplicate();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.accent,
                    ),
                    child: const Icon(
                      CupertinoIcons.doc_on_doc,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () {
                    _closeSwipe();
                    widget.onDelete();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.neg,
                    ),
                    child: const Icon(
                      CupertinoIcons.trash,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              if (_dragOffset < -20) {
                _closeSwipe();
              } else {
                widget.onTap();
              }
            },
            onLongPress: () {
              HapticFeedback.mediumImpact();
              widget.onContextMenu();
            },
            onSecondaryTap: widget.onContextMenu,
            onHorizontalDragUpdate: (d) {
              setState(() {
                _dragOffset = (_dragOffset + d.delta.dx).clamp(-104.0, 0.0);
              });
            },
            onHorizontalDragEnd: (_) {
              setState(() {
                _dragOffset = _dragOffset < -44 ? -98.0 : 0.0;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutQuart,
              transform: Matrix4.translationValues(_dragOffset, 0, 0),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: widget.isNew ? p.accentSoft : p.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  BrandSquircleBadge(
                    logoKey: tx.brandLogo,
                    colorValue: tx.brandColorValue,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.walletName} · ${tx.timeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(size: 12, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${tx.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(tx.amount)} ₫',
                    style: p.textStyle(
                      size: 14,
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
      ),
    );
  }
}
