import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/cloud_sync_service.dart';
import '../../../../domain/models/finance_models.dart';
import '../../../../domain/use_cases/bank_sms_parser.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_avatar_circle.dart';
import '../../../core/widgets/kova_bank_card_artwork.dart';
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
    required this.onOpenFilterSheet,
    required this.onOpenMonthlyRecap,
    required this.onOpenSmsInAddSheet,
    required this.onOpenTransactionDetail,
    required this.onOpenTransactionContext,
    this.onOpenCreateTemplate,
    this.onOpenBatchSms,
    this.onOpenPayCreditCard,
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
  final VoidCallback onOpenFilterSheet;
  final VoidCallback onOpenMonthlyRecap;
  final ValueChanged<DetectedBankSms> onOpenSmsInAddSheet;
  final ValueChanged<FinanceTransaction> onOpenTransactionDetail;
  final ValueChanged<FinanceTransaction> onOpenTransactionContext;
  final VoidCallback? onOpenCreateTemplate;
  final VoidCallback? onOpenBatchSms;
  final ValueChanged<WalletAccount>? onOpenPayCreditCard;

  @override
  State<HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends State<HomeTabView> {
  final TextEditingController _searchCtrl = TextEditingController();
  int _monthStepDir = 1;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final cats = vm.expenseCategoryStats
        .where((c) => c.totalAmount > 0)
        .toList();
    final totCat = cats.fold<int>(0, (s, c) => s + c.totalAmount);
    final focusedCat = cats
        .where((c) => c.categoryKey == vm.activePulseCategoryKey)
        .firstOrNull;
    final filtered = vm.filteredTransactions;
    final alerts = vm.budgetAlerts;
    final upcomingDue = vm.upcomingDueItems;
    final sms = vm.detectedClipboardSms;
    final screenSize = MediaQuery.sizeOf(context);
    final isCompact = screenSize.height < 700 || screenSize.width < 380;

    final grouped = <String, List<FinanceTransaction>>{};
    for (final tx in filtered) {
      grouped.putIfAbsent(tx.dayLabel, () => []).add(tx);
    }

    return RefreshIndicator.adaptive(
      color: p.accent,
      onRefresh: () async {
        HapticFeedback.lightImpact();
        String? clipText;
        try {
          clipText = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
        } catch (_) {}
        await vm.refreshHome(clipboardText: clipText);
      },
      child: ListView(
        controller: widget.scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(
          isCompact ? 16 : 20,
          MediaQuery.paddingOf(context).top + 12,
          isCompact ? 16 : 20,
          120,
        ),
        children: [
          // Top Header Bar with Quick Month Stepper (< Tháng M >) + Gear Settings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(5, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: p.elevBtn,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _monthStepDir = -1);
                          vm.stepMonth(-1);
                        },
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.cardSub,
                          ),
                          child: Icon(
                            CupertinoIcons.chevron_left,
                            size: 12,
                            color: p.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onOpenMonthPicker();
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KovaAvatarCircle.fromSettings(
                              settings: vm.settings,
                              size: 22,
                              isDark: p.isDark,
                            ),
                            const SizedBox(width: 6),
                            ClipRect(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: KovaMotion.springCurve,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, anim) {
                                  final label =
                                      'Th${vm.selectedMonth}/${vm.selectedYear}';
                                  final isIncoming =
                                      child.key == ValueKey(label);
                                  final dx = isIncoming
                                      ? _monthStepDir * 0.45
                                      : -_monthStepDir * 0.35;
                                  return FadeTransition(
                                    opacity: anim,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: Offset(dx, 0),
                                        end: Offset.zero,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  );
                                },
                                child: Text(
                                  'Th${vm.selectedMonth}/${vm.selectedYear}',
                                  key: ValueKey(
                                    'Th${vm.selectedMonth}/${vm.selectedYear}',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.textStyle(
                                    size: 12.5,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ),
                            ),
                            if (vm.syncConfig.enabled) ...[
                              const SizedBox(width: 5),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: switch (vm.syncStatus.state) {
                                    CloudSyncState.connected => p.pos,
                                    CloudSyncState.connecting ||
                                    CloudSyncState.syncing =>
                                      const Color(0xFF0EA5E9),
                                    CloudSyncState.offline =>
                                      const Color(0xFFF59E0B),
                                    CloudSyncState.error => p.neg,
                                    CloudSyncState.disabled => p.muted,
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _monthStepDir = 1);
                          vm.stepMonth(1);
                        },
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: p.cardSub,
                          ),
                          child: Icon(
                            CupertinoIcons.chevron_right,
                            size: 12,
                            color: p.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                KovaCircleButton(
                  icon: vm.searchOpen
                      ? CupertinoIcons.xmark
                      : CupertinoIcons.search,
                  size: 36,
                  active: vm.searchOpen || vm.transactionFilter.isActive,
                  color: (vm.searchOpen || vm.transactionFilter.isActive)
                      ? p.accent
                      : p.text,
                  tooltip: 'Tìm & lọc giao dịch',
                  onTap: () {
                    HapticFeedback.lightImpact();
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

        // Smart Clipboard Bank SMS Detection Banner
        if (sms != null) ...[
          const SizedBox(height: 14),
          _BankSmsBanner(
            sms: sms,
            onQuickLog: () {
              HapticFeedback.mediumImpact();
              vm.quickAcceptClipboardSms();
            },
            onEdit: () {
              HapticFeedback.selectionClick();
              final captured = sms;
              vm.dismissClipboardSms();
              widget.onOpenSmsInAddSheet(captured);
            },
            onDismiss: vm.dismissClipboardSms,
          ),
        ],

        const SizedBox(height: 18),

        // Smooth animated Search Bar <-> Balance Hero morph!
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            reverseDuration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topCenter,
              children: [...previousChildren, ?currentChild],
            ),
            transitionBuilder: (child, anim) {
              final isSearch = child.key == const ValueKey('home_search_panel');
              return FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(0, isSearch ? -0.14 : 0.08),
                    end: Offset.zero,
                  ).animate(anim),
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: isSearch ? 0.95 : 0.97,
                      end: 1.0,
                    ).animate(anim),
                    child: child,
                  ),
                ),
              );
            },
            child: vm.searchOpen
                ? Column(
                    key: const ValueKey('home_search_panel'),
                    children: [
                      KovaSurfaceCard(
                        hero: true,
                        radius: 22,
                        padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.search,
                              size: 17,
                              color: p.accent,
                            ),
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
                                  hintStyle: p.textStyle(
                                    size: 14,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            ),
                            if (vm.searchQuery.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _searchCtrl.clear();
                                  vm.setSearchQuery('');
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.xmark_circle_fill,
                                    size: 16,
                                    color: p.muted,
                                  ),
                                ),
                              ),
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onOpenFilterSheet();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: vm.transactionFilter.isActive
                                      ? p.accent
                                      : p.cardSub,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.slider_horizontal_3,
                                      size: 14,
                                      color: vm.transactionFilter.isActive
                                          ? Colors.white
                                          : p.text,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      vm.transactionFilter.isActive
                                          ? 'Lọc (${vm.transactionFilter.activeCount})'
                                          : 'Lọc',
                                      style: p.textStyle(
                                        size: 12,
                                        weight: FontWeight.w600,
                                        color: vm.transactionFilter.isActive
                                            ? Colors.white
                                            : p.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (vm.transactionFilter.isActive ||
                          vm.searchQuery.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: p.cardSub,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${filtered.length} giao dịch · Chi −${VnFormat.shortVnd(vm.filteredExpenseTotal)}'
                                  '${vm.filteredIncomeTotal > 0 ? ' · Thu +${VnFormat.shortVnd(vm.filteredIncomeTotal)}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.textStyle(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ),
                              if (vm.transactionFilter.isActive)
                                GestureDetector(
                                  onTap: vm.clearTransactionFilter,
                                  child: Text(
                                    'Xóa lọc',
                                    style: p.textStyle(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  )
                : Column(
                    key: const ValueKey('home_hero_panel'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1:1 Scroll-Coupled Balance Hero + Apple Stocks Odometer!
                      RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: widget.scrollController,
                          builder: (context, child) {
                            final y = widget.scrollController.positions.length == 1
                                ? widget.scrollController.offset.clamp(
                                    0.0,
                                    130.0,
                                  )
                                : 0.0;
                            final t = (y / 130.0).clamp(0.0, 1.0);
                            return Opacity(
                              opacity: (1.0 - t * 0.65).clamp(0.35, 1.0),
                              child: Transform.translate(
                                offset: Offset(0, -t * 10.0),
                                child: Transform.scale(
                                  scale: 1.0 - t * 0.075,
                                  alignment: Alignment.topCenter,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: Column(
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
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  vm.togglePrivate();
                                },
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: PrivacyBlurMorph(
                                    isPrivate: vm.isPrivate,
                                    child: AppleOdometerVndText(
                                      amount: vm.totalBalance,
                                      style: p.textStyle(
                                        size: isCompact ? 34 : 40,
                                        weight: FontWeight.w700,
                                        letterSpacing: -1.1,
                                        height: 1.08,
                                        tabular: true,
                                      ),
                                      suffixStyle: p.textStyle(
                                        size: isCompact ? 18 : 22,
                                        weight: FontWeight.w500,
                                        color: p.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          const SizedBox(height: 12),

              // Compact clickable cashflow pills (+ credit card debt badge if any)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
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
                  if (vm.totalCreditDebt > 0)
                    GestureDetector(
                      onTap: () => vm.setActiveTab(2),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.negSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: PrivacyBlurMorph(
                          isPrivate: vm.isPrivate,
                          child: Text(
                            'Dư nợ thẻ −${VnFormat.shortVnd(vm.totalCreditDebt)}',
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: p.neg,
                              tabular: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 22),

              // 4 Signature iOS Circular Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _QuickActionCircle(
                    label: 'Ghi chi',
                    icon: CupertinoIcons.arrow_up_right,
                    background: p.brand,
                    iconColor: p.brandFg,
                    onTap: () =>
                        widget.onOpenAdd(type: TransactionType.expense),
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

              const SizedBox(height: 16),

              // 1-Tap Pinned Quick Templates Strip + Batch SMS Shortcut
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    for (final tpl in vm.quickTemplates) ...[
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          vm.executeQuickTemplate(tpl.id);
                        },
                        onLongPress: () {
                          HapticFeedback.lightImpact();
                          vm.deleteQuickTemplate(tpl.id);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.fromLTRB(7, 0, 12, 0),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: p.elevBtn,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BrandSquircleBadge(
                                logoKey: tpl.brandLogo,
                                colorValue: tpl.brandColorValue,
                                size: 22,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '${tpl.title} · ${VnFormat.shortVnd(tpl.amount)}',
                                style: p.textStyle(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (widget.onOpenCreateTemplate != null)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onOpenCreateTemplate!();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.pin_fill,
                                size: 12,
                                color: p.accent,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                vm.quickTemplates.isEmpty
                                    ? '+ Ghim mẫu 1 chạm'
                                    : '+ Mẫu',
                                style: p.textStyle(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (widget.onOpenBatchSms != null)
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          widget.onOpenBatchSms!();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: p.card,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: p.elevBtn,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.doc_on_clipboard,
                                size: 12,
                                color: p.muted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Nhập nhiều SMS',
                                style: p.textStyle(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),

          // Upcoming Due Bills & Credit Cards Reminder Strip (next 3 days)
          if (upcomingDue.isNotEmpty) ...[
            const SizedBox(height: 16),
            KovaSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.bell_fill,
                        size: 13.5,
                        color: const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Sắp đến hạn (${upcomingDue.length})',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < upcomingDue.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Row(
                      children: [
                        BrandSquircleBadge(
                          logoKey: upcomingDue[i].brandLogo,
                          colorValue: upcomingDue[i].colorValue,
                          size: 36,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                upcomingDue[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(
                                  size: 13.5,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${upcomingDue[i].subtitle} · ${VnFormat.shortVnd(upcomingDue[i].amount)} ₫',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(
                                  size: 11.5,
                                  color: p.muted,
                                  tabular: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            final due = upcomingDue[i];
                            if (due.isCreditCard &&
                                due.creditWalletId != null) {
                              final w = vm.walletById(due.creditWalletId!);
                              if (w != null &&
                                  widget.onOpenPayCreditCard != null) {
                                widget.onOpenPayCreditCard!(w);
                              }
                            } else if (due.billId != null) {
                              vm.payRecurringBill(due.billId!);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Trả ngay',
                              style: p.textStyle(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: p.accent,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],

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
                                      ? Color(focusedCat.colorValue)
                                      : p.pos,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  focusedCat != null
                                      ? '${focusedCat.name} · Tháng ${vm.selectedMonth}'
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
                        if (vm.monthTransactions.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onOpenMonthlyRecap();
                            },
                            child: Text(
                              'Tổng kết tháng ›',
                              style: p.textStyle(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: p.accent,
                              ),
                            ),
                          )
                        else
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

                // Budget Warning Pill (>= 80% or >= 100%)
                if (alerts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => vm.setActiveTab(3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: alerts.first.isOverBudget
                            ? p.negSoft
                            : const Color(0x26F59E0B),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.exclamationmark_triangle_fill,
                            size: 14,
                            color: alerts.first.isOverBudget
                                ? p.neg
                                : const Color(0xFFD97706),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              alerts.first.isOverBudget
                                  ? '${alerts.first.categoryName} đã vượt mức (${alerts.first.percent}%)'
                                  : '${alerts.first.categoryName} đã dùng ${alerts.first.percent}% hạn mức',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: p.textStyle(
                                size: 12,
                                weight: FontWeight.w600,
                                color: alerts.first.isOverBudget
                                    ? p.neg
                                    : const Color(0xFFD97706),
                              ),
                            ),
                          ),
                          if (alerts.length > 1)
                            Text(
                              '+${alerts.length - 1}',
                              style: p.textStyle(
                                size: 11.5,
                                weight: FontWeight.w700,
                                color: alerts.first.isOverBudget
                                    ? p.neg
                                    : const Color(0xFFD97706),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],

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
                                vm.togglePulseCategoryByKey(
                                  cats[i].categoryKey,
                                );
                              },
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  end: vm.activePulseCategoryKey ==
                                          cats[i].categoryKey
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
                                      vm.activePulseCategoryKey != null &&
                                          vm.activePulseCategoryKey !=
                                              cats[i].categoryKey
                                      ? 0.25
                                      : 1.0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Color(cats[i].colorValue),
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
                      final selected =
                          vm.activePulseCategoryKey == c.categoryKey;
                      return GestureDetector(
                        onTap: () => vm.togglePulseCategoryByKey(c.categoryKey),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(c.colorValue),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${c.name} ',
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

          // My Wallets Mini Carousel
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
            KovaSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Tạo ví đầu tiên trong 1 chạm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 13.5,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: widget.onOpenAddWallet,
                        child: Text(
                          'Tùy chỉnh ›',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: p.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final bankId in const [
                        'mb',
                        'vcb',
                        'tcb',
                        'acb',
                        'momo',
                        'cash',
                      ])
                        Builder(
                          builder: (context) {
                            final spec = KovaBankSpec.byId(bankId)!;
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                vm.addWallet(
                                  name: spec.name,
                                  label: spec.defaultLabel,
                                  initialBalance: 0,
                                  network: spec.defaultNetwork,
                                  colorValue: spec.brandColor,
                                  gradientColors: spec.cardGradient,
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: p.cardSub,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (spec.hasAssetLogo) ...[
                                      BankLogoImage(
                                        spec: spec,
                                        height: 14,
                                        maxWidth: 42,
                                        platinumSilver: p.isDark,
                                      ),
                                      const SizedBox(width: 6),
                                    ] else ...[
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(spec.brandColor),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Text(
                                      '+ ${spec.name}',
                                      style: p.textStyle(
                                        size: 12,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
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
                  final bankSpec = KovaBankSpec.resolve(
                    w.name,
                    badge: w.badge,
                  );
                  final miniGradient =
                      (bankSpec?.cardGradient ?? w.gradientColors)
                          .map(Color.new)
                          .toList();
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.toggleWalletFilter(w.id);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 158,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: miniGradient,
                        ),
                        border: selected
                            ? Border.all(color: p.accent, width: 2.2)
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 16,
                            spreadRadius: -5,
                            offset: const Offset(0, 9),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          selected ? 20 : 22,
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: BankPlatinumReliefBackdrop(
                                spec: bankSpec,
                                compact: true,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child:
                                              bankSpec != null &&
                                                  bankSpec.hasAssetLogo
                                              ? BankLogoImage(
                                                  spec: bankSpec,
                                                  height: 17,
                                                  maxWidth: 78,
                                                  platinumSilver: true,
                                                )
                                              : Text(
                                                  w.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        w.cardNumber.length >= 4
                                            ? w.cardNumber.substring(
                                                w.cardNumber.length - 4,
                                              )
                                            : w.cardNumber,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.68,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.isCreditCard
                                            ? 'Dư nợ tín dụng'
                                            : w.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.72,
                                          ),
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      PrivacyBlurMorph(
                                        isPrivate: vm.isPrivate,
                                        child: Text(
                                          w.isCreditCard
                                              ? (w.creditDebt > 0
                                                    ? '−${VnFormat.shortVnd(w.creditDebt)}'
                                                    : '0 đ')
                                              : '${w.balance < 0 ? '−' : ''}${VnFormat.shortVnd(w.balance)}',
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
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
                    ],
                  ),
          ),
        ),

        const SizedBox(height: 22),

        // Grouped Transactions Feed
        if (grouped.isEmpty)
          KovaSurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                Text(
                  (vm.searchQuery.isNotEmpty || vm.transactionFilter.isActive)
                      ? 'Không tìm thấy giao dịch phù hợp'
                      : 'Chưa có giao dịch trong tháng ${vm.selectedMonth}',
                  style: p.textStyle(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Chạm nút + (hoặc giữ + để nói) để ghi khoản thu chi đầu tiên.',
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
                      entry.value.fold<int>(0, (s, x) {
                        if (x.type == TransactionType.transfer) return s;
                        return s +
                            (x.type == TransactionType.income
                                ? x.amount
                                : -x.amount);
                      }),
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
                  final fromName = vm.walletById(tx.walletId)?.name ?? 'Ví';
                  final subtitleWallet =
                      tx.type == TransactionType.transfer &&
                          tx.toWalletId != null
                      ? '$fromName → ${vm.walletById(tx.toWalletId!)?.name ?? 'Ví'}'
                      : fromName;
                  return _SwipeableTransactionRow(
                    key: ValueKey(tx.id),
                    tx: tx,
                    walletName: subtitleWallet,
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
      ),
    );
  }
}

class _BankSmsBanner extends StatelessWidget {
  const _BankSmsBanner({
    required this.sms,
    required this.onQuickLog,
    required this.onEdit,
    required this.onDismiss,
  });

  final DetectedBankSms sms;
  final VoidCallback onQuickLog;
  final VoidCallback onEdit;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final isInc = sms.type == TransactionType.income;
    return KovaSurfaceCard(
      hero: true,
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandSquircleBadge(
                logoKey: sms.brandLogo,
                colorValue: sms.brandColorValue,
                size: 38,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Phát hiện biến động ${sms.bankName}',
                      style: p.textStyle(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                    Text(
                      '${sms.title} · ${isInc ? '+' : '−'}${VnFormat.vnd(sms.amount)} ₫',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(
                        size: 13.5,
                        weight: FontWeight.w700,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDismiss,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'Xem & sửa',
                        style: p.textStyle(size: 12.5, weight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: onQuickLog,
                  child: Container(
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'Ghi ngay',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: p.brandFg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCircle extends StatefulWidget {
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
  State<_QuickActionCircle> createState() => _QuickActionCircleState();
}

class _QuickActionCircleState extends State<_QuickActionCircle>
    with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _burstCtrl;

  @override
  void initState() {
    super.initState();
    _burstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _burstCtrl.dispose();
    super.dispose();
  }

  void _fire() {
    HapticFeedback.lightImpact();
    _burstCtrl.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final ringColor = widget.background == p.card
        ? widget.iconColor
        : widget.background;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        _fire();
      },
      onTapCancel: () => setState(() => _down = false),
      child: Column(
        children: [
          SizedBox(
            width: 50,
            height: 50,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _burstCtrl,
                  builder: (context, _) {
                    if (!_burstCtrl.isAnimating && _burstCtrl.value == 0) {
                      return const SizedBox.shrink();
                    }
                    final t = Curves.easeOutCubic.transform(_burstCtrl.value);
                    return IgnorePointer(
                      child: Transform.scale(
                        scale: 1.0 + 0.48 * t,
                        child: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: ringColor.withValues(
                                alpha: (1.0 - t) * 0.42,
                              ),
                              width: 2.2 * (1.0 - t * 0.55),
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
                  scale: _down ? 0.85 : 1.0,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.background,
                      boxShadow: p.elevBtn,
                    ),
                    child: AnimatedBuilder(
                      animation: _burstCtrl,
                      builder: (context, child) {
                        final bounce =
                            _burstCtrl.isAnimating
                                ? -3.0 *
                                      (1.0 -
                                          ((_burstCtrl.value * 2 - 1).abs()))
                                : 0.0;
                        return Transform.translate(
                          offset: Offset(0, bounce),
                          child: child,
                        );
                      },
                      child: Icon(
                        widget.icon,
                        size: 20,
                        color: widget.iconColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 110),
            opacity: _down ? 0.68 : 1.0,
            child: Text(
              widget.label,
              style: p.textStyle(size: 12, weight: FontWeight.w500),
            ),
          ),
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
    final isTransfer = tx.type == TransactionType.transfer;
    final isIncome = tx.type == TransactionType.income;

    final revealRatio = (-_dragOffset / 96.0).clamp(0.0, 1.0);
    final actionScale = 0.45 + 0.55 * revealRatio;

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.centerRight,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Transform.scale(
                scale: actionScale,
                alignment: Alignment.centerRight,
                child: Opacity(
                  opacity: revealRatio.clamp(0.0, 1.0),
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
                duration: const Duration(milliseconds: 280),
                curve: KovaMotion.springCurve,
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
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                tx.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (tx.receiptImagePath != null) ...[
                              const SizedBox(width: 5),
                              Icon(
                                CupertinoIcons.photo,
                                size: 12,
                                color: p.accent,
                              ),
                            ],
                          ],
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
                    isTransfer
                        ? '⇄ ${VnFormat.vnd(tx.amount)} ₫'
                        : '${isIncome ? '+' : '−'}${VnFormat.vnd(tx.amount)} ₫',
                    style: p.textStyle(
                      size: 14,
                      weight: FontWeight.w700,
                      color: isIncome
                          ? p.pos
                          : (isTransfer ? const Color(0xFF0EA5E9) : p.text),
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}
