import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../domain/models/finance_models.dart';
import '../domain/utils/vn_format.dart';
import 'core/state/kova_view_model.dart';
import 'core/theme/kova_theme.dart';
import 'core/widgets/kova_brand_logo.dart';
import 'core/widgets/kova_micro_widgets.dart';
import 'core/widgets/liquid_glass_dock.dart';
import 'features/add_transaction/views/add_transaction_sheet.dart';
import 'features/auth/views/splash_lock_overlay.dart';
import 'features/home/views/home_tab_view.dart';
import 'features/home/views/kova_modal_sheets.dart';
import 'features/plan/views/plan_tab_view.dart';
import 'features/settings/views/settings_sheet.dart';
import 'features/stats/views/stats_tab_view.dart';
import 'features/wallets/views/wallets_tab_view.dart';

enum _ActiveModalType {
  none,
  add,
  detail,
  topUpGoal,
  createGoal,
  transfer,
  addWallet,
  editWallet,
  addRecurring,
  monthPicker,
  settings,
}

class KovaAppShell extends StatefulWidget {
  const KovaAppShell({super.key, required this.viewModel});

  final KovaViewModel viewModel;

  @override
  State<KovaAppShell> createState() => _KovaAppShellState();
}

class _KovaAppShellState extends State<KovaAppShell>
    with WidgetsBindingObserver {
  final ScrollController _homeScroll = ScrollController();
  final ScrollController _statsScroll = ScrollController();
  final ScrollController _walletsScroll = ScrollController();
  final ScrollController _planScroll = ScrollController();

  bool _showStickyBalance = false;
  bool _dockMinimized = false;
  double _lastScrollOffset = 0;

  _ActiveModalType _modal = _ActiveModalType.none;
  TransactionType _addType = TransactionType.expense;
  String _addWalletId = '';
  bool _addFocusSmart = false;
  FinanceTransaction? _detailTx;
  FinanceTransaction? _contextTx;
  SavingGoal? _activeGoal;
  WalletAccount? _transferFromWallet;
  WalletAccount? _editingWallet;

  bool _backgroundShieldActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homeScroll.addListener(() => _onScroll(_homeScroll, isHome: true));
    _statsScroll.addListener(() => _onScroll(_statsScroll, isHome: false));
    _walletsScroll.addListener(() => _onScroll(_walletsScroll, isHome: false));
    _planScroll.addListener(() => _onScroll(_planScroll, isHome: false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _homeScroll.dispose();
    _statsScroll.dispose();
    _walletsScroll.dispose();
    _planScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = widget.viewModel.settings.privacyBlurOnBackground;
    final shouldShield =
        enabled &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden);
    if (shouldShield != _backgroundShieldActive) {
      setState(() => _backgroundShieldActive = shouldShield);
    }
  }

  void _onScroll(ScrollController ctrl, {required bool isHome}) {
    if (!ctrl.hasClients) return;
    final y = ctrl.offset;
    final sticky = isHome && !widget.viewModel.searchOpen && y > 105;
    var dockMin = _dockMinimized;
    if (y > _lastScrollOffset + 12 && y > 64) {
      dockMin = true;
    } else if (y < _lastScrollOffset - 8 || y <= 30) {
      dockMin = false;
    }
    _lastScrollOffset = y;

    if (sticky != _showStickyBalance || dockMin != _dockMinimized) {
      setState(() {
        _showStickyBalance = sticky;
        _dockMinimized = dockMin;
      });
    }
  }

  void _closeModal() {
    setState(() => _modal = _ActiveModalType.none);
  }

  void _openAdd({
    TransactionType type = TransactionType.expense,
    bool focusSmart = false,
    String? walletId,
  }) {
    setState(() {
      _addType = type;
      _addFocusSmart = focusSmart;
      _addWalletId =
          walletId ?? (widget.viewModel.wallets.firstOrNull?.id ?? '');
      _modal = _ActiveModalType.add;
    });
  }

  void _openTransferFromHome() {
    final wallets = widget.viewModel.wallets;
    if (wallets.length < 2) {
      widget.viewModel.showToast(
        'Cần ít nhất 2 ví để chuyển tiền · Hãy thêm ví mới',
      );
      setState(() => _modal = _ActiveModalType.addWallet);
      return;
    }
    setState(() {
      _transferFromWallet = wallets.first;
      _modal = _ActiveModalType.transfer;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final palette = KovaPalette.resolve(
          isDark: vm.settings.isDarkMode,
          accent: vm.settings.accent,
        );

        SystemChrome.setSystemUIOverlayStyle(
          palette.isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
        );

        return KovaThemeScope(
          palette: palette,
          child: Scaffold(
            backgroundColor: palette.bg,
            resizeToAvoidBottomInset: false,
            body: LayoutBuilder(
              builder: (context, constraints) {
                final isWideDesktop = constraints.maxWidth > 540;
                final core = _buildPhoneViewport(palette, vm);
                if (!isWideDesktop) return core;

                return Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.35),
                      radius: 1.15,
                      colors: palette.isDark
                          ? const [Color(0xFF102019), Color(0xFF06080C)]
                          : const [Color(0xFFEAF1EE), Color(0xFFDCE3EC)],
                    ),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 16,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: 416,
                          maxHeight: 860,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16171B),
                            borderRadius: BorderRadius.circular(54),
                            border: Border.all(
                              color: const Color(0xFF333640),
                              width: 2.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x55000000),
                                blurRadius: 54,
                                spreadRadius: -6,
                                offset: Offset(0, 28),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(44),
                            child: core,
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
      },
    );
  }

  /// Full-bleed edge-to-edge viewport — ZERO background shrinking or black gaps!
  Widget _buildPhoneViewport(KovaPalette p, KovaViewModel vm) {
    final hasSheet = _modal != _ActiveModalType.none;

    return ColoredBox(
      color: p.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Main App Stage (ALWAYS 100% full-bleed — zero shrink, zero black border!)
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.bg,
              gradient: RadialGradient(
                center: const Alignment(0, -1.05),
                radius: 1.15,
                colors: [p.bgGlowColor, p.bg],
                stops: const [0.0, 0.58],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Keep all 4 tabs alive in IndexedStack for 120fps instant tab switch
                IndexedStack(
                  index: vm.activeTab,
                  children: [
                    HomeTabView(
                      viewModel: vm,
                      scrollController: _homeScroll,
                      onOpenAdd: _openAdd,
                      onOpenTransfer: _openTransferFromHome,
                      onOpenMonthPicker: () =>
                          setState(() => _modal = _ActiveModalType.monthPicker),
                      onOpenAddWallet: () =>
                          setState(() => _modal = _ActiveModalType.addWallet),
                      onOpenSettings: () =>
                          setState(() => _modal = _ActiveModalType.settings),
                      onOpenTransactionDetail: (tx) => setState(() {
                        _detailTx = tx;
                        _modal = _ActiveModalType.detail;
                      }),
                      onOpenTransactionContext: (tx) =>
                          setState(() => _contextTx = tx),
                    ),
                    StatsTabView(
                      viewModel: vm,
                      scrollController: _statsScroll,
                    ),
                    WalletsTabView(
                      viewModel: vm,
                      scrollController: _walletsScroll,
                      onQuickAddForWallet: (wId) => _openAdd(
                        type: TransactionType.expense,
                        walletId: wId,
                      ),
                      onOpenTransferSheet: (wallet) => setState(() {
                        _transferFromWallet = wallet;
                        _modal = _ActiveModalType.transfer;
                      }),
                      onOpenAddWalletSheet: () =>
                          setState(() => _modal = _ActiveModalType.addWallet),
                      onOpenEditWalletSheet: (wallet) => setState(() {
                        _editingWallet = wallet;
                        _modal = _ActiveModalType.editWallet;
                      }),
                      onOpenAddRecurringSheet: () => setState(
                        () => _modal = _ActiveModalType.addRecurring,
                      ),
                      onOpenTransactionDetail: (tx) => setState(() {
                        _detailTx = tx;
                        _modal = _ActiveModalType.detail;
                      }),
                    ),
                    PlanTabView(
                      viewModel: vm,
                      scrollController: _planScroll,
                      onTapGoal: (goal) => setState(() {
                        _activeGoal = goal;
                        _modal = _ActiveModalType.topUpGoal;
                      }),
                      onCreateGoal: () =>
                          setState(() => _modal = _ActiveModalType.createGoal),
                    ),
                  ],
                ),

                // Collapsing Sticky Balance Bar (Home scroll > 105px)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 16,
                  right: 16,
                  child: IgnorePointer(
                    ignoring: !_showStickyBalance || vm.activeTab != 0,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutQuart,
                      offset: (_showStickyBalance && vm.activeTab == 0)
                          ? Offset.zero
                          : const Offset(0, -0.45),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: (_showStickyBalance && vm.activeTab == 0)
                            ? 1.0
                            : 0.0,
                        child: GestureDetector(
                          onTap: () => _homeScroll.animateTo(
                            0,
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutQuart,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                decoration: BoxDecoration(
                                  color: p.dockBg,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: p.elev1,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Tổng số dư',
                                      style: p.textStyle(
                                        size: 12.5,
                                        color: p.muted,
                                      ),
                                    ),
                                    PrivacyBlurMorph(
                                      isPrivate: vm.isPrivate,
                                      child: Text(
                                        '${VnFormat.vnd(vm.totalBalance)} ₫',
                                        style: p.textStyle(
                                          size: 14,
                                          weight: FontWeight.w700,
                                          tabular: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Borderless Floating Liquid Glass Bottom Dock
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: LiquidGlassDock(
                    activeIndex: vm.activeTab,
                    style: vm.settings.barStyle,
                    minimized: _dockMinimized,
                    onSelectTab: (idx) {
                      setState(() {
                        _showStickyBalance = false;
                        _dockMinimized = false;
                      });
                      vm.setActiveTab(idx);
                    },
                    onTapAdd: () => _openAdd(type: TransactionType.expense),
                  ),
                ),
              ],
            ),
          ),

          // Full-bleed Smooth Scrim Backdrop (NO background shrink!)
          IgnorePointer(
            ignoring: !hasSheet,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutQuart,
              opacity: hasSheet ? 1.0 : 0.0,
              child: GestureDetector(
                onTap: _closeModal,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.56 : 0.36),
                ),
              ),
            ),
          ),

          // Smooth Bottom-Sliding Sheet Host
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              reverseDuration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutQuart,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1.0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
              child: hasSheet
                  ? KeyedSubtree(
                      key: ValueKey(_modal),
                      child: _buildActiveSheet(vm),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty_sheet')),
            ),
          ),

          // Blurred iOS Haptic Touch Context Menu Overlay
          if (_contextTx != null)
            Positioned.fill(
              child: TransactionContextOverlay(
                transaction: _contextTx!,
                walletName: vm.walletById(_contextTx!.walletId)?.name ?? 'Ví',
                onDismiss: () => setState(() => _contextTx = null),
                onDuplicate: () => vm.duplicateTransaction(_contextTx!.id),
                onEdit: () {
                  final tx = _contextTx!;
                  setState(() {
                    _contextTx = null;
                    _detailTx = tx;
                    _modal = _ActiveModalType.detail;
                  });
                },
                onDelete: () => vm.deleteTransactionWithUndo(_contextTx!.id),
              ),
            ),

          // Confetti Burst Overlay (100% Saving Pot Celebration)
          Positioned.fill(child: ConfettiBurstOverlay(tick: vm.confettiTick)),

          // Floating Toast with Undo
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: KovaDynamicToast(
              message: vm.toastMessage,
              hasUndo: vm.hasToastUndo,
              onUndo: vm.triggerToastUndo,
            ),
          ),

          // Bespoke Splash + Login Screen Overlay
          if (vm.isLocked)
            Positioned.fill(
              child: SplashLockOverlay(
                viewModel: vm,
                replayToken: vm.splashReplayToken,
                onUnlocked: vm.unlockVault,
              ),
            ),

          // App Switcher Privacy Blur Shield
          if (_backgroundShieldActive)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  color: p.splashBg.withValues(alpha: 0.88),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KovaBrandLogo(isDark: p.isDark, size: 96),
                        const SizedBox(height: 12),
                        Text(
                          'Kova Vault Đang Bảo Vệ',
                          style: p.textStyle(
                            size: 14,
                            weight: FontWeight.w600,
                            color: p.muted,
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
    );
  }

  Widget _buildActiveSheet(KovaViewModel vm) {
    return switch (_modal) {
      _ActiveModalType.add => AddTransactionSheet(
        viewModel: vm,
        initialType: _addType,
        initialWalletId: _addWalletId,
        focusSmartOnOpen: _addFocusSmart,
        onRequestAddWallet: () =>
            setState(() => _modal = _ActiveModalType.addWallet),
        onDismissed: _closeModal,
      ),
      _ActiveModalType.detail when _detailTx != null => TransactionDetailSheet(
        transaction: _detailTx!,
        viewModel: vm,
        onClose: _closeModal,
      ),
      _ActiveModalType.topUpGoal when _activeGoal != null => TopUpGoalSheet(
        goal: _activeGoal!,
        wallets: vm.wallets,
        onTopUp: (amt, fromId) =>
            vm.topUpSavingGoal(_activeGoal!.id, amt, fromWalletId: fromId),
        onDelete: () => vm.deleteSavingGoal(_activeGoal!.id),
        onClose: _closeModal,
      ),
      _ActiveModalType.createGoal => CreateGoalSheet(
        onCreate: (name, sub, target, color) => vm.createSavingGoal(
          name: name,
          subtitle: sub,
          targetAmount: target,
          colorValue: color,
        ),
        onClose: _closeModal,
      ),
      _ActiveModalType.transfer when _transferFromWallet != null =>
        WalletTransferSheet(
          initialFromWallet: _transferFromWallet!,
          wallets: vm.wallets,
          onTransfer: (fromId, toId, amt) => vm.transferBetweenWallets(
            fromWalletId: fromId,
            toWalletId: toId,
            amount: amt,
          ),
          onClose: _closeModal,
        ),
      _ActiveModalType.addWallet => AddWalletSheet(
        onCreate: (name, label, bal, net, color, grad, limit) => vm.addWallet(
          name: name,
          label: label,
          initialBalance: bal,
          network: net,
          colorValue: color,
          gradientColors: grad,
          creditLimit: limit,
        ),
        onClose: _closeModal,
      ),
      _ActiveModalType.editWallet when _editingWallet != null =>
        EditWalletSheet(
          wallet: _editingWallet!,
          onSave: (name, label, bal) => vm.updateWallet(
            walletId: _editingWallet!.id,
            name: name,
            label: label,
            balance: bal,
          ),
          onDelete: () => vm.deleteWallet(_editingWallet!.id),
          onClose: _closeModal,
        ),
      _ActiveModalType.addRecurring => AddRecurringBillSheet(
        wallets: vm.wallets,
        onCreate: (name, amt, due, badge) => vm.addRecurringBill(
          name: name,
          amount: amt,
          dueDateLabel: due,
          walletBadge: badge,
        ),
        onClose: _closeModal,
      ),
      _ActiveModalType.monthPicker => MonthPickerSheet(
        selectedYear: vm.selectedYear,
        selectedMonth: vm.selectedMonth,
        onSelect: vm.setSelectedMonth,
        onClose: _closeModal,
      ),
      _ActiveModalType.settings => SettingsSheet(
        viewModel: vm,
        onClose: _closeModal,
        onReplaySplash: () => vm.lockVault(replaySplash: true),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
