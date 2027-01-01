import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/kova_native_service.dart';
import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_bank_card_artwork.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class WalletsTabView extends StatefulWidget {
  const WalletsTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
    required this.onQuickAddForWallet,
    required this.onOpenTransferSheet,
    required this.onOpenPayCreditCard,
    required this.onOpenAddWalletSheet,
    required this.onOpenEditWalletSheet,
    required this.onOpenAddRecurringSheet,
    required this.onOpenTransactionDetail,
    this.onOpenReconcileWalletSheet,
    this.isActiveTab = true,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;
  final ValueChanged<String> onQuickAddForWallet;
  final ValueChanged<WalletAccount> onOpenTransferSheet;
  final ValueChanged<WalletAccount> onOpenPayCreditCard;
  final VoidCallback onOpenAddWalletSheet;
  final ValueChanged<WalletAccount> onOpenEditWalletSheet;
  final VoidCallback onOpenAddRecurringSheet;
  final ValueChanged<FinanceTransaction> onOpenTransactionDetail;
  final ValueChanged<WalletAccount>? onOpenReconcileWalletSheet;
  final bool isActiveTab;

  @override
  State<WalletsTabView> createState() => _WalletsTabViewState();
}

class _WalletsTabViewState extends State<WalletsTabView> {
  // Isolated ValueNotifier so 3D tilt sheen NEVER triggers ListView setState()!
  final ValueNotifier<Offset?> _tiltNotifier = ValueNotifier<Offset?>(null);
  StreamSubscription<DeviceTiltReading>? _tiltSub;
  bool _tiltRunning = false;
  bool _fanExpanded = false;

  @override
  void initState() {
    super.initState();
    _syncTiltSubscription();
  }

