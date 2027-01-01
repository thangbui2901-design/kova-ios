import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/services/kova_native_service.dart';
import '../domain/models/finance_models.dart';
import '../domain/use_cases/bank_sms_parser.dart';
import '../domain/utils/vn_format.dart';
import 'core/state/kova_view_model.dart';
import 'core/theme/kova_theme.dart';
import 'core/widgets/kova_apple_motion.dart';
import 'core/widgets/kova_brand_logo.dart';
import 'core/widgets/kova_micro_widgets.dart';
import 'core/widgets/liquid_glass_dock.dart';
import 'features/add_transaction/views/add_transaction_sheet.dart';
import 'features/add_transaction/views/voice_receipt_sheets.dart';
import 'features/auth/views/splash_lock_overlay.dart';
import 'features/home/views/home_tab_view.dart';
import 'features/home/views/kova_modal_sheets.dart';
import 'features/plan/views/plan_tab_view.dart';
import 'features/settings/views/settings_sheet.dart';
import 'features/stats/views/monthly_recap_sheet.dart';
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
  reconcileWallet,
  addRecurring,
  addDebt,
  debtDetail,
  createCategory,
  createTemplate,
  batchSms,
  categoryDrilldown,
  filter,
  monthlyRecap,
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
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final ScrollController _homeScroll = ScrollController();
  final ScrollController _statsScroll = ScrollController();
  final ScrollController _walletsScroll = ScrollController();
  final ScrollController _planScroll = ScrollController();

  late final AnimationController _tabAnimCtrl;

  StreamSubscription<IncomingNativeIntent>? _intentSub;
  IncomingNativeIntent? _pendingIntent;
  DateTime? _backgroundedAt;

  // Isolated scroll offset notifier: scrolling NEVER triggers setState() across tabs!
  final ValueNotifier<double> _homeScrollOffset = ValueNotifier<double>(0.0);

  // Spatial directional tab transition tracking
  int _prevTab = 0;

  // Circular ripple theme/accent transition tracking
  ThemeModePreset? _lastThemePreset;
  AccentPreset? _lastAccentPreset;
  int _themeRippleTick = 0;

  _ActiveModalType _modal = _ActiveModalType.none;
  TransactionType _addType = TransactionType.expense;
  String _addWalletId = '';
  bool _addFocusSmart = false;
  bool _addOpenVoice = false;
  int? _addPrefillAmount;
  String? _addPrefillTitle;
  String? _addPrefillCatKey;
  FinanceTransaction? _detailTx;
  FinanceTransaction? _contextTx;
  SavingGoal? _activeGoal;
  WalletAccount? _transferFromWallet;
  String? _transferToWalletId;
  int? _transferInitialAmount;
  WalletAccount? _editingWallet;
  WalletAccount? _reconcilingWallet;
  DebtRecord? _activeDebt;
  String? _batchSmsInitialText;
  CategoryStat? _drilldownCategory;

  bool _backgroundShieldActive = false;

  @override
  void initState() {
    super.initState();
    _tabAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 290),
      value: 1.0,
    );
    WidgetsBinding.instance.addObserver(this);
    _homeScroll.addListener(() => _onScroll(_homeScroll, isHome: true));

    widget.viewModel.nativeService.attachHandler();
    _intentSub = widget.viewModel.nativeService.intentStream.listen(
      _onNativeIntent,
    );
    _consumeColdLaunchIntent();
  }

  Future<void> _consumeColdLaunchIntent() async {
    final initial = await widget.viewModel.nativeService.consumeInitialIntent();
    if (initial != null && mounted) {
      _onNativeIntent(initial);
    }
  }

  @override
  void dispose() {
    _intentSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tabAnimCtrl.dispose();
    _homeScrollOffset.dispose();
    _homeScroll.dispose();
    _statsScroll.dispose();
    _walletsScroll.dispose();
    _planScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final vm = widget.viewModel;
    final enabled = vm.settings.privacyBlurOnBackground;
    final shouldShield =
        enabled &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden);
    if (shouldShield != _backgroundShieldActive) {
      setState(() => _backgroundShieldActive = shouldShield);
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _backgroundedAt;
      _backgroundedAt = null;
      final autoLockSec = vm.settings.autoLockSeconds;
      if (!vm.isLocked && autoLockSec > 0 && pausedAt != null) {
        final elapsed = DateTime.now().difference(pausedAt).inSeconds;
        if (autoLockSec <= 1 || elapsed >= autoLockSec) {
          vm.lockVault(replaySplash: false);
          return;
        }
      }
      if (!vm.isLocked) {
        unawaited(_checkClipboardForSms());
        unawaited(vm.onAppResumedForSync());
      }
    }
  }

  Future<void> _checkClipboardForSms() async {
    if (!widget.viewModel.settings.clipboardAutoDetect) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (mounted) {
        widget.viewModel.checkClipboardTextForBankSms(data?.text);
      }
    } catch (_) {
      // Ignore clipboard access denials on web/headless tests
    }
  }

  void _onNativeIntent(IncomingNativeIntent intent) {
    if (widget.viewModel.isLocked) {
      _pendingIntent = intent;
      return;
    }
    _executeIntent(intent);
  }

  void _handleUnlocked() {
    widget.viewModel.unlockVault();
    final queued = _pendingIntent;
    _pendingIntent = null;
    if (queued != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _executeIntent(queued);
      });
    } else {
      unawaited(_checkClipboardForSms());
    }
  }

  void _executeIntent(IncomingNativeIntent intent) {
    final vm = widget.viewModel;
    if (intent.kind == 'quick_action') {
      switch (intent.actionType) {
        case 'com.kova.action.expense':
          _openAdd(type: TransactionType.expense);
        case 'com.kova.action.income':
          _openAdd(type: TransactionType.income);
        case 'com.kova.action.quick':
          _openAdd(type: TransactionType.expense, focusSmart: true);
        case 'com.kova.action.transfer':
          _openTransferFromHome();
      }
      return;
    }

    final rawUrl = intent.url;
    if (rawUrl == null || rawUrl.isEmpty) return;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'kova') return;

    final host = uri.host.toLowerCase();
    switch (host) {
      case 'expense':
        _openAdd(type: TransactionType.expense);
      case 'income':
        _openAdd(type: TransactionType.income);
      case 'quick':
        _openAdd(type: TransactionType.expense, focusSmart: true);
      case 'voice':
        _openAdd(type: TransactionType.expense, openVoice: true);
      case 'transfer':
        _openTransferFromHome();
      case 'add':
        final text = uri.queryParameters['text'] ?? '';
        final auto = uri.queryParameters['auto'] == '1';
        if (text.trim().isEmpty) {
          _openAdd(type: TransactionType.expense, focusSmart: true);
          return;
        }
        // Check raw Vietnamese Bank SMS first (supports iOS Shortcuts SMS Automation!)
        final sms = vm.bankSmsParser.tryParse(
          text,
          availableWallets: vm.wallets,
        );
        if (sms != null) {
          if (auto) {
            unawaited(_autoLogBankSms(sms));
          } else {
            _openSmsInAdd(sms);
          }
          return;
        }
        final parsed = vm.parser.parse(
          text,
          availableWallets: vm.wallets,
          customCategories: vm.customCategories,
        );
        if (auto && parsed.amount > 0) {
          unawaited(_autoLogShortcutTx(parsed));
        } else {
          _openAdd(
            type: parsed.type,
            walletId: parsed.walletId,
            prefillAmount: parsed.amount > 0 ? parsed.amount : null,
            prefillTitle: parsed.note,
            prefillCatKey: parsed.customCategoryId ?? parsed.categoryId.name,
          );
        }
    }
  }

  Future<void> _autoLogBankSms(DetectedBankSms sms) async {
    final vm = widget.viewModel;
    var walletId = sms.matchedWalletId;
    if (walletId == null || vm.walletById(walletId) == null) {
      if (vm.wallets.isNotEmpty) {
        walletId = vm.wallets.first.id;
      } else {
        final created = await vm.addWallet(
          name: sms.bankName,
          label: 'Tài khoản ngân hàng',
          initialBalance: 0,
          network: CardNetwork.visa,
          colorValue: sms.brandColorValue,
          gradientColors: [sms.brandColorValue, 0xFF0F172A],
        );
        walletId = created.id;
      }
    }
    await vm.addTransaction(
      amount: sms.amount,
      type: sms.type,
      categoryId: sms.categoryId,
      walletId: walletId,
      title: sms.title,
    );
  }

  Future<void> _autoLogShortcutTx(dynamic parsed) async {
    final vm = widget.viewModel;
    var walletId = parsed.walletId as String?;
    if (walletId == null || vm.walletById(walletId) == null) {
      if (vm.wallets.isNotEmpty) {
        walletId = vm.wallets.first.id;
      } else {
        final created = await vm.addWallet(
          name: 'Tiền mặt',
          label: 'Ví cá nhân',
          initialBalance: 0,
          network: CardNetwork.ewallet,
          colorValue: 0xFFD97706,
          gradientColors: const [0xFFD97706, 0xFF92400E],
        );
        walletId = created.id;
      }
    }
    await vm.addTransaction(
      amount: parsed.amount as int,
      type: parsed.type as TransactionType,
      categoryId: parsed.categoryId as CategoryId,
      customCategoryId: parsed.customCategoryId as String?,
      walletId: walletId,
      title: parsed.note as String,
    );
  }

  void _onScroll(ScrollController ctrl, {required bool isHome}) {
    if (ctrl.positions.length != 1 || !isHome) return;
    final y = ctrl.offset.clamp(0.0, 260.0);
    if ((y - _homeScrollOffset.value).abs() >= 1.5 || y == 0.0) {
      _homeScrollOffset.value = y;
    }
  }

  void _closeModal() {
    setState(() => _modal = _ActiveModalType.none);
  }

  void _scrollTabToTop(int tabIndex) {
    final ctrl = switch (tabIndex) {
      0 => _homeScroll,
      1 => _statsScroll,
      2 => _walletsScroll,
      3 => _planScroll,
      _ => _homeScroll,
    };
    if (ctrl.hasClients && ctrl.offset > 0) {
      ctrl.animateTo(
        0,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutQuart,
      );
    }
  }

  void _openAdd({
    TransactionType type = TransactionType.expense,
    bool focusSmart = false,
    bool openVoice = false,
    String? walletId,
    int? prefillAmount,
    String? prefillTitle,
    String? prefillCatKey,
  }) {
    setState(() {
      _addType = type;
      _addFocusSmart = focusSmart;
      _addOpenVoice = openVoice;
      _addPrefillAmount = prefillAmount;
      _addPrefillTitle = prefillTitle;
      _addPrefillCatKey = prefillCatKey;
      _addWalletId =
          walletId ?? (widget.viewModel.wallets.firstOrNull?.id ?? '');
      _modal = _ActiveModalType.add;
    });
  }

  void _openSmsInAdd(DetectedBankSms sms) {
    _openAdd(
      type: sms.type,
      walletId: sms.matchedWalletId,
      prefillAmount: sms.amount,
      prefillTitle: sms.title,
      prefillCatKey: sms.categoryId.name,
    );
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
      _transferToWalletId = null;
      _transferInitialAmount = null;
      _modal = _ActiveModalType.transfer;
    });
  }

  void _openPayCreditCard(WalletAccount creditCard) {
    final source = widget.viewModel.wallets
        .where((w) => w.id != creditCard.id)
        .firstOrNull;
    if (source == null) {
      widget.viewModel.showToast('Cần thêm ít nhất 1 ví nguồn để trả nợ thẻ');
      return;
    }
    setState(() {
      _transferFromWallet = source;
      _transferToWalletId = creditCard.id;
      _transferInitialAmount = creditCard.creditDebt > 0
          ? creditCard.creditDebt
          : 500000;
      _modal = _ActiveModalType.transfer;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final curPreset = vm.settings.resolvedThemePreset;
        final curAccent = vm.settings.accent;
        if (_lastThemePreset != null &&
            (_lastThemePreset != curPreset || _lastAccentPreset != curAccent)) {
          _themeRippleTick++;
        }
        _lastThemePreset = curPreset;
        _lastAccentPreset = curAccent;

        final palette = KovaPalette.resolve(
          isDark: vm.settings.isDarkMode,
          accent: curAccent,
          themePreset: curPreset,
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

  bool _isFullScreenModal(_ActiveModalType m) =>
      m == _ActiveModalType.settings ||
      m == _ActiveModalType.add ||
      m == _ActiveModalType.monthlyRecap;

  /// Full-bleed edge-to-edge viewport with Apple 3D receding depth & spatial tab motion.
  Widget _buildPhoneViewport(KovaPalette p, KovaViewModel vm) {
    final hasFullScreen = _isFullScreenModal(_modal);
    final hasBottomSheet = _modal != _ActiveModalType.none && !hasFullScreen;
    final isCompact = MediaQuery.sizeOf(context).width < 380;
    final tabDir = vm.activeTab >= _prevTab ? 1.0 : -1.0;

    return ColoredBox(
      color: p.bg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedSlide(
            duration: const Duration(milliseconds: 340),
            curve: KovaMotion.fluidCurve,
            offset: _modal == _ActiveModalType.settings
                ? const Offset(-0.14, 0)
                : Offset.zero,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 340),
              curve: KovaMotion.fluidCurve,
              scale: hasFullScreen ? 0.955 : 1.0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 260),
                opacity: hasFullScreen ? 0.65 : 1.0,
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
                      // Engine-enforced single-visible-tab IndexedStack (0% overlap, NEVER remounted!)
                      // + Spatial Directional Apple Spring Slide + TickerMode sleep on inactive tabs!
                      AnimatedBuilder(
                        animation: _tabAnimCtrl,
                        builder: (context, child) {
                          final t = KovaMotion.springCurve.transform(
                            _tabAnimCtrl.value.clamp(0.0, 1.0),
                          );
                          final clamped = t.clamp(0.0, 1.0);
                          return Opacity(
                            opacity: (0.45 + 0.55 * clamped).clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(tabDir * 22.0 * (1.0 - t), 0),
                              child: Transform.scale(
                                scale: 0.982 + 0.018 * clamped,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: IndexedStack(
                          index: vm.activeTab,
                          children: [
                            TickerMode(
                              enabled: vm.activeTab == 0 && !hasFullScreen,
                              child: HomeTabView(
                                viewModel: vm,
                                scrollController: _homeScroll,
                                onOpenAdd: _openAdd,
                                onOpenTransfer: _openTransferFromHome,
                                onOpenMonthPicker: () => setState(
                                  () => _modal = _ActiveModalType.monthPicker,
                                ),
                                onOpenAddWallet: () => setState(
                                  () => _modal = _ActiveModalType.addWallet,
                                ),
                                onOpenSettings: () => setState(
                                  () => _modal = _ActiveModalType.settings,
                                ),
                                onOpenFilterSheet: () => setState(
                                  () => _modal = _ActiveModalType.filter,
                                ),
                                onOpenMonthlyRecap: () => setState(
                                  () => _modal = _ActiveModalType.monthlyRecap,
                                ),
                                onOpenSmsInAddSheet: _openSmsInAdd,
                                onOpenTransactionDetail: (tx) => setState(() {
                                  _detailTx = tx;
                                  _modal = _ActiveModalType.detail;
                                }),
                                onOpenTransactionContext: (tx) =>
                                    setState(() => _contextTx = tx),
                                onOpenCreateTemplate: () => setState(
                                  () => _modal = _ActiveModalType.createTemplate,
                                ),
                                onOpenBatchSms: () => setState(() {
                                  _batchSmsInitialText = null;
                                  _modal = _ActiveModalType.batchSms;
                                }),
                                onOpenPayCreditCard: _openPayCreditCard,
                              ),
                            ),
                            TickerMode(
                              enabled: vm.activeTab == 1 && !hasFullScreen,
                              child: StatsTabView(
                                viewModel: vm,
                                scrollController: _statsScroll,
                                onOpenMonthlyRecap: () => setState(
                                  () => _modal = _ActiveModalType.monthlyRecap,
                                ),
                                onOpenTransactionDetail: (tx) => setState(() {
                                  _detailTx = tx;
                                  _modal = _ActiveModalType.detail;
                                }),
                                onOpenCategoryDrilldown: (catStat) =>
                                    setState(() {
                                      _drilldownCategory = catStat;
                                      _modal =
                                          _ActiveModalType.categoryDrilldown;
                                    }),
                              ),
                            ),
                            TickerMode(
                              enabled: vm.activeTab == 2 && !hasFullScreen,
                              child: WalletsTabView(
                                viewModel: vm,
                                isActiveTab:
                                    vm.activeTab == 2 && !hasFullScreen,
                                scrollController: _walletsScroll,
                                onQuickAddForWallet: (wId) => _openAdd(
                                  type: TransactionType.expense,
                                  walletId: wId,
                                ),
                                onOpenTransferSheet: (wallet) => setState(() {
                                  _transferFromWallet = wallet;
                                  _transferToWalletId = null;
                                  _transferInitialAmount = null;
                                  _modal = _ActiveModalType.transfer;
                                }),
                                onOpenPayCreditCard: _openPayCreditCard,
                                onOpenAddWalletSheet: () => setState(
                                  () => _modal = _ActiveModalType.addWallet,
                                ),
                                onOpenEditWalletSheet: (wallet) => setState(() {
                                  _editingWallet = wallet;
                                  _modal = _ActiveModalType.editWallet;
                                }),
                                onOpenReconcileWalletSheet: (wallet) =>
                                    setState(() {
                                      _reconcilingWallet = wallet;
                                      _modal =
                                          _ActiveModalType.reconcileWallet;
                                    }),
                                onOpenAddRecurringSheet: () => setState(
                                  () => _modal = _ActiveModalType.addRecurring,
                                ),
                                onOpenTransactionDetail: (tx) => setState(() {
                                  _detailTx = tx;
                                  _modal = _ActiveModalType.detail;
                                }),
                              ),
                            ),
                            TickerMode(
                              enabled: vm.activeTab == 3 && !hasFullScreen,
                              child: PlanTabView(
                                viewModel: vm,
                                scrollController: _planScroll,
                                onTapGoal: (goal) => setState(() {
                                  _activeGoal = goal;
                                  _modal = _ActiveModalType.topUpGoal;
                                }),
                                onCreateGoal: () => setState(
                                  () => _modal = _ActiveModalType.createGoal,
                                ),
                                onAddDebt: () => setState(
                                  () => _modal = _ActiveModalType.addDebt,
                                ),
                                onTapDebt: (debt) => setState(() {
                                  _activeDebt = debt;
                                  _modal = _ActiveModalType.debtDetail;
                                }),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 1:1 Scroll-Coupled Sticky Balance Bar (UNMOUNTED when y < 64 -> 0 GPU blur cost!)
                      Positioned(
                        top: MediaQuery.paddingOf(context).top + 8,
                        left: 16,
                        right: 16,
                        child: ValueListenableBuilder<double>(
                          valueListenable: _homeScrollOffset,
                          builder: (context, offset, _) {
                            if (vm.activeTab != 0 ||
                                vm.searchOpen ||
                                offset < 64) {
                              return const SizedBox.shrink();
                            }
                            final t = ((offset - 64) / 60).clamp(0.0, 1.0);
                            final sigma = isCompact ? 12.0 : 20.0;
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(0, (1.0 - t) * -14.0),
                                child: Transform.scale(
                                  scale: 0.94 + 0.06 * t,
                                  child: GestureDetector(
                                    onTap: () => _homeScroll.animateTo(
                                      0,
                                      duration: const Duration(
                                        milliseconds: 380,
                                      ),
                                      curve: KovaMotion.fluidCurve,
                                    ),
                                    child: RepaintBoundary(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        child: BackdropFilter(
                                          filter: ImageFilter.blur(
                                            sigmaX: sigma,
                                            sigmaY: sigma,
                                          ),
                                          child: Container(
                                            height: 44,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                            ),
                                            decoration: BoxDecoration(
                                              color: p.dockBg,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              boxShadow: p.elev1,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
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
                            );
                          },
                        ),
                      ),

                      // Borderless Floating Liquid Glass Bottom Dock (+ Long-Press Voice!)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: LiquidGlassDock(
                          activeIndex: vm.activeTab,
                          style: vm.settings.barStyle,
                          onSelectTab: (idx) {
                            if (idx != vm.activeTab) {
                              _prevTab = vm.activeTab;
                              _tabAnimCtrl.forward(from: 0.0);
                            }
                            vm.setActiveTab(idx);
                          },
                          onRetapActiveTab: _scrollTabToTop,
                          onTapAdd: () =>
                              _openAdd(type: TransactionType.expense),
                          onLongPressAdd: () => _openAdd(
                            type: TransactionType.expense,
                            openVoice: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Full-bleed Smooth Scrim Backdrop for bottom sheets (NO background shrink!)
          IgnorePointer(
            ignoring: !hasBottomSheet,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutQuart,
              opacity: hasBottomSheet ? 1.0 : 0.0,
              child: GestureDetector(
                onTap: _closeModal,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: p.isDark ? 0.56 : 0.36),
                ),
              ),
            ),
          ),

          // Smooth Bottom-Sliding Sheet Host (compact modals)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              reverseDuration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutQuart,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1.0),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
              child: hasBottomSheet
                  ? KeyedSubtree(
                      key: ValueKey(_modal),
                      child: _buildActiveSheet(vm),
                    )
                  : const SizedBox.shrink(key: ValueKey('empty_sheet')),
            ),
          ),

          // Edge-to-Edge Full-Screen Host (Settings, Add Transaction, Monthly Recap)
          // Each route uses Apple fluid/spring GPU-composited transitions!
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !hasFullScreen,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 340),
                reverseDuration: const Duration(milliseconds: 240),
                switchInCurve: KovaMotion.fluidCurve,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) {
                  final key = child.key;
                  if (key == const ValueKey('fs_empty')) {
                    return const SizedBox.shrink();
                  }
                  if (key == const ValueKey(_ActiveModalType.settings)) {
                    // Authentic iOS Cupertino full-slide push from right
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(1.0, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    );
                  }
                  if (key == const ValueKey(_ActiveModalType.monthlyRecap)) {
                    // Editorial Stories spring zoom-expand
                    return FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.90, end: 1.0).animate(anim),
                        child: child,
                      ),
                    );
                  }
                  // Add Transaction: smooth full-screen iOS fluid sheet glide
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: anim,
                      curve: const Interval(0.0, 0.55),
                    ),
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.22),
                        end: Offset.zero,
                      ).animate(anim),
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                  );
                },
                child: hasFullScreen
                    ? RepaintBoundary(
                        key: ValueKey(_modal),
                        child: _buildActiveSheet(vm),
                      )
                    : const SizedBox.shrink(key: ValueKey('fs_empty')),
              ),
            ),
          ),

          // Circular Ripple Theme / Accent Reveal Wave across viewport
          Positioned.fill(
            child: CircularThemeRippleOverlay(
              tick: _themeRippleTick,
              rippleColor: p.bg,
              accentGlow: p.accent,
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
                onUnlocked: _handleUnlocked,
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
        openVoiceOnStart: _addOpenVoice,
        initialAmount: _addPrefillAmount,
        initialTitle: _addPrefillTitle,
        initialCategoryKey: _addPrefillCatKey,
        onRequestAddWallet: () =>
            setState(() => _modal = _ActiveModalType.addWallet),
        onRequestCreateCategory: () =>
            setState(() => _modal = _ActiveModalType.createCategory),
        onOpenBatchSms: (raw) => setState(() {
          _batchSmsInitialText = raw;
          _modal = _ActiveModalType.batchSms;
        }),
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
        onWithdraw: (amt, toId) =>
            vm.withdrawFromSavingGoal(_activeGoal!.id, amt, toWalletId: toId),
        onUpdate: (name, sub, target, color, deadline, clearDeadline) =>
            vm.updateSavingGoal(
              goalId: _activeGoal!.id,
              name: name,
              subtitle: sub,
              targetAmount: target,
              colorValue: color,
              deadline: deadline,
              clearDeadline: clearDeadline,
            ),
        onDelete: () => vm.deleteSavingGoal(_activeGoal!.id),
        onClose: _closeModal,
      ),
      _ActiveModalType.createGoal => CreateGoalSheet(
        onCreate: (name, sub, target, color, deadline) => vm.createSavingGoal(
          name: name,
          subtitle: sub,
          targetAmount: target,
          colorValue: color,
          deadline: deadline,
        ),
        onClose: _closeModal,
      ),
      _ActiveModalType.transfer when _transferFromWallet != null =>
        WalletTransferSheet(
          initialFromWallet: _transferFromWallet!,
          initialToWalletId: _transferToWalletId,
          initialAmount: _transferInitialAmount,
          wallets: vm.wallets,
          onTransfer: (fromId, toId, amt, note) => vm.transferBetweenWallets(
            fromWalletId: fromId,
            toWalletId: toId,
            amount: amt,
            note: note,
          ),
          onClose: _closeModal,
        ),
      _ActiveModalType.addWallet => AddWalletSheet(
        onCreate: (name, label, bal, net, color, grad, limit, stmt, due) =>
            vm.addWallet(
              name: name,
              label: label,
              initialBalance: bal,
              network: net,
              colorValue: color,
              gradientColors: grad,
              creditLimit: limit,
              statementDay: stmt,
              paymentDueDay: due,
            ),
        onClose: _closeModal,
      ),
      _ActiveModalType.editWallet when _editingWallet != null =>
        EditWalletSheet(
          wallet: _editingWallet!,
          onSave: (name, label, bal, limit, stmt, due) => vm.updateWallet(
            walletId: _editingWallet!.id,
            name: name,
            label: label,
            balance: bal,
            creditLimit: limit,
            statementDay: stmt,
            paymentDueDay: due,
          ),
          onDelete: () => vm.deleteWallet(_editingWallet!.id),
          onClose: _closeModal,
        ),
      _ActiveModalType.reconcileWallet when _reconcilingWallet != null =>
        ReconcileWalletSheet(
          wallet: _reconcilingWallet!,
          onReconcile: (actual, createTx) => vm.reconcileWalletBalance(
            walletId: _reconcilingWallet!.id,
            actualBalance: actual,
            createAdjustmentTransaction: createTx,
          ),
          onClose: _closeModal,
        ),
      _ActiveModalType.addRecurring => AddRecurringBillSheet(
        wallets: vm.wallets,
        onCreate: (name, amt, dueDay, walletId, badge, remindDays, autoPay) =>
            vm.addRecurringBill(
              name: name,
              amount: amt,
              dueDateLabel: '',
              walletBadge: badge,
              dueDay: dueDay,
              walletId: walletId,
              remindDaysBefore: remindDays,
              autoPay: autoPay,
            ),
        onClose: _closeModal,
      ),
      _ActiveModalType.createTemplate => CreateQuickTemplateSheet(
        viewModel: vm,
        onClose: _closeModal,
      ),
      _ActiveModalType.batchSms => BatchSmsImportSheet(
        viewModel: vm,
        initialRawText: _batchSmsInitialText,
        onClose: _closeModal,
      ),
      _ActiveModalType.categoryDrilldown when _drilldownCategory != null =>
        CategoryDrilldownSheet(
          title: _drilldownCategory!.name,
          subtitle: 'Tháng ${vm.selectedMonth}/${vm.selectedYear}',
          accentColor: Color(_drilldownCategory!.colorValue),
          transactions: vm.transactionsForCategoryKey(
            _drilldownCategory!.categoryKey,
          ),
          viewModel: vm,
          onSelectTransaction: (tx) => setState(() {
            _detailTx = tx;
            _modal = _ActiveModalType.detail;
          }),
          onClose: _closeModal,
        ),
      _ActiveModalType.addDebt => AddDebtSheet(
        wallets: vm.wallets,
        onCreate:
            ({
              required personName,
              required amount,
              required direction,
              walletId,
              required note,
              dueDate,
              required adjustWallet,
            }) => vm.addDebt(
              personName: personName,
              amount: amount,
              direction: direction,
              walletId: walletId,
              note: note,
              dueDate: dueDate,
              adjustWalletBalance: adjustWallet,
            ),
        onClose: _closeModal,
      ),
      _ActiveModalType.debtDetail when _activeDebt != null => DebtDetailSheet(
        debt: _activeDebt!,
        wallets: vm.wallets,
        onPayPartial: (amt, walletId, adjust) => vm.recordDebtPayment(
          _activeDebt!.id,
          amt,
          walletId: walletId,
          adjustWalletBalance: adjust,
        ),
        onSettle: (walletId, adjust) => vm.settleDebt(
          _activeDebt!.id,
          walletId: walletId,
          adjustWalletBalance: adjust,
        ),
        onDelete: () => vm.deleteDebt(_activeDebt!.id),
        onClose: _closeModal,
      ),
      _ActiveModalType.createCategory => CreateCategorySheet(
        initialIsIncome: _addType == TransactionType.income,
        onCreate: (name, iconKey, colorValue, isIncome) => vm.addCustomCategory(
          name: name,
          iconKey: iconKey,
          colorValue: colorValue,
          isIncome: isIncome,
        ),
        onClose: () => setState(() => _modal = _ActiveModalType.add),
      ),
      _ActiveModalType.filter => AdvancedFilterSheet(
        viewModel: vm,
        onClose: _closeModal,
      ),
      _ActiveModalType.monthlyRecap => MonthlyRecapSheet(
        viewModel: vm,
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
