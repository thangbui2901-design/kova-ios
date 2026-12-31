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

  // Modal state driving iOS 95.2% Modal Depth Scale
  _ActiveModalType _modal = _ActiveModalType.none;
  double _sheetDragProgress = 0;
  TransactionType _addType = TransactionType.expense;
  String _addWalletId = 'momo';
  bool _addFocusSmart = false;
  FinanceTransaction? _detailTx;
  FinanceTransaction? _contextTx;
  SavingGoal? _activeGoal;
  WalletAccount? _transferFromWallet;

  // App Switcher Privacy Blur Shield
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
    final sticky =
        isHome && !widget.viewModel.searchOpen && y > 105;
    var dockMin = _dockMinimized;
    if (y > _lastScrollOffset + 10 && y > 60) {
      dockMin = true;
    } else if (y < _lastScrollOffset - 6 || y <= 30) {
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
    setState(() {
      _modal = _ActiveModalType.none;
      _sheetDragProgress = 0;
    });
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
          walletId ??
          (widget.viewModel.wallets.any((w) => w.id == 'momo')
              ? 'momo'
              : (widget.viewModel.wallets.firstOrNull?.id ?? 'momo'));
      _sheetDragProgress = 0;
      _modal = _ActiveModalType.add;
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

                // Studio showcase frame on wide Desktop/Web browsers so Kova
                // preserves true flagship iPhone proportions!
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

  Widget _buildPhoneViewport(KovaPalette p, KovaViewModel vm) {
    final hasSheet = _modal != _ActiveModalType.none;
    final scaled = hasSheet || vm.isLocked;
    final effectiveScale = scaled
        ? (0.952 + _sheetDragProgress * 0.048)
        : 1.0;
    final effectiveTranslateY = scaled
        ? (6.0 * (1.0 - _sheetDragProgress))
        : 0.0;

    return Container(
      color: const Color(0xFF050608),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Main App Stage with iOS 95.2% Modal Depth Scale
          AnimatedContainer(
            duration: Duration(
              milliseconds: _sheetDragProgress > 0 ? 16 : 360,
            ),
            curve: Curves.easeOutCubic,
            transformAlignment: const Alignment(0, -0.1),
            transform: Matrix4.identity()
              ..translateByDouble(0.0, effectiveTranslateY, 0.0, 1.0)
              ..scaleByDouble(effectiveScale, effectiveScale, 1.0, 1.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(scaled ? 32 : 0),
              child: DecoratedBox(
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
                    // Active Tab Viewport with smooth fade + vertical slide
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.025),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(vm.activeTab),
                        child: _buildActiveTab(vm),
                      ),
                    ),

                    // Collapsing Sticky Balance Bar (appears when Home scrolls past 105px)
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 8,
                      left: 16,
                      right: 16,
                      child: IgnorePointer(
                        ignoring: !_showStickyBalance || vm.activeTab != 0,
                        child: AnimatedSlide(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          offset: (_showStickyBalance && vm.activeTab == 0)
                              ? Offset.zero
                              : const Offset(0, -0.45),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 200),
                            opacity:
                                (_showStickyBalance && vm.activeTab == 0)
                                ? 1.0
                                : 0.0,
                            child: GestureDetector(
                              onTap: () => _homeScroll.animateTo(
                                0,
                                duration: const Duration(milliseconds: 420),
                                curve: Curves.easeOutCubic,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 24,
                                    sigmaY: 24,
                                  ),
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

                    // Floating iOS 26 Liquid Glass Bottom Dock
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
            ),
          ),

          // Modal Sheet Backdrop & Active Bottom Sheet
          if (hasSheet)
            Positioned.fill(
              child: GestureDetector(
                onTap: _closeModal,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: Container(color: const Color(0x8A06080E)),
                ),
              ),
            ),

          if (hasSheet)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildActiveSheet(vm),
            ),

          // Blurred iOS Haptic Touch Context Menu Overlay
          if (_contextTx != null)
            Positioned.fill(
              child: TransactionContextOverlay(
                transaction: _contextTx!,
                walletName: vm.walletById(_contextTx!.walletId)?.name ?? '',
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
          Positioned.fill(
            child: ConfettiBurstOverlay(tick: vm.confettiTick),
          ),

          // Floating Dynamic Island Toast with Undo
          Positioned(
            top: MediaQuery.paddingOf(context).top + 50,
            left: 16,
            right: 16,
            child: KovaDynamicToast(
              message: vm.toastMessage,
              hasUndo: vm.hasToastUndo,
              onUndo: vm.triggerToastUndo,
            ),
          ),

          // Splash + Face ID Lock Screen Overlay
          if (vm.isLocked)
            Positioned.fill(
              child: SplashLockOverlay(
                viewModel: vm,
                replayToken: vm.splashReplayToken,
                onUnlocked: vm.unlockVault,
              ),
            ),

          // App Switcher Privacy Blur Shield (protects balances in iOS multitasking)
          if (_backgroundShieldActive)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                child: Container(
                  color: p.splashBg.withValues(alpha: 0.86),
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

  Widget _buildActiveTab(KovaViewModel vm) {
    return switch (vm.activeTab) {
      0 => HomeTabView(
        viewModel: vm,
        scrollController: _homeScroll,
        onOpenAdd: _openAdd,
        onOpenSettings: () => setState(() => _modal = _ActiveModalType.settings),
        onOpenTransactionDetail: (tx) => setState(() {
          _detailTx = tx;
          _modal = _ActiveModalType.detail;
        }),
        onOpenTransactionContext: (tx) => setState(() => _contextTx = tx),
      ),
      1 => StatsTabView(
        viewModel: vm,
        scrollController: _statsScroll,
      ),
      2 => WalletsTabView(
        viewModel: vm,
        scrollController: _walletsScroll,
        onQuickAddForWallet: (wId) =>
            _openAdd(type: TransactionType.expense, walletId: wId),
        onOpenTransferSheet: (wallet) => setState(() {
          _transferFromWallet = wallet;
          _modal = _ActiveModalType.transfer;
        }),
        onOpenAddWalletSheet: () =>
            setState(() => _modal = _ActiveModalType.addWallet),
        onOpenTransactionDetail: (tx) => setState(() {
          _detailTx = tx;
          _modal = _ActiveModalType.detail;
        }),
      ),
      _ => PlanTabView(
        viewModel: vm,
        scrollController: _planScroll,
        onTapGoal: (goal) => setState(() {
          _activeGoal = goal;
          _modal = _ActiveModalType.topUpGoal;
        }),
        onCreateGoal: () => setState(() => _modal = _ActiveModalType.createGoal),
      ),
    };
  }

  Widget _buildActiveSheet(KovaViewModel vm) {
    return switch (_modal) {
      _ActiveModalType.add => AddTransactionSheet(
        viewModel: vm,
        initialType: _addType,
        initialWalletId: _addWalletId,
        focusSmartOnOpen: _addFocusSmart,
        onDragProgress: (v) => setState(() => _sheetDragProgress = v),
        onDismissed: _closeModal,
      ),
      _ActiveModalType.detail when _detailTx != null => TransactionDetailSheet(
        transaction: _detailTx!,
        viewModel: vm,
        onClose: _closeModal,
      ),
      _ActiveModalType.topUpGoal when _activeGoal != null => TopUpGoalSheet(
        goal: _activeGoal!,
        onTopUp: (amt) => vm.topUpSavingGoal(_activeGoal!.id, amt),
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
          fromWallet: _transferFromWallet!,
          wallets: vm.wallets,
          onTransfer: (fromId, toId, amt) => vm.transferBetweenWallets(
            fromWalletId: fromId,
            toWalletId: toId,
            amount: amt,
          ),
          onClose: _closeModal,
        ),
      _ActiveModalType.addWallet => AddWalletSheet(
        onCreate: (name, label, bal, net, color, grad) => vm.addWallet(
          name: name,
          label: label,
          initialBalance: bal,
          network: net,
          colorValue: color,
          gradientColors: grad,
        ),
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