  @override
  void didUpdateWidget(covariant WalletsTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActiveTab != widget.isActiveTab) {
      _syncTiltSubscription();
    }
  }

  void _syncTiltSubscription() {
    if (!widget.viewModel.nativeService.isNativeIos) return;
    if (widget.isActiveTab && !_tiltRunning) {
      _tiltRunning = true;
      unawaited(widget.viewModel.nativeService.startTiltUpdates());
      _tiltSub = widget.viewModel.nativeService.tiltStream.listen((reading) {
        if (!mounted || !widget.isActiveTab) return;
        final next = Offset(
          (0.5 + reading.dx * 0.42).clamp(0.05, 0.95),
          (0.5 + reading.dy * 0.42).clamp(0.05, 0.95),
        );
        final prev = _tiltNotifier.value;
        // Deadzone filter prevents micro hand tremors from triggering repaints
        if (prev == null || (next - prev).distance > 0.018) {
          _tiltNotifier.value = next;
        }
      });
    } else if (!widget.isActiveTab && _tiltRunning) {
      _tiltRunning = false;
      _tiltSub?.cancel();
      _tiltSub = null;
      _tiltNotifier.value = null;
      unawaited(widget.viewModel.nativeService.stopTiltUpdates());
    }
  }

  @override
  void dispose() {
    _tiltSub?.cancel();
    if (_tiltRunning && widget.viewModel.nativeService.isNativeIos) {
      unawaited(widget.viewModel.nativeService.stopTiltUpdates());
    }
    _tiltNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final deck = vm.wallets;
    final hasCredit = deck.any((w) => w.isCreditCard);

    return ListView(
      controller: widget.scrollController,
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
        // Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deck.isEmpty
                        ? 'Thêm thẻ ngân hàng hoặc ví điện tử'
                        : '${deck.length} ví đang quản lý · Chạm thẻ để chọn',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 12, color: p.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Ví của tôi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.textStyle(size: 26, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (deck.length >= 2) ...[
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _fanExpanded = !_fanExpanded);
                },
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: _fanExpanded ? p.accentSoft : p.card,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: p.elevBtn,
                  ),
                  child: Center(
                    child: Text(
                      _fanExpanded ? 'Thu gọn' : 'Xòe thẻ',
                      style: p.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: _fanExpanded ? p.accent : p.text,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (deck.isNotEmpty) ...[
              KovaCircleButton(
                icon: CupertinoIcons.ellipsis,
                tooltip: 'Sửa / Xóa ví đang chọn',
                onTap: () {
                  final active =
                      deck[vm.activeWalletStackIdx.clamp(0, deck.length - 1)];
                  widget.onOpenEditWalletSheet(active);
                },
              ),
              const SizedBox(width: 8),
            ],
            KovaCircleButton(
              icon: CupertinoIcons.plus,
              tooltip: 'Thêm ví mới',
              onTap: widget.onOpenAddWalletSheet,
            ),
          ],
        ),

        // Clear Cash vs Credit Card Debt Separation Strip
        if (hasCredit) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: KovaSurfaceCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tiền mặt & Ngân hàng',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                      const SizedBox(height: 3),
                      PrivacyBlurMorph(
                        isPrivate: vm.isPrivate,
                        child: Text(
                          '${VnFormat.shortVnd(vm.availableCashBalance)} ₫',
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
                child: KovaSurfaceCard(
                  radius: 20,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dư nợ thẻ tín dụng',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                      const SizedBox(height: 3),
                      PrivacyBlurMorph(
                        isPrivate: vm.isPrivate,
                        child: Text(
                          vm.totalCreditDebt > 0
                              ? '−${VnFormat.shortVnd(vm.totalCreditDebt)} ₫'
                              : '0 ₫',
                          style: p.textStyle(
                            size: 15,
                            weight: FontWeight.w700,
                            color: vm.totalCreditDebt > 0 ? p.neg : p.text,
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
        ],

        const SizedBox(height: 18),

        if (deck.isEmpty)
          _buildEmptyWalletsCard(p)
        else ...[
          _buildActiveWalletSection(p, vm, deck),
        ],

        const SizedBox(height: 18),

        // Recurring Bills Card with 1-Tap Pay, Add & Delete
        KovaSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Định kỳ sắp trừ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(size: 14.5, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: widget.onOpenAddRecurringSheet,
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
                        '+ Thêm',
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
              if (vm.recurringBills.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Text(
                      'Chưa có gói đăng ký hay hóa đơn định kỳ nào.',
                      style: p.textStyle(size: 12.5, color: p.muted),
                    ),
                  ),
                )
              else
                for (var i = 0; i < vm.recurringBills.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(
                    children: [
                      BrandSquircleBadge(
                        logoKey: vm.recurringBills[i].brandLogo,
                        colorValue: vm.recurringBills[i].gradientColors.first,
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
                                    vm.recurringBills[i].name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.textStyle(
                                      size: 14,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    vm.toggleRecurringAutoPay(
                                      vm.recurringBills[i].id,
                                      !vm.recurringBills[i].autoPay,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: vm.recurringBills[i].autoPay
                                          ? p.posSoft
                                          : p.cardSub,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      vm.recurringBills[i].autoPay
                                          ? 'Tự động'
                                          : 'Thủ công',
                                      style: p.textStyle(
                                        size: 10,
                                        weight: FontWeight.w700,
                                        color: vm.recurringBills[i].autoPay
                                            ? p.pos
                                            : p.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${vm.recurringBills[i].dueDateLabel} · ${vm.recurringBills[i].walletBadge}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: p.textStyle(size: 12, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${VnFormat.shortVnd(vm.recurringBills[i].amount)} ₫',
                            style: p.textStyle(
                              size: 13.5,
                              weight: FontWeight.w700,
                              tabular: true,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  vm.payRecurringBill(vm.recurringBills[i].id);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.accentSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Thanh toán',
                                    style: p.textStyle(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: p.accent,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => vm.deleteRecurringBill(
                                  vm.recurringBills[i].id,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    CupertinoIcons.minus_circle,
                                    size: 16,
                                    color: p.muted.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyWalletsCard(KovaPalette p) {
    return KovaSurfaceCard(
      hero: true,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              CupertinoIcons.creditcard_fill,
              size: 26,
              color: p.accent,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Chưa có thẻ hoặc ví nào',
            style: p.textStyle(size: 16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Thêm tài khoản ngân hàng, ví MoMo hoặc tiền mặt để theo dõi số dư tự động.',
            textAlign: TextAlign.center,
            style: p.textStyle(size: 13, color: p.muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final bankId in const [
                'mb',
                'vcb',
                'tcb',
                'acb',
                'tpbank',
                'momo',
                'zalopay',
                'cash',
              ])
                Builder(
                  builder: (context) {
                    final spec = KovaBankSpec.byId(bankId)!;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        widget.viewModel.addWallet(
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
                                maxWidth: 44,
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
                              '+ ${spec.shortName == spec.name ? spec.name : spec.name}',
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
          const SizedBox(height: 16),
          GestureDetector(
            onTap: widget.onOpenAddWalletSheet,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(CupertinoIcons.plus, size: 16, color: p.brandFg),
                  const SizedBox(width: 6),
                  Text(
                    'Thêm ví đầu tiên',
                    style: p.textStyle(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: p.brandFg,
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

  Widget _buildActiveWalletSection(
    KovaPalette p,
    KovaViewModel vm,
    List<WalletAccount> deck,
  ) {
    final activeIdx = vm.activeWalletStackIdx.clamp(0, deck.length - 1);
    final order = [
      for (var i = 0; i < deck.length; i++)
        if (i != activeIdx) i,
      activeIdx,
    ];
    final front = deck[activeIdx];
    final cardTxs = vm.monthTransactions
        .where((t) => t.walletId == front.id || t.toWalletId == front.id)
        .take(5)
        .toList();

    return Column(
      children: [
        // Unclipped Apple Wallet 3D Stacked / Fanned Card Deck
        AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          curve: KovaMotion.springCurve,
          height:
              (deck.length - 1) * (_fanExpanded ? 84.0 : 52.0) + 202.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var layer = 0; layer < order.length; layer++)
                _buildDeckCard(
                  wallet: deck[order[layer]],
                  deckIndex: order[layer],
                  layer: layer,
                  totalLayers: order.length,
                  isFront: layer == order.length - 1,
                  showShimmer: vm.shimmerWalletIdx == order[layer],
                  isPrivate: vm.isPrivate,
                ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        if (front.isCreditCard) ...[
          KovaSurfaceCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Hạn mức ${VnFormat.shortVnd(front.creditLimit!)}'
                        '${front.statementDay != null ? ' · Sao kê ngày ${front.statementDay}' : ''}'
                        '${front.paymentDueDay != null ? ' · Hạn TT ${front.paymentDueDay}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.textStyle(
                          size: 12,
                          color: p.muted,
                          tabular: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(front.creditUtilization * 100).round()}% đã dùng',
                      style: p.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: front.creditUtilization >= 0.8 ? p.neg : p.text,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: front.creditUtilization,
                    minHeight: 6,
                    backgroundColor: p.cardSub,
                    valueColor: AlwaysStoppedAnimation(
                      front.creditUtilization >= 0.8 ? p.neg : p.accent,
                    ),
                  ),
                ),
                if (front.creditDebt > 0 && deck.length >= 2) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Còn lại ${VnFormat.shortVnd(front.availableCredit)} ₫',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          widget.onOpenPayCreditCard(front);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Thanh toán dư nợ',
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
          const SizedBox(height: 14),
        ],

        // 3 Compact Crisp Actions for Active Card
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  widget.onQuickAddForWallet(front.id);
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: p.brand,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: p.elevBtn,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.plus, size: 15, color: p.brandFg),
                        const SizedBox(width: 5),
                        Text(
                          'Ghi chi',
                          style: p.textStyle(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: p.brandFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (deck.length < 2) {
                    vm.showToast('Cần ít nhất 2 ví để chuyển tiền');
                    return;
                  }
                  widget.onOpenTransferSheet(front);
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: p.elevBtn,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          CupertinoIcons.arrow_right_arrow_left,
                          size: 14,
                          color: p.text,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Chuyển',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.onOpenReconcileWalletSheet != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onOpenReconcileWalletSheet!(front);
                  },
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: p.elevBtn,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_shield,
                            size: 14,
                            color: p.accent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Đối soát',
                            style: p.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onOpenEditWalletSheet(front);
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: p.card,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: p.elevBtn,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.pencil, size: 14, color: p.text),
                        const SizedBox(width: 4),
                        Text(
                          'Sửa',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Per-Card Recent Transactions
        KovaSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Gần đây · ${front.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.textStyle(size: 14, weight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${cardTxs.length} mục',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                  ],
                ),
              ),
              if (cardTxs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Chưa có giao dịch tháng ${vm.selectedMonth} trên ví này.',
                    style: p.textStyle(size: 12.5, color: p.muted),
                  ),
                )
              else
                for (final tx in cardTxs)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => widget.onOpenTransactionDetail(tx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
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
                                  '${tx.dayLabel} · ${tx.timeLabel}',
                                  style: p.textStyle(size: 12, color: p.muted),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            tx.type == TransactionType.transfer
                                ? '⇄ ${VnFormat.vnd(tx.amount)} ₫'
                                : '${tx.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(tx.amount)} ₫',
                            style: p.textStyle(
                              size: 14,
                              weight: FontWeight.w700,
                              color: tx.type == TransactionType.income
                                  ? p.pos
                                  : (tx.type == TransactionType.transfer
                                        ? const Color(0xFF0EA5E9)
                                        : p.text),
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
      ],
    );
  }

  Widget _buildDeckCard({
    required WalletAccount wallet,
    required int deckIndex,
    required int layer,
    required int totalLayers,
    required bool isFront,
    required bool showShimmer,
    required bool isPrivate,
  }) {
    final bankSpec = KovaBankSpec.resolve(wallet.name, badge: wallet.badge);
    final cardGradient = (bankSpec?.cardGradient ?? wallet.gradientColors)
        .map(Color.new)
        .toList();
    final topY = layer * (_fanExpanded ? 84.0 : 52.0);
    final scale = totalLayers <= 1
        ? 1.0
        : (_fanExpanded
              ? (0.96 + (layer / (totalLayers - 1)) * 0.04)
              : (0.93 + (layer / (totalLayers - 1)) * 0.07));

    return AnimatedPositioned(
      key: ValueKey(wallet.id),
      duration: const Duration(milliseconds: 460),
      curve: KovaMotion.springCurve,
      top: topY,
      left: 0,
      right: 0,
      height: 198,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, box) {
            return MouseRegion(
              onHover: isFront
                  ? (e) {
                      _tiltNotifier.value = Offset(
                        (e.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
                        (e.localPosition.dy / 198).clamp(0.0, 1.0),
                      );
                    }
                  : null,
              onExit: isFront ? (_) => _tiltNotifier.value = null : null,
              child: GestureDetector(
                onTap: () {
                  if (!isFront || _fanExpanded) {
                    HapticFeedback.mediumImpact();
                    _tiltNotifier.value = null;
                    if (_fanExpanded) setState(() => _fanExpanded = false);
                    widget.viewModel.selectWalletStackIndex(deckIndex);
                  }
                },
                onLongPress: () {
                  HapticFeedback.mediumImpact();
                  widget.onOpenEditWalletSheet(wallet);
                },
                child: ValueListenableBuilder<Offset?>(
                  valueListenable: _tiltNotifier,
                  builder: (context, ptr, cardContent) {
                    final rotX = isFront && ptr != null
                        ? (0.5 - ptr.dy) * 0.16
                        : 0.0;
                    final rotY = isFront && ptr != null
                        ? (ptr.dx - 0.5) * 0.20
                        : 0.0;

                    return AnimatedContainer(
                      duration: Duration(
                        milliseconds: ptr != null && isFront ? 75 : 440,
                      ),
                      curve: ptr != null && isFront
                          ? Curves.easeOutCubic
                          : KovaMotion.springCurve,
                      transformAlignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0011)
                        ..scaleByDouble(scale, scale, 1.0, 1.0)
                        ..rotateX(rotX)
                        ..rotateY(rotY),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: cardGradient,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isFront ? 0.42 : 0.22,
                            ),
                            blurRadius: isFront ? 26 : 12,
                            spreadRadius: -8,
                            offset: Offset(0, isFront ? 14 : 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Stack(
                          children: [
                            // Sculpted 3D matte metallic relief matched to each bank's signature logo
                            Positioned.fill(
                              child: BankPlatinumReliefBackdrop(spec: bankSpec),
                            ),
                            if (isFront && ptr != null)
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: Alignment(
                                        ptr.dx * 2 - 1,
                                        ptr.dy * 2 - 1,
                                      ),
                                      radius: 0.65,
                                      colors: const [
                                        Color(0x3DFFFFFF),
                                        Color(0x00FFFFFF),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (isFront && showShimmer)
                              const Positioned.fill(
                                child: ShimmerSweepOverlay(),
                              ),
                            ?cardContent,
                          ],
                        ),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 17, 22, 18),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: bankSpec != null && bankSpec.hasAssetLogo
                                  ? BankLogoImage(
                                      spec: bankSpec,
                                      height: 24,
                                      maxWidth: 112,
                                      platinumSilver: true,
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            wallet.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFEFF3F9),
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(width: 10),
                            if (isFront)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const ContactlessWaveIcon(size: 13),
                                  const SizedBox(width: 6),
                                  Text(
                                    wallet.isCreditCard
                                        ? 'Credit'
                                        : (wallet.network == CardNetwork.ewallet
                                              ? 'E-Wallet'
                                              : 'Debit'),
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.86,
                                      ),
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Text(
                                isPrivate
                                    ? '••••••'
                                    : '${wallet.balance < 0 ? '−' : ''}${VnFormat.shortVnd(wallet.balance)}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              wallet.cardNumber,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.84),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.0,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (isFront)
                              Text(
                                wallet.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.62),
                                  fontSize: 11.5,
                                ),
                              ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    wallet.isCreditCard
                                        ? 'Dư nợ hiện tại'
                                        : (wallet.balance < 0
                                              ? 'Số dư âm'
                                              : 'Số dư khả dụng'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.64,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: PrivacyBlurMorph(
                                      isPrivate: isPrivate,
                                      child: Text(
                                        wallet.isCreditCard
                                            ? '${wallet.creditDebt > 0 ? '−' : ''}${VnFormat.vnd(wallet.creditDebt)} ₫'
                                            : '${wallet.balance < 0 ? '−' : ''}${VnFormat.vnd(wallet.balance)} ₫',
                                        style: const TextStyle(
                                          color: Color(0xFFF4F7FC),
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.5,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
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
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CardNetworkMark(network: wallet.network),
                                if (wallet.network != CardNetwork.ewallet)
                                  Text(
                                    'Platinum',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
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
