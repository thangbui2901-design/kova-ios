import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class WalletsTabView extends StatefulWidget {
  const WalletsTabView({
    super.key,
    required this.viewModel,
    required this.scrollController,
    required this.onQuickAddForWallet,
    required this.onOpenTransferSheet,
    required this.onOpenAddWalletSheet,
    required this.onOpenTransactionDetail,
  });

  final KovaViewModel viewModel;
  final ScrollController scrollController;
  final ValueChanged<String> onQuickAddForWallet;
  final ValueChanged<WalletAccount> onOpenTransferSheet;
  final VoidCallback onOpenAddWalletSheet;
  final ValueChanged<FinanceTransaction> onOpenTransactionDetail;

  @override
  State<WalletsTabView> createState() => _WalletsTabViewState();
}

class _WalletsTabViewState extends State<WalletsTabView> {
  Offset? _frontCardPointer;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final deck = vm.wallets.take(3).toList();
    if (deck.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeIdx = vm.activeWalletStackIdx.clamp(0, deck.length - 1);
    final order = [
      for (var i = 0; i < deck.length; i++)
        if (i != activeIdx) i,
      activeIdx,
    ];
    final front = deck[activeIdx];
    final cardTxs = vm.transactions
        .where((t) => t.walletId == front.id)
        .take(4)
        .toList();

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
                    '${deck.length} thẻ đang liên kết · Chạm để đổi',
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
            const SizedBox(width: 10),
            KovaCircleButton(
              icon: CupertinoIcons.plus,
              tooltip: 'Thêm ví mới',
              onTap: widget.onOpenAddWalletSheet,
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Unclipped Apple Wallet Stacked Card Deck (52px peeking headers!)
        SizedBox(
          height: (deck.length - 1) * 52.0 + 202.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var layer = 0; layer < order.length; layer++)
                _buildDeckCard(
                  wallet: deck[order[layer]],
                  deckIndex: order[layer],
                  layer: layer,
                  isFront: layer == order.length - 1,
                  showShimmer: vm.shimmerWalletIdx == order[layer],
                  isPrivate: vm.isPrivate,
                ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Credit Limit & Statement Bar (when credit card is front)
        if (front.creditLimit != null && front.creditLimit! > 0) ...[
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
                        '${front.statementNote ?? 'Hạn mức'} · ${VnFormat.shortVnd(front.creditLimit!)}',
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
                      '${((front.balance.abs() / front.creditLimit!) * 100).round()}% đã dùng',
                      style: p.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (front.balance.abs() / front.creditLimit!).clamp(
                      0.0,
                      1.0,
                    ),
                    minHeight: 6,
                    backgroundColor: p.cardSub,
                    valueColor: AlwaysStoppedAnimation(p.accent),
                  ),
                ),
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
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  widget.onOpenTransferSheet(front);
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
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
                        const SizedBox(width: 5),
                        Text(
                          'Chuyển ví',
                          style: p.textStyle(
                            size: 12.5,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  vm.filterHomeByWallet(front.id);
                },
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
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
                          CupertinoIcons.list_bullet,
                          size: 15,
                          color: p.text,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Lịch sử',
                          style: p.textStyle(
                            size: 12.5,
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
                    'Chưa có giao dịch trên ví này.',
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
        ),

        const SizedBox(height: 18),

        // Recurring Bills Card
        KovaSurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Định kỳ sắp trừ',
                style: p.textStyle(size: 14.5, weight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < vm.recurringBills.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                Row(
                  children: [
                    BrandSquircleBadge(
                      logoKey: vm.recurringBills[i].brandLogo,
                      colorValue: vm.recurringBills[i].gradientColors.first,
                      gradientColors: vm.recurringBills[i].gradientColors,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vm.recurringBills[i].name,
                            style: p.textStyle(
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${vm.recurringBills[i].dueDateLabel} · ${vm.recurringBills[i].walletBadge}',
                            style: p.textStyle(size: 12, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${VnFormat.vnd(vm.recurringBills[i].amount)} ₫',
                      style: p.textStyle(
                        size: 14,
                        weight: FontWeight.w700,
                        tabular: true,
                      ),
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

  Widget _buildDeckCard({
    required WalletAccount wallet,
    required int deckIndex,
    required int layer,
    required bool isFront,
    required bool showShimmer,
    required bool isPrivate,
  }) {
    final topY = layer * 52.0;
    final scale = 0.93 + layer * 0.035;
    final rotX = isFront && _frontCardPointer != null
        ? (0.5 - _frontCardPointer!.dy) * 0.16
        : 0.0;
    final rotY = isFront && _frontCardPointer != null
        ? (_frontCardPointer!.dx - 0.5) * 0.2
        : 0.0;

    return AnimatedPositioned(
      key: ValueKey(wallet.id),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      top: topY,
      left: 0,
      right: 0,
      height: 198,
      child: LayoutBuilder(
        builder: (context, box) {
          return MouseRegion(
            onHover: isFront
                ? (e) {
                    setState(() {
                      _frontCardPointer = Offset(
                        (e.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
                        (e.localPosition.dy / 198).clamp(0.0, 1.0),
                      );
                    });
                  }
                : null,
            onExit: isFront
                ? (_) => setState(() => _frontCardPointer = null)
                : null,
            child: GestureDetector(
              onTap: () {
                if (!isFront) {
                  HapticFeedback.mediumImpact();
                  setState(() => _frontCardPointer = null);
                  widget.viewModel.selectWalletStackIndex(deckIndex);
                }
              },
              child: AnimatedContainer(
                duration: Duration(
                  milliseconds: _frontCardPointer != null && isFront ? 70 : 400,
                ),
                curve: Curves.easeOutCubic,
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
                    colors: wallet.gradientColors.map(Color.new).toList(),
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 0.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isFront ? 0.44 : 0.24,
                      ),
                      blurRadius: isFront ? 38 : 18,
                      spreadRadius: -10,
                      offset: Offset(0, isFront ? 20 : 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Stack(
                    children: [
                      // Decorative satin ring
                      Positioned(
                        right: -36,
                        bottom: -48,
                        child: Container(
                          width: 170,
                          height: 170,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.055),
                              width: 22,
                            ),
                          ),
                        ),
                      ),

                      // Specular glare on front card
                      if (isFront && _frontCardPointer != null)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(
                                  _frontCardPointer!.dx * 2 - 1,
                                  _frontCardPointer!.dy * 2 - 1,
                                ),
                                radius: 0.65,
                                colors: const [
                                  Color(0x45FFFFFF),
                                  Color(0x00FFFFFF),
                                ],
                              ),
                            ),
                          ),
                        ),

                      if (isFront && showShimmer)
                        const Positioned.fill(child: ShimmerSweepOverlay()),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Top Header Row (100% cleanly visible on peeking back cards)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          wallet.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (isFront) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          '· ${wallet.label}',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.62,
                                            ),
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isFront)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const ContactlessWaveIcon(size: 14),
                                      const SizedBox(width: 6),
                                      Text(
                                        wallet.cardNumber,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.78,
                                          ),
                                          fontSize: 12,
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
                                      color: Colors.white.withValues(
                                        alpha: 0.92,
                                      ),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),

                            // Physical EMV Chip
                            Align(
                              alignment: Alignment.centerLeft,
                              child: wallet.hasChip
                                  ? const EmvChipBadge(width: 34, height: 24)
                                  : const SizedBox(height: 24),
                            ),

                            // Bottom Balance + Network Logo
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        wallet.balance < 0
                                            ? 'Dư nợ hiện tại'
                                            : 'Số dư khả dụng',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.68,
                                          ),
                                          fontSize: 11.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: PrivacyBlurMorph(
                                          isPrivate: isPrivate,
                                          child: Text(
                                            '${wallet.balance < 0 ? '−' : ''}${VnFormat.vnd(wallet.balance)} ₫',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 25,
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
                                const SizedBox(width: 8),
                                CardNetworkMark(network: wallet.network),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
