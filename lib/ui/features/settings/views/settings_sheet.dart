import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/cloud_sync_service.dart';
import '../../../../domain/models/finance_models.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_avatar_circle.dart';
import '../../add_transaction/views/voice_receipt_sheets.dart';

enum _SettingsPage {
  main,
  account,
  security,
  appearance,
  reminder,
  autoLock,
  editProfile,
  categories,
  shortcuts,
  cloudSync,
  changePassword,
  exportBackup,
  importBackup,
}

/// Flagship iOS Inset-Grouped Settings Sheet with dedicated sub-views for
/// Profile Name, Custom Categories, Apple Shortcuts, Auto-lock, Local Reminders,
/// Change Password, and Native iOS Share Sheet / Files AES-256 Backup & CSV.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.viewModel,
    required this.onClose,
    required this.onReplaySplash,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;
  final VoidCallback onReplaySplash;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  _SettingsPage _page = _SettingsPage.main;
  _SettingsPage _returnPage = _SettingsPage.main;
  bool _isForwardNav = true;
  bool _confirmWipe = false;
  double _edgeDragPx = 0.0;

  final _scrollCtrl = ScrollController();

  // Root Settings live search state
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _searchFocused = false;
  String _searchQuery = '';

  // Profile state
  final _ownerNameCtrl = TextEditingController();

  // Change password state
  final _oldPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _passError;

  // Export/Import backup state
  final _exportKeyCtrl = TextEditingController();
  String? _exportedBundle;
  final _importPayloadCtrl = TextEditingController();
  final _importKeyCtrl = TextEditingController();
  String? _importError;

  // Cloud Sync E2EE state
  final _syncUrlCtrl = TextEditingController();
  final _syncKeyCtrl = TextEditingController();
  final _syncDeviceNameCtrl = TextEditingController();
  bool _obscureSyncKey = true;
  bool _syncBusy = false;
  bool _showFirebaseGuide = false;
  bool _showPairingQr = false;
  Uint8List? _pairingQrBytes;
  String? _syncLocalError;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    if (_searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchFocus.removeListener(_onSearchFocusChanged);
    _searchFocus.dispose();
    _searchCtrl.dispose();
    _ownerNameCtrl.dispose();
    _oldPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    _exportKeyCtrl.dispose();
    _importPayloadCtrl.dispose();
    _importKeyCtrl.dispose();
    _syncUrlCtrl.dispose();
    _syncKeyCtrl.dispose();
    _syncDeviceNameCtrl.dispose();
    super.dispose();
  }

  int _pageDepth(_SettingsPage page) => switch (page) {
    _SettingsPage.main => 0,
    _SettingsPage.account ||
    _SettingsPage.appearance ||
    _SettingsPage.cloudSync ||
    _SettingsPage.categories ||
    _SettingsPage.shortcuts ||
    _SettingsPage.reminder ||
    _SettingsPage.autoLock ||
    _SettingsPage.security => 1,
    _SettingsPage.editProfile ||
    _SettingsPage.changePassword ||
    _SettingsPage.exportBackup ||
    _SettingsPage.importBackup => 2,
  };

  void _openSubPage(_SettingsPage next, {_SettingsPage? backTo}) {
    HapticFeedback.selectionClick();
    if (_searchFocus.hasFocus) {
      _searchFocus.unfocus();
    }
    final goingForward = _pageDepth(next) >= _pageDepth(_page) && next != _SettingsPage.main;
    setState(() {
      _isForwardNav = goingForward;
      if (backTo != null) {
        _returnPage = backTo;
      } else if (next == _SettingsPage.main) {
        _returnPage = _SettingsPage.main;
      } else if (_page == _SettingsPage.main || _page == _SettingsPage.account) {
        _returnPage = _page;
      }
      _page = next;
      _passError = null;
      _importError = null;
      _syncLocalError = null;
      _showPairingQr = false;
      _pairingQrBytes = null;
      _exportedBundle = null;
      _confirmWipe = false;
      _ownerNameCtrl.text = widget.viewModel.settings.ownerName;
      _syncUrlCtrl.text = widget.viewModel.syncConfig.databaseUrl;
      _syncKeyCtrl.text = widget.viewModel.syncConfig.syncKey;
      _syncDeviceNameCtrl.text = widget.viewModel.syncConfig.deviceName.isNotEmpty
          ? widget.viewModel.syncConfig.deviceName
          : widget.viewModel.deviceCapabilities.deviceName;
      _oldPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      _exportKeyCtrl.clear();
      _importPayloadCtrl.clear();
      _importKeyCtrl.clear();
    });
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      _scrollCtrl.jumpTo(0);
    }
  }

  Future<void> _openAvatarPickerModal() async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => KovaThemeScope(
        palette: KovaThemeScope.of(context),
        child: _AvatarPickerSheet(
          viewModel: widget.viewModel,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  int _passwordStrength(String pass) {
    if (pass.isEmpty) return 0;
    var score = 1;
    if (pass.length >= 6) score++;
    if (pass.length >= 8 &&
        RegExp(r'[A-Za-z]').hasMatch(pass) &&
        RegExp(r'\d').hasMatch(pass)) {
      score++;
    }
    if (pass.length >= 10 && RegExp(r'[^A-Za-z0-9]').hasMatch(pass)) {
      score++;
    }
    return score.clamp(0, 4);
  }

  Future<void> _submitPasswordChange() async {
    final oldVal = _oldPassCtrl.text.trim();
    final newVal = _newPassCtrl.text.trim();
    final confirmVal = _confirmPassCtrl.text.trim();

    final ok = await widget.viewModel.verifyPassword(oldVal);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.vibrate();
      setState(() => _passError = 'Mật khẩu hiện tại chưa chính xác.');
      return;
    }
    if (newVal.length < 4) {
      setState(() => _passError = 'Mật khẩu mới cần tối thiểu 4 ký tự.');
      return;
    }
    if (newVal != confirmVal) {
      setState(() => _passError = 'Mật khẩu xác nhận không trùng khớp.');
      return;
    }
    HapticFeedback.mediumImpact();
    await widget.viewModel.changePassword(newVal);
    if (!mounted) return;
    _openSubPage(_SettingsPage.main);
  }

  Future<void> _openCreateCategoryModal() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => KovaThemeScope(
        palette: KovaThemeScope.of(context),
        child: CreateCategorySheet(
          onCreate: (name, iconKey, colorValue, isIncome) {
            widget.viewModel.addCustomCategory(
              name: name,
              iconKey: iconKey,
              colorValue: colorValue,
              isIncome: isIncome,
            );
          },
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final isCompact = MediaQuery.sizeOf(context).width < 380;
    final iosBg = widget.viewModel.settings.isOledBlack
        ? const Color(0xFF000000)
        : (p.isDark ? const Color(0xFF08090D) : const Color(0xFFF2F2F7));
    final isMain = _page == _SettingsPage.main;

    return SizedBox.expand(
      child: ColoredBox(
        color: iosBg,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              // Full-height scrollable Settings canvas with authentic iOS Cupertino
              // parallax push/pop + interactive 1:1 left-edge swipe back!
              AnimatedContainer(
                duration: _edgeDragPx > 0
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
                curve: KovaMotion.fluidCurve,
                transform: Matrix4.translationValues(_edgeDragPx, 0, 0),
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    bottomInset + safeBottom + (isMain ? 92 : 32),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    reverseDuration: const Duration(milliseconds: 220),
                    switchInCurve: KovaMotion.fluidCurve,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: [...previousChildren, ?currentChild],
                      );
                    },
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key == ValueKey(_page);
                      final dx = isIncoming
                          ? (_isForwardNav ? 0.34 : -0.18)
                          : (_isForwardNav ? -0.22 : 0.30);
                      return FadeTransition(
                        opacity: CurvedAnimation(
                          parent: animation,
                          curve: const Interval(0.0, 0.72),
                        ),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(dx, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: RepaintBoundary(
                      key: ValueKey(_page),
                      child: switch (_page) {
                        _SettingsPage.main => _buildMainView(p),
                        _SettingsPage.account => _buildAccountView(p),
                        _SettingsPage.security => _buildSecurityView(p),
                        _SettingsPage.appearance => _buildAppearanceView(p),
                        _SettingsPage.reminder => _buildReminderView(p),
                        _SettingsPage.autoLock => _buildAutoLockView(p),
                        _SettingsPage.editProfile => _buildEditProfileView(p),
                        _SettingsPage.categories => _buildCategoriesView(p),
                        _SettingsPage.shortcuts => _buildShortcutsView(p),
                        _SettingsPage.cloudSync => _buildCloudSyncView(p),
                        _SettingsPage.changePassword =>
                          _buildChangePasswordView(p),
                        _SettingsPage.exportBackup => _buildExportBackupView(p),
                        _SettingsPage.importBackup => _buildImportBackupView(p),
                      },
                    ),
                  ),
                ),
              ),

              // Native iOS Left-Edge Interactive Swipe-Back Gesture Strip
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 24,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragUpdate: (d) {
                    setState(() {
                      _edgeDragPx = (_edgeDragPx + d.delta.dx).clamp(
                        0.0,
                        280.0,
                      );
                    });
                  },
                  onHorizontalDragEnd: (d) {
                    final fastSwipe = (d.primaryVelocity ?? 0) > 460;
                    if (_edgeDragPx > 82 || fastSwipe) {
                      setState(() => _edgeDragPx = 0.0);
                      if (isMain) {
                        HapticFeedback.selectionClick();
                        widget.onClose();
                      } else {
                        _openSubPage(_returnPage);
                      }
                    } else {
                      setState(() => _edgeDragPx = 0.0);
                    }
                  },
                  onHorizontalDragCancel: () =>
                      setState(() => _edgeDragPx = 0.0),
                ),
              ),

              // Floating iOS 27 Bottom Liquid Glass Search Capsule (Root Settings only)
              if (isMain)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottomInset,
                  child: RepaintBoundary(
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        (bottomInset > 0 ? 12 : safeBottom + 14),
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            iosBg.withValues(alpha: 0.96),
                            iosBg.withValues(alpha: 0.80),
                            iosBg.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: AnimatedScale(
                              duration: const Duration(milliseconds: 220),
                              curve: KovaMotion.springCurve,
                              scale: _searchFocused ? 1.015 : 1.0,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: isCompact ? 13 : 20,
                                    sigmaY: isCompact ? 13 : 20,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    height: 46,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.isDark
                                          ? (_searchFocused
                                                ? const Color(0xD928282E)
                                                : const Color(0xBF222226))
                                          : (_searchFocused
                                                ? const Color(0xECFFFFFF)
                                                : const Color(0xCCFFFFFF)),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: _searchFocused
                                            ? _iosBlue(p).withValues(alpha: 0.55)
                                            : (p.isDark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.14,
                                                    )
                                                  : Colors.white.withValues(
                                                      alpha: 0.92,
                                                    )),
                                        width: _searchFocused ? 1.1 : 0.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: _searchFocused
                                              ? _iosBlue(
                                                  p,
                                                ).withValues(alpha: 0.16)
                                              : Colors.black.withValues(
                                                  alpha: p.isDark ? 0.42 : 0.10,
                                                ),
                                          blurRadius: _searchFocused ? 24 : 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        AnimatedScale(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          curve: Curves.easeOutBack,
                                          scale: _searchFocused ? 1.10 : 1.0,
                                          child: Icon(
                                            CupertinoIcons.search,
                                            size: 17,
                                            color: _searchFocused
                                                ? _iosBlue(p)
                                                : p.muted,
                                          ),
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: TextField(
                                            controller: _searchCtrl,
                                            focusNode: _searchFocus,
                                            onChanged: (v) => setState(
                                              () => _searchQuery = v,
                                            ),
                                            style: p.textStyle(size: 15.5),
                                            decoration: InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              hintText: 'Tìm kiếm',
                                              hintStyle: p.textStyle(
                                                size: 15.5,
                                                color: p.muted,
                                              ),
                                            ),
                                          ),
                                        ),
                                        AnimatedSwitcher(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          transitionBuilder: (c, a) =>
                                              ScaleTransition(
                                                scale: a,
                                                child: FadeTransition(
                                                  opacity: a,
                                                  child: c,
                                                ),
                                              ),
                                          child: _searchQuery.isNotEmpty
                                              ? GestureDetector(
                                                  key: const ValueKey(
                                                    'clear_q',
                                                  ),
                                                  onTap: () {
                                                    HapticFeedback.selectionClick();
                                                    _searchCtrl.clear();
                                                    setState(
                                                      () => _searchQuery = '',
                                                    );
                                                  },
                                                  child: Icon(
                                                    CupertinoIcons
                                                        .xmark_circle_fill,
                                                    size: 17,
                                                    color: p.muted,
                                                  ),
                                                )
                                              : const SizedBox.shrink(
                                                  key: ValueKey('no_q'),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: (_searchFocused || _searchQuery.isNotEmpty)
                                ? Padding(
                                    padding: const EdgeInsets.only(left: 10),
                                    child: GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        _searchCtrl.clear();
                                        _searchFocus.unfocus();
                                        setState(() => _searchQuery = '');
                                      },
                                      child: Container(
                                        height: 44,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _iosCardColor(p),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Center(
                                          child: Text(
                                            'Hủy',
                                            style: p.textStyle(
                                              size: 14.5,
                                              weight: FontWeight.w600,
                                              color: _iosBlue(p),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _iosCardColor(KovaPalette p) {
    if (widget.viewModel.settings.isOledBlack) return const Color(0xFF141416);
    return p.isDark ? const Color(0xFF1C1C1F) : const Color(0xFFFFFFFF);
  }

  Color _iosBlue(KovaPalette p) =>
      p.isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);

  /// Concentric iOS 27 ultra-rounded 26px grouped card.
  Widget _iosGroup(KovaPalette p, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: _iosCardColor(p),
        borderRadius: BorderRadius.circular(26),
        boxShadow: p.isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x08000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  /// Hardware-cheap tactile iOS 27 Liquid Glass circular button (`<` or `×`).
  /// Uses specular rim + layered translucent gradient instead of per-button
  /// BackdropFilter so Settings transitions stay locked at 60/120fps.
  Widget _glassCircleButton({
    required KovaPalette p,
    required IconData icon,
    required VoidCallback onTap,
    double iconSize = 16,
  }) {
    return _TactileGlassCircleButton(
      p: p,
      icon: icon,
      iconSize: iconSize,
      onTap: onTap,
    );
  }

  String _autoLockLabel(int seconds) => switch (seconds) {
    0 => 'Tắt',
    1 => 'Ngay',
    60 => '1 phút',
    300 => '5 phút',
    _ => '${seconds}s',
  };

  Future<void> _exportCsvAction() async {
    final vm = widget.viewModel;
    final csv = vm.exportCsv();
    final now = DateTime.now();
    final name =
        'kova_giaodich_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.csv';
    final shared = await vm.nativeService.shareFile(
      filename: name,
      content: csv,
      subject: 'Bảng giao dịch Kova CSV',
    );
    if (!shared) {
      await Clipboard.setData(ClipboardData(text: csv));
      vm.showToast('Đã sao chép bảng CSV giao dịch');
    }
  }

  Widget _buildMainView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    final q = _searchQuery.trim().toLowerCase();
    final hh = s.dailyReminderHour.toString().padLeft(2, '0');
    final mm = s.dailyReminderMinute.toString().padLeft(2, '0');
    final syncTrailing = switch (vm.syncStatus.state) {
      CloudSyncState.connected => 'Bật',
      CloudSyncState.connecting || CloudSyncState.syncing => 'Đang sync',
      CloudSyncState.offline => 'Chờ mạng',
      CloudSyncState.error => 'Lỗi',
      CloudSyncState.disabled => 'Tắt',
    };

    bool match(String label) => q.isEmpty || label.toLowerCase().contains(q);

    List<Widget> buildGroup(List<(String, Widget)> entries) {
      final visible = entries.where((e) => match(e.$1)).toList();
      if (visible.isEmpty) return const [];
      final rows = <Widget>[];
      for (var i = 0; i < visible.length; i++) {
        if (i > 0) rows.add(_insetDivider(p));
        rows.add(visible[i].$2);
      }
      return [_iosGroup(p, rows), const SizedBox(height: 16)];
    }

    return Column(
      key: const ValueKey('settings_main'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // iOS 27 Centered Header + Floating Glass Close Circle
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              const SizedBox(width: 38),
              Expanded(
                child: Text(
                  'Cài đặt',
                  textAlign: TextAlign.center,
                  style: p.textStyle(size: 17, weight: FontWeight.w600),
                ),
              ),
              _glassCircleButton(
                p: p,
                icon: CupertinoIcons.xmark,
                iconSize: 15,
                onTap: widget.onClose,
              ),
            ],
          ),
        ),

        // 1. Apple Account Style Profile Card (opens Tài khoản Kova!)
        if (q.isEmpty) ...[
          _iosGroup(p, [
            InkWell(
              onTap: () => _openSubPage(_SettingsPage.account),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    KovaAvatarCircle.fromSettings(
                      settings: s,
                      size: 56,
                      isDark: p.isDark,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.ownerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: p.textStyle(
                              size: 19,
                              weight: FontWeight.w600,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tài khoản Kova, Đồng bộ & Bảo mật',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: p.textStyle(size: 13, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 14,
                      color: p.muted.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ),
            ),
          ]),
          const SizedBox(height: 16),
        ],

        // 2. Core iOS 27 Groups (26px cards, zero small subtitle clutter!)
        ...buildGroup([
          (
            'Giao diện sáng tối oled màu nhấn liquid glass',
            _navTile(
              p: p,
              icon: CupertinoIcons.circle_lefthalf_fill,
              badgeColor: const Color(0xFF111827),
              title: 'Giao diện',
              trailingText: s.resolvedThemePreset.label,
              onTap: () => _openSubPage(_SettingsPage.appearance),
            ),
          ),
          (
            'Đồng bộ Realtime cloud firebase qr',
            _navTile(
              p: p,
              icon: CupertinoIcons.arrow_2_circlepath,
              badgeColor: const Color(0xFF007AFF),
              title: 'Đồng bộ Realtime',
              trailingText: syncTrailing,
              trailingColor: vm.syncStatus.state == CloudSyncState.error
                  ? const Color(0xFFFF3B30)
                  : null,
              onTap: () => _openSubPage(_SettingsPage.cloudSync),
            ),
          ),
          (
            'Danh mục tùy chỉnh',
            _navTile(
              p: p,
              icon: CupertinoIcons.square_grid_2x2_fill,
              badgeColor: const Color(0xFFAF52DE),
              title: 'Danh mục',
              trailingText: vm.customCategories.isEmpty
                  ? null
                  : '${vm.customCategories.length}',
              onTap: () => _openSubPage(_SettingsPage.categories),
            ),
          ),
          (
            'Phím tắt iOS Apple Shortcuts',
            _navTile(
              p: p,
              icon: CupertinoIcons.bolt_fill,
              badgeColor: const Color(0xFF32ADE6),
              title: 'Phím tắt iOS',
              onTap: () => _openSubPage(_SettingsPage.shortcuts),
            ),
          ),
        ]),

        ...buildGroup([
          (
            'Tự bắt tin nhắn ngân hàng sms',
            _switchTile(
              p: p,
              icon: CupertinoIcons.chat_bubble_text_fill,
              badgeColor: const Color(0xFF34C759),
              title: 'Tự bắt tin nhắn NH',
              value: s.clipboardAutoDetect,
              onChanged: vm.setClipboardAutoDetect,
            ),
          ),
          (
            'Nhắc ghi chi tiêu thông báo',
            _navTile(
              p: p,
              icon: CupertinoIcons.bell_fill,
              badgeColor: const Color(0xFFFF3B30),
              title: 'Nhắc ghi chi tiêu',
              trailingText: s.dailyReminderEnabled ? '$hh:$mm' : 'Tắt',
              onTap: () => _openSubPage(_SettingsPage.reminder),
            ),
          ),
          (
            'Nhắc lịch định kỳ hóa đơn',
            _switchTile(
              p: p,
              icon: CupertinoIcons.calendar,
              badgeColor: const Color(0xFFFF9500),
              title: 'Nhắc lịch định kỳ',
              value: s.billReminderEnabled,
              onChanged: vm.setBillReminderEnabled,
            ),
          ),
        ]),

        ...buildGroup([
          (
            'Face ID Touch ID sinh trắc học bảo mật',
            _switchTile(
              p: p,
              icon: vm.isTouchIdDevice
                  ? CupertinoIcons.lock_shield_fill
                  : CupertinoIcons.viewfinder,
              badgeColor: const Color(0xFF34C759),
              title: vm.biometricLabel,
              value: s.faceIdEnabled,
              onChanged: vm.setFaceIdEnabled,
            ),
          ),
          (
            'Che mờ đa nhiệm App Switcher',
            _switchTile(
              p: p,
              icon: CupertinoIcons.eye_slash_fill,
              badgeColor: const Color(0xFF5856D6),
              title: 'Che mờ đa nhiệm',
              value: s.privacyBlurOnBackground,
              onChanged: vm.setPrivacyBlurOnBackground,
            ),
          ),
          (
            'Ẩn số dư mặc định',
            _switchTile(
              p: p,
              icon: CupertinoIcons.lock_fill,
              badgeColor: const Color(0xFF007AFF),
              title: 'Ẩn số dư mặc định',
              value: s.hideBalanceByDefault,
              onChanged: vm.setHideBalanceByDefault,
            ),
          ),
          (
            'Tự động khóa',
            _navTile(
              p: p,
              icon: CupertinoIcons.timer,
              badgeColor: const Color(0xFFFF3B30),
              title: 'Tự động khóa',
              trailingText: _autoLockLabel(s.autoLockSeconds),
              onTap: () => _openSubPage(_SettingsPage.autoLock),
            ),
          ),
          (
            'Đổi mật khẩu két',
            _navTile(
              p: p,
              icon: CupertinoIcons.lock_rotation,
              badgeColor: const Color(0xFFFF9500),
              title: 'Đổi mật khẩu',
              onTap: () => _openSubPage(_SettingsPage.changePassword),
            ),
          ),
          (
            'Khóa ứng dụng',
            _navTile(
              p: p,
              icon: CupertinoIcons.lock_circle_fill,
              badgeColor: const Color(0xFF8E8E93),
              title: 'Khóa ứng dụng',
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onClose();
                widget.onReplaySplash();
              },
            ),
          ),
        ]),

        ...buildGroup([
          (
            'Xuất sao lưu kova aes',
            _navTile(
              p: p,
              icon: CupertinoIcons.cloud_upload_fill,
              badgeColor: const Color(0xFF34C759),
              title: 'Xuất sao lưu (.kova)',
              onTap: () => _openSubPage(_SettingsPage.exportBackup),
            ),
          ),
          (
            'Khôi phục sao lưu',
            _navTile(
              p: p,
              icon: CupertinoIcons.cloud_download_fill,
              badgeColor: const Color(0xFF007AFF),
              title: 'Khôi phục sao lưu',
              onTap: () => _openSubPage(_SettingsPage.importBackup),
            ),
          ),
          (
            'Xuất file CSV excel',
            _navTile(
              p: p,
              icon: CupertinoIcons.table_fill,
              badgeColor: const Color(0xFF5856D6),
              title: 'Xuất file CSV',
              onTap: _exportCsvAction,
            ),
          ),
        ]),

        if (q.isEmpty)
          _iosGroup(p, [
            if (!_confirmWipe)
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _confirmWipe = true);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Center(
                    child: Text(
                      'Xóa toàn bộ dữ liệu',
                      style: p.textStyle(
                        size: 16,
                        weight: FontWeight.w500,
                        color: const Color(0xFFFF3B30),
                      ),
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Xóa sạch toàn bộ ví, giao dịch, hũ tiết kiệm và hạn mức?',
                      textAlign: TextAlign.center,
                      style: p.textStyle(
                        size: 13.5,
                        weight: FontWeight.w500,
                        color: const Color(0xFFFF3B30),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _confirmWipe = false),
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                color: p.cardSub,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Center(
                                child: Text(
                                  'Hủy',
                                  style: p.textStyle(
                                    size: 14.5,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              HapticFeedback.heavyImpact();
                              await vm.clearAllData();
                              widget.onClose();
                            },
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF3B30),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Center(
                                child: Text(
                                  'Xóa sạch',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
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
              ),
          ]),
      ],
    );
  }

  /// Exact Apple Account style Profile Screen ("Tài khoản Kova")
  Widget _buildAccountView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    final devName = vm.syncConfig.deviceName.trim().isNotEmpty
        ? vm.syncConfig.deviceName.trim()
        : vm.deviceCapabilities.deviceName;
    final walletSummary = vm.wallets.isEmpty
        ? 'Chưa có'
        : (vm.wallets.length == 1
              ? vm.wallets.first.name
              : '${vm.wallets.length} ví');
    final syncTrailing = switch (vm.syncStatus.state) {
      CloudSyncState.connected => 'Đang bật',
      CloudSyncState.connecting || CloudSyncState.syncing => 'Đang sync',
      CloudSyncState.offline => 'Chờ mạng',
      CloudSyncState.error => 'Lỗi',
      CloudSyncState.disabled => 'Tắt',
    };

    return Column(
      key: const ValueKey('settings_account'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Tài khoản Kova', backTarget: _SettingsPage.main),
        const SizedBox(height: 10),

        // Centered Hero Circular Avatar + Bold Name (Exact Apple Account Layout!)
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: _openAvatarPickerModal,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    KovaAvatarCircle.fromSettings(
                      settings: s,
                      size: 98,
                      isDark: p.isDark,
                    ),
                    Positioned(
                      right: -2,
                      bottom: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _iosBlue(p),
                          border: Border.all(
                            color: s.isOledBlack
                                ? const Color(0xFF000000)
                                : (p.isDark
                                      ? const Color(0xFF08090D)
                                      : const Color(0xFFF2F2F7)),
                            width: 2.5,
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.camera_fill,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => _openSubPage(
                  _SettingsPage.editProfile,
                  backTo: _SettingsPage.account,
                ),
                child: Text(
                  s.ownerName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.textStyle(
                    size: 26,
                    weight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Kova Private Vault · AES-256',
                style: p.textStyle(size: 14.5, color: p.muted),
              ),
            ],
          ),
        ),

        const SizedBox(height: 22),

        // Group 1: Gray Apple Account Squircles (Info, Security, Wallets, Recurring)
        _iosGroup(p, [
          _navTile(
            p: p,
            icon: CupertinoIcons.person_crop_rectangle_fill,
            badgeColor: const Color(0xFF8E8E93),
            title: 'Thông tin cá nhân',
            onTap: () => _openSubPage(
              _SettingsPage.editProfile,
              backTo: _SettingsPage.account,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.lock_shield_fill,
            badgeColor: const Color(0xFF8E8E93),
            title: 'Đăng nhập & Bảo mật',
            onTap: () => _openSubPage(
              _SettingsPage.security,
              backTo: _SettingsPage.account,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.creditcard_fill,
            badgeColor: const Color(0xFF8E8E93),
            title: 'Ví & Thanh toán',
            trailingText: walletSummary,
            onTap: () {
              vm.setActiveTab(2);
              widget.onClose();
            },
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.repeat,
            badgeColor: const Color(0xFF8E8E93),
            title: 'Khoản định kỳ',
            trailingText: vm.recurringBills.isEmpty
                ? null
                : '${vm.recurringBills.length} gói',
            onTap: () {
              vm.setActiveTab(2);
              widget.onClose();
            },
          ),
        ]),

        const SizedBox(height: 16),

        // Group 2: Cloud Sync & Encrypted Vault Backup
        _iosGroup(p, [
          _navTile(
            p: p,
            icon: CupertinoIcons.cloud_fill,
            badgeColor: const Color(0xFF38BDF8),
            title: 'Đồng bộ Cloud',
            trailingText: syncTrailing,
            trailingColor: vm.syncStatus.state == CloudSyncState.error
                ? const Color(0xFFFF3B30)
                : null,
            onTap: () => _openSubPage(
              _SettingsPage.cloudSync,
              backTo: _SettingsPage.account,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.cloud_upload_fill,
            badgeColor: const Color(0xFF34C759),
            title: 'Sao lưu mã hóa',
            trailingText: '.kova',
            onTap: () => _openSubPage(
              _SettingsPage.exportBackup,
              backTo: _SettingsPage.account,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.cloud_download_fill,
            badgeColor: const Color(0xFF007AFF),
            title: 'Khôi phục dữ liệu',
            onTap: () => _openSubPage(
              _SettingsPage.importBackup,
              backTo: _SettingsPage.account,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.table_fill,
            badgeColor: const Color(0xFF111827),
            title: 'Xuất bảng CSV',
            onTap: _exportCsvAction,
          ),
        ]),

        const SizedBox(height: 16),

        // Group 3: Exact Apple "This iPhone" Device Card
        _iosGroup(p, [
          InkWell(
            onTap: () => _openSubPage(
              _SettingsPage.cloudSync,
              backTo: _SettingsPage.account,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 40,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: p.isDark
                            ? const Color(0xFF636366)
                            : const Color(0xFF1F2937),
                        width: 1.8,
                      ),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF38BDF8),
                          Color(0xFFFB7185),
                          Color(0xFFFDE68A),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 10,
                          height: 2,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        Container(
                          width: 10,
                          height: 1.5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          devName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 16,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          vm.isTouchIdDevice
                              ? 'Thiết bị này · Touch ID'
                              : 'Thiết bị này · Face ID',
                          style: p.textStyle(size: 13, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 14,
                    color: p.muted.withValues(alpha: 0.55),
                  ),
                ],
              ),
            ),
          ),
        ]),
      ],
    );
  }

  /// Dedicated Security sub-page reachable from Apple Account ("Đăng nhập & Bảo mật")
  Widget _buildSecurityView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    return Column(
      key: const ValueKey('settings_security'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Đăng nhập & Bảo mật'),
        const SizedBox(height: 16),
        _iosGroup(p, [
          _switchTile(
            p: p,
            icon: vm.isTouchIdDevice
                ? CupertinoIcons.lock_shield_fill
                : CupertinoIcons.viewfinder,
            badgeColor: const Color(0xFF34C759),
            title: vm.biometricLabel,
            value: s.faceIdEnabled,
            onChanged: vm.setFaceIdEnabled,
          ),
          _insetDivider(p),
          _switchTile(
            p: p,
            icon: CupertinoIcons.eye_slash_fill,
            badgeColor: const Color(0xFF5856D6),
            title: 'Che mờ đa nhiệm',
            value: s.privacyBlurOnBackground,
            onChanged: vm.setPrivacyBlurOnBackground,
          ),
          _insetDivider(p),
          _switchTile(
            p: p,
            icon: CupertinoIcons.lock_fill,
            badgeColor: const Color(0xFF007AFF),
            title: 'Ẩn số dư mặc định',
            value: s.hideBalanceByDefault,
            onChanged: vm.setHideBalanceByDefault,
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.timer,
            badgeColor: const Color(0xFFFF3B30),
            title: 'Tự động khóa',
            trailingText: _autoLockLabel(s.autoLockSeconds),
            onTap: () => _openSubPage(
              _SettingsPage.autoLock,
              backTo: _SettingsPage.security,
            ),
          ),
          _insetDivider(p),
          _navTile(
            p: p,
            icon: CupertinoIcons.lock_rotation,
            badgeColor: const Color(0xFFFF9500),
            title: 'Đổi mật khẩu két',
            onTap: () => _openSubPage(
              _SettingsPage.changePassword,
              backTo: _SettingsPage.security,
            ),
          ),
        ]),
      ],
    );
  }

  /// Exact iOS 27 Appearance Screen with 3 Visual Mini-iPhone Previews (`Sáng` / `Tối` / `OLED`)
  Widget _buildAppearanceView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    final blue = _iosBlue(p);

    Widget miniPhoneOption(ThemeModePreset preset) {
      final selected = s.resolvedThemePreset == preset;
      final List<Color> wallpaper = switch (preset) {
        ThemeModePreset.light => [
          const Color(0xFFD9F2EC),
          const Color(0xFF8BD8C7),
          p.accent,
        ],
        ThemeModePreset.dark => const [
          Color(0xFF1E2B38),
          Color(0xFF0E2A22),
          Color(0xFF07090F),
        ],
        ThemeModePreset.oled => const [
          Color(0xFF14161D),
          Color(0xFF050507),
          Color(0xFF000000),
        ],
      };
      final miniGlass = preset == ThemeModePreset.light
          ? Colors.white.withValues(alpha: 0.65)
          : Colors.white.withValues(alpha: 0.14);

      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          vm.setThemePreset(preset);
        },
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 68,
              height: 122,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: wallpaper,
                ),
                border: Border.all(
                  color: selected ? blue : p.muted.withValues(alpha: 0.25),
                  width: selected ? 2.2 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '9:41',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 22,
                        decoration: BoxDecoration(
                          color: miniGlass,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 11,
                        width: 40,
                        decoration: BoxDecoration(
                          color: miniGlass,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Text(
              preset.label,
              style: p.textStyle(size: 14, weight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? blue : Colors.transparent,
                border: selected
                    ? null
                    : Border.all(
                        color: p.muted.withValues(alpha: 0.55),
                        width: 1.6,
                      ),
              ),
              child: selected
                  ? const Icon(
                      CupertinoIcons.checkmark_alt,
                      size: 14,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      );
    }

    return Column(
      key: const ValueKey('settings_appearance'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Giao diện'),
        const SizedBox(height: 14),

        // 1. Visual 3-Phone Theme Picker Card (Exact iOS 27 Appearance!)
        _iosGroup(p, [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 22, 12, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (final preset in ThemeModePreset.values)
                  miniPhoneOption(preset),
              ],
            ),
          ),
        ]),

        const SizedBox(height: 16),

        // 2. Luxury Accent Color Swatch Card
        _iosGroup(p, [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: AccentPreset.values.map((preset) {
                final on = s.accent == preset;
                final dotColor = Color(preset.previewColorValue);
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.setAccent(preset);
                    },
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                            border: on
                                ? Border.all(
                                    color: p.isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                    width: 2.4,
                                  )
                                : null,
                          ),
                          child: on
                              ? const Icon(
                                  CupertinoIcons.checkmark_alt,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          preset.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.textStyle(
                            size: 11.5,
                            weight: on ? FontWeight.w600 : FontWeight.w400,
                            color: on ? p.text : p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ]),

        const SizedBox(height: 16),

        // 3. Liquid Glass Bottom Dock Style Card
        _iosGroup(p, [
          for (var i = 0; i < BottomBarStyle.values.length; i++) ...[
            if (i > 0) _insetDivider(p, indent: 18),
            _checkRow(
              p: p,
              title: 'Thanh điều hướng ${BottomBarStyle.values[i].label}',
              selected: s.barStyle == BottomBarStyle.values[i],
              onTap: () => vm.setBarStyle(BottomBarStyle.values[i]),
            ),
          ],
        ]),
      ],
    );
  }

  Widget _buildReminderView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    return Column(
      key: const ValueKey('settings_reminder'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Nhắc ghi chi tiêu'),
        const SizedBox(height: 16),
        _iosGroup(p, [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Thông báo hằng ngày',
                    style: p.textStyle(size: 16, weight: FontWeight.w400),
                  ),
                ),
                _Ios27PillSwitch(
                  value: s.dailyReminderEnabled,
                  onChanged: (v) => vm.setDailyReminder(enabled: v),
                ),
              ],
            ),
          ),
        ]),
        if (s.dailyReminderEnabled) ...[
          const SizedBox(height: 20),
          _iosGroup(p, [
            for (final (i, hr) in [19, 20, 21, 22].indexed) ...[
              if (i > 0) _insetDivider(p, indent: 16),
              _checkRow(
                p: p,
                title: '$hr:00 mỗi tối',
                selected: s.dailyReminderHour == hr,
                onTap: () =>
                    vm.setDailyReminder(enabled: true, hour: hr, minute: 0),
              ),
            ],
          ]),
        ],
      ],
    );
  }

  Widget _buildAutoLockView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    const options = [
      (0, 'Tắt'),
      (1, 'Ngay lập tức'),
      (60, 'Sau 1 phút'),
      (300, 'Sau 5 phút'),
    ];
    return Column(
      key: const ValueKey('settings_autolock'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Tự động khóa'),
        const SizedBox(height: 16),
        _iosGroup(p, [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) _insetDivider(p, indent: 16),
            _checkRow(
              p: p,
              title: options[i].$2,
              selected: s.autoLockSeconds == options[i].$1,
              onTap: () => vm.setAutoLockSeconds(options[i].$1),
            ),
          ],
        ]),
      ],
    );
  }

  Widget _checkRow({
    required KovaPalette p,
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: p.textStyle(size: 16, weight: FontWeight.w400),
              ),
            ),
            if (selected)
              Icon(
                CupertinoIcons.checkmark_alt,
                size: 19,
                color: _iosBlue(p),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditProfileView(KovaPalette p) {
    final s = widget.viewModel.settings;
    return Column(
      key: const ValueKey('settings_profile'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Thông tin cá nhân'),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: _openAvatarPickerModal,
            child: Column(
              children: [
                KovaAvatarCircle.fromSettings(
                  settings: s,
                  size: 86,
                  isDark: p.isDark,
                ),
                const SizedBox(height: 8),
                Text(
                  'Đổi ảnh đại diện',
                  style: p.textStyle(
                    size: 14.5,
                    weight: FontWeight.w600,
                    color: _iosBlue(p),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _iosGroup(p, [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: TextField(
              controller: _ownerNameCtrl,
              autofocus: true,
              style: p.textStyle(size: 16, weight: FontWeight.w500),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Nhập tên của bạn',
                hintStyle: p.textStyle(size: 15, color: p.muted),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () async {
            final name = _ownerNameCtrl.text.trim();
            if (name.isEmpty) return;
            await widget.viewModel.setOwnerName(name);
            if (mounted) _openSubPage(_returnPage);
          },
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(
                'Lưu thông tin',
                style: p.textStyle(
                  size: 15,
                  weight: FontWeight.w600,
                  color: p.brandFg,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesView(KovaPalette p) {
    final vm = widget.viewModel;
    return Column(
      key: const ValueKey('settings_categories'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Danh mục tùy chỉnh'),
        const SizedBox(height: 12),
        Text(
          'Ngoài 12 danh mục chuẩn có sẵn, bạn có thể tạo thêm danh mục riêng cho nhu cầu cá nhân.',
          style: p.textStyle(size: 12.5, color: p.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        if (vm.customCategories.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Text(
                'Chưa có danh mục riêng nào.',
                style: p.textStyle(size: 13, color: p.muted),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(22),
              boxShadow: p.elev1,
            ),
            child: Column(
              children: [
                for (var i = 0; i < vm.customCategories.length; i++) ...[
                  if (i > 0) _insetDivider(p),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        BrandSquircleBadge(
                          logoKey: vm.customCategories[i].iconKey,
                          colorValue: vm.customCategories[i].colorValue,
                          size: 36,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vm.customCategories[i].name,
                                style: p.textStyle(
                                  size: 14,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                vm.customCategories[i].isIncome
                                    ? 'Thu nhập'
                                    : 'Chi tiêu',
                                style: p.textStyle(size: 11.5, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => vm.deleteCustomCategory(
                            vm.customCategories[i].id,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              CupertinoIcons.trash,
                              size: 16,
                              color: p.neg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _openCreateCategoryModal,
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(
                '+ Tạo danh mục mới',
                style: p.textStyle(
                  size: 14,
                  weight: FontWeight.w600,
                  color: p.brandFg,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShortcutsView(KovaPalette p) {
    final shortcuts = [
      ('Ghi chi tiêu ngay', 'kova://expense', 'Gắn vào Action Button / Back Tap'),
      ('Gõ nhanh tiếng Việt', 'kova://quick', 'Mở thẳng thanh gõ nhanh'),
      ('Ghi bằng giọng nói', 'kova://voice', 'Bật micro nói là tự điền'),
      (
        'Tự động ghi qua Shortcuts',
        'kova://add?text=cafe+55k&auto=1',
        'Dùng trong Apple Pay Automation',
      ),
      ('Chuyển tiền giữa ví', 'kova://transfer', 'Mở nhanh bảng chuyển ví'),
    ];
    return Column(
      key: const ValueKey('settings_shortcuts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Apple Shortcuts & Quick Actions'),
        const SizedBox(height: 12),
        Text(
          'Trên iPhone, nhấn giữ icon Kova ngoài Màn hình chính để mở nhanh 4 phím tắt, hoặc dán các URL sau vào ứng dụng Phím tắt (Shortcuts) → Mở URL để gắn vào Gõ mặt lưng (Back Tap) / Action Button / Widget:',
          style: p.textStyle(size: 12.5, color: p.muted, height: 1.45),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              for (var i = 0; i < shortcuts.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 14,
                    endIndent: 14,
                    color: p.muted.withValues(alpha: 0.12),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shortcuts[i].$1,
                              style: p.textStyle(
                                size: 13.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              shortcuts[i].$2,
                              style: p.textStyle(
                                size: 11.5,
                                weight: FontWeight.w600,
                                color: p.accent,
                              ),
                            ),
                            Text(
                              shortcuts[i].$3,
                              style: p.textStyle(size: 11, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await Clipboard.setData(
                            ClipboardData(text: shortcuts[i].$2),
                          );
                          widget.viewModel.showToast(
                            'Đã sao chép ${shortcuts[i].$2}',
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: p.cardSub,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Copy',
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// End-to-End Encrypted Realtime Cloud Sync Sub-Sheet (Firebase RTDB SSE)
  Widget _buildCloudSyncView(KovaPalette p) {
    final vm = widget.viewModel;
    final st = vm.syncStatus;
    final cfg = vm.syncConfig;

    final statusColor = switch (st.state) {
      CloudSyncState.connected => p.pos,
      CloudSyncState.connecting || CloudSyncState.syncing => const Color(0xFF0EA5E9),
      CloudSyncState.offline => const Color(0xFFF59E0B),
      CloudSyncState.error => p.neg,
      CloudSyncState.disabled => p.muted,
    };

    final statusTitle = switch (st.state) {
      CloudSyncState.connected => 'Đang đồng bộ Realtime (AES-256 E2EE)',
      CloudSyncState.connecting => 'Đang kết nối máy chủ đồng bộ...',
      CloudSyncState.syncing => 'Đang đồng bộ dữ liệu...',
      CloudSyncState.offline => 'Đang offline — tự đẩy khi có mạng',
      CloudSyncState.error => 'Kết nối đồng bộ gặp lỗi',
      CloudSyncState.disabled => 'Chưa bật đồng bộ đám mây',
    };

    String formatSyncTime(int ms) {
      if (ms <= 0) return 'Chưa có lần đồng bộ nào';
      final dt = DateTime.fromMillisecondsSinceEpoch(ms);
      final hh = dt.hour.toString().padLeft(2, '0');
      final mm = dt.minute.toString().padLeft(2, '0');
      final ss = dt.second.toString().padLeft(2, '0');
      final dev = st.lastSyncedDeviceName.isNotEmpty
          ? ' từ ${st.lastSyncedDeviceName}'
          : '';
      return 'Đồng bộ lần cuối$dev lúc $hh:$mm:$ss (${dt.day}/${dt.month})';
    }

    const firebaseRulesJson =
        '{\n  "rules": {\n    "kova_vaults": {\n      "\$roomId": {\n        ".read": true,\n        ".write": true\n      }\n    }\n  }\n}';

    return Column(
      key: const ValueKey('settings_cloud_sync'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Đồng bộ Realtime (E2EE)'),
        const SizedBox(height: 12),

        // 1. Live Status Banner Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: p.elev1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      statusTitle,
                      style: p.textStyle(size: 13.5, weight: FontWeight.w700),
                    ),
                  ),
                  if (cfg.enabled)
                    GestureDetector(
                      onTap: _syncBusy
                          ? null
                          : () async {
                              setState(() => _syncBusy = true);
                              await vm.syncCloudNow();
                              if (mounted) setState(() => _syncBusy = false);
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
                          _syncBusy ? '...' : 'Đồng bộ ngay',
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
              const SizedBox(height: 6),
              Text(
                st.errorMessage ?? formatSyncTime(st.lastSyncedMs),
                style: p.textStyle(
                  size: 12,
                  color: st.errorMessage != null ? p.neg : p.muted,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // 2. 1-Tap Pairing between iPhones
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: p.elev1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ghép nối nhanh giữa 2 iPhone',
                style: p.textStyle(size: 13.5, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Dữ liệu luôn được mã hoá AES-256 trên máy trước khi gửi lên Cloud — máy chủ không bao giờ đọc được số tiền.',
                style: p.textStyle(size: 12, color: p.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (cfg.isConfigured) ...[
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          final code = vm.encodeSyncPairingCode();
                          if (_showPairingQr) {
                            setState(() => _showPairingQr = false);
                            return;
                          }
                          final bytes = await vm.nativeService
                              .generateQrCodePng(code);
                          if (mounted) {
                            setState(() {
                              _pairingQrBytes = bytes;
                              _showPairingQr = true;
                            });
                          }
                        },
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.accentSoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.qrcode,
                                  size: 15,
                                  color: p.accent,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _showPairingQr ? 'Ẩn QR' : 'Hiện QR',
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
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        if (!vm.nativeService.isNativeIos) {
                          vm.showToast(
                            'Quét camera QR hoạt động trực tiếp trên iPhone (iOS)',
                          );
                          return;
                        }
                        final scanned = await vm.nativeService.scanQrCode();
                        if (scanned == null || scanned.trim().isEmpty) return;
                        setState(() {
                          _syncBusy = true;
                          _syncLocalError = null;
                        });
                        try {
                          await vm.applySyncPairingCode(scanned.trim());
                          if (mounted) {
                            setState(() {
                              _syncUrlCtrl.text = vm.syncConfig.databaseUrl;
                              _syncKeyCtrl.text = vm.syncConfig.syncKey;
                              _syncBusy = false;
                            });
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() {
                              _syncBusy = false;
                              _syncLocalError = e
                                  .toString()
                                  .replaceFirst('FormatException: ', '');
                            });
                          }
                        }
                      },
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: p.brand,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.qrcode_viewfinder,
                                size: 15,
                                color: p.brandFg,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Quét QR máy kia',
                                style: p.textStyle(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: p.brandFg,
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
              if (_showPairingQr && cfg.isConfigured) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      if (_pairingQrBytes != null)
                        Image.memory(
                          _pairingQrBytes!,
                          width: 184,
                          height: 184,
                          filterQuality: FilterQuality.none,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            'Mã QR hình ảnh tạo trực tiếp trên iPhone (iOS). Bạn vẫn có thể bấm Copy mã ghép nối bên dưới.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      const Text(
                        'Mở Kova trên iPhone thứ 2 → Cài đặt → Đồng bộ Realtime → Quét QR máy kia',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  if (cfg.isConfigured) ...[
                    Expanded(
                      child: GestureDetector(
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          final code = vm.encodeSyncPairingCode();
                          await Clipboard.setData(ClipboardData(text: code));
                          vm.showToast(
                            'Đã sao chép mã ghép nối — gửi sang máy thứ 2 để dán!',
                          );
                        },
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            color: p.cardSub,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(
                              'Copy mã chữ',
                              style: p.textStyle(
                                size: 11.5,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final clip = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        final raw = clip?.text?.trim() ?? '';
                        if (raw.isEmpty) {
                          setState(
                            () => _syncLocalError =
                                'Clipboard trống — hãy Copy mã KOVA-SYNC-V1 từ máy kia trước.',
                          );
                          return;
                        }
                        setState(() {
                          _syncBusy = true;
                          _syncLocalError = null;
                        });
                        try {
                          await vm.applySyncPairingCode(raw);
                          if (mounted) {
                            setState(() {
                              _syncUrlCtrl.text = vm.syncConfig.databaseUrl;
                              _syncKeyCtrl.text = vm.syncConfig.syncKey;
                              _syncBusy = false;
                            });
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() {
                              _syncBusy = false;
                              _syncLocalError = e
                                  .toString()
                                  .replaceFirst('FormatException: ', '');
                            });
                          }
                        }
                      },
                      child: Container(
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.cardSub,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            'Dán mã từ máy khác',
                            style: p.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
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
        ),

        const SizedBox(height: 14),

        // 3. Firebase RTDB URL + E2EE Sync Key Form
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.link, size: 16, color: p.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _syncUrlCtrl,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        style: p.textStyle(size: 13, weight: FontWeight.w500),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText:
                              'URL Firebase RTDB (https://...firebasedatabase.app)',
                          hintStyle: p.textStyle(size: 12.5, color: p.muted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                indent: 44,
                color: p.muted.withValues(alpha: 0.14),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.lock_fill, size: 16, color: p.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _syncKeyCtrl,
                        obscureText: _obscureSyncKey,
                        autocorrect: false,
                        style: p.textStyle(size: 13.5, weight: FontWeight.w600),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Mã bí mật đồng bộ (tối thiểu 6 ký tự)',
                          hintStyle: p.textStyle(size: 12.5, color: p.muted),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _obscureSyncKey = !_obscureSyncKey),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          _obscureSyncKey
                              ? CupertinoIcons.eye
                              : CupertinoIcons.eye_slash,
                          size: 16,
                          color: p.muted,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _syncKeyCtrl.text = vm.generateRandomSyncKey();
                          _obscureSyncKey = false;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.cardSub,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          'Tạo mã',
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
              ),
              Divider(
                height: 1,
                indent: 44,
                color: p.muted.withValues(alpha: 0.14),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.device_phone_portrait, size: 16, color: p.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _syncDeviceNameCtrl,
                        style: p.textStyle(size: 13, weight: FontWeight.w500),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Tên thiết bị này (vd: iPhone 16 Pro)',
                          hintStyle: p.textStyle(size: 12.5, color: p.muted),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        if (_syncLocalError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.negSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _syncLocalError!,
              style: p.textStyle(size: 12, weight: FontWeight.w600, color: p.neg),
            ),
          ),
        ],

        const SizedBox(height: 14),

        Row(
          children: [
            if (cfg.enabled) ...[
              Expanded(
                child: GestureDetector(
                  onTap: _syncBusy
                      ? null
                      : () async {
                          await vm.disableCloudSync();
                          if (mounted) setState(() {});
                        },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.negSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        'Tắt đồng bộ',
                        style: p.textStyle(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: p.neg,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: _syncBusy
                    ? null
                    : () async {
                        final url = _syncUrlCtrl.text.trim();
                        final key = _syncKeyCtrl.text.trim();
                        if (url.isEmpty || !url.contains('.')) {
                          setState(
                            () => _syncLocalError =
                                'Hãy nhập URL Firebase Realtime Database hợp lệ.',
                          );
                          return;
                        }
                        if (key.length < 6) {
                          setState(
                            () => _syncLocalError =
                                'Mã bí mật đồng bộ cần tối thiểu 6 ký tự (hoặc bấm "Tạo mã").',
                          );
                          return;
                        }
                        setState(() {
                          _syncBusy = true;
                          _syncLocalError = null;
                        });
                        await vm.configureAndStartCloudSync(
                          databaseUrl: url,
                          syncKey: key,
                          enabled: true,
                          deviceName: _syncDeviceNameCtrl.text.trim(),
                        );
                        if (mounted) setState(() => _syncBusy = false);
                      },
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: p.brand,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      _syncBusy
                          ? 'Đang kết nối...'
                          : (cfg.enabled
                                ? 'Cập nhật & Đồng bộ'
                                : 'Bật đồng bộ Realtime'),
                      style: p.textStyle(
                        size: 14,
                        weight: FontWeight.w600,
                        color: p.brandFg,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // 4. Collapsible 60-second Free Firebase Setup Guide
        GestureDetector(
          onTap: () => setState(() => _showFirebaseGuide = !_showFirebaseGuide),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hướng dẫn tạo kho Firebase miễn phí (60 giây)',
                      style: p.textStyle(size: 12.5, weight: FontWeight.w700),
                    ),
                    Icon(
                      _showFirebaseGuide
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 14,
                      color: p.muted,
                    ),
                  ],
                ),
                if (_showFirebaseGuide) ...[
                  const SizedBox(height: 10),
                  Text(
                    '1. Vào console.firebase.google.com → tạo 1 Project mới (gói Spark miễn phí).\n'
                    '2. Menu trái chọn Build → Realtime Database → Create Database (chọn Singapore).\n'
                    '3. Copy đường link dạng https://...-default-rtdb.asia-southeast1.firebasedatabase.app dán vào ô URL phía trên.\n'
                    '4. Sang tab Rules trong Realtime Database, dán bộ Rules khóa liệt kê thư mục gốc bên dưới rồi bấm Publish:',
                    style: p.textStyle(size: 12, color: p.muted, height: 1.45),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      firebaseRulesJson,
                      style: p.textStyle(size: 11, color: p.text),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: firebaseRulesJson),
                      );
                      vm.showToast('Đã sao chép Firebase Rules');
                    },
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: p.accentSoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          'Copy Firebase Rules',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w700,
                            color: p.accent,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Redesigned Change Password Sub-Sheet
  Widget _buildChangePasswordView(KovaPalette p) {
    final strength = _passwordStrength(_newPassCtrl.text);
    final strengthLabel = switch (strength) {
      0 => '',
      1 => 'Yếu',
      2 => 'Trung bình',
      3 => 'Tốt',
      _ => 'Rất mạnh',
    };
    final strengthColor = switch (strength) {
      1 => p.neg,
      2 => const Color(0xFFF59E0B),
      3 => p.accent,
      _ => p.pos,
    };

    return Column(
      key: const ValueKey('settings_pass'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Đổi mật khẩu két'),
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              CupertinoIcons.lock_shield_fill,
              size: 28,
              color: p.accent,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Mật khẩu được băm bằng SHA-256 có muối và lưu riêng trong iOS Keychain.',
          textAlign: TextAlign.center,
          style: p.textStyle(size: 12.5, color: p.muted, height: 1.4),
        ),
        const SizedBox(height: 18),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              _passwordInputRow(
                p: p,
                controller: _oldPassCtrl,
                hint: 'Mật khẩu hiện tại',
                obscure: _obscureOld,
                onToggleObscure: () =>
                    setState(() => _obscureOld = !_obscureOld),
              ),
              Divider(
                height: 1,
                indent: 46,
                color: p.muted.withValues(alpha: 0.14),
              ),
              _passwordInputRow(
                p: p,
                controller: _newPassCtrl,
                hint: 'Mật khẩu mới (tối thiểu 4 ký tự)',
                obscure: _obscureNew,
                onToggleObscure: () =>
                    setState(() => _obscureNew = !_obscureNew),
                onChanged: (_) => setState(() => _passError = null),
              ),
              Divider(
                height: 1,
                indent: 46,
                color: p.muted.withValues(alpha: 0.14),
              ),
              _passwordInputRow(
                p: p,
                controller: _confirmPassCtrl,
                hint: 'Nhập lại mật khẩu mới',
                obscure: _obscureConfirm,
                onToggleObscure: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                onChanged: (_) => setState(() => _passError = null),
              ),
            ],
          ),
        ),
        if (strength > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: List.generate(4, (i) {
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 4,
                        margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                        decoration: BoxDecoration(
                          color: i < strength ? strengthColor : p.cardSub,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                strengthLabel,
                style: p.textStyle(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: strengthColor,
                ),
              ),
            ],
          ),
        ],
        if (_passError != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.negSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _passError!,
              style: p.textStyle(
                size: 12.5,
                weight: FontWeight.w600,
                color: p.neg,
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        GestureDetector(
          onTap: _submitPasswordChange,
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: const LinearGradient(
                colors: [Color(0xFF16653E), Color(0xFF0F4A2E)],
              ),
              boxShadow: p.elevBtn,
            ),
            child: Center(
              child: Text(
                'Cập nhật mật khẩu',
                style: p.textStyle(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExportBackupView(KovaPalette p) {
    return Column(
      key: const ValueKey('settings_export'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Xuất sao lưu AES-256'),
        const SizedBox(height: 14),
        Text(
          'Đặt mật khẩu khóa cho file sao lưu `.kova` này. Bạn có thể lưu trực tiếp vào iCloud Drive / Tệp (Files) hoặc AirDrop.',
          style: p.textStyle(size: 12.5, color: p.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: p.elev1,
          ),
          child: _passwordInputRow(
            p: p,
            controller: _exportKeyCtrl,
            hint: 'Mật khẩu sao lưu (tối thiểu 4 ký tự)',
            obscure: true,
            onToggleObscure: null,
          ),
        ),
        if (_exportedBundle != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: SelectableText(
              _exportedBundle!,
              maxLines: 4,
              style: p.textStyle(size: 11, color: p.muted),
            ),
          ),
        ],
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () async {
            if (_exportKeyCtrl.text.trim().length < 4) {
              widget.viewModel.showToast('Mật khẩu cần tối thiểu 4 ký tự');
              return;
            }
            final bundle = widget.viewModel.exportEncryptedBackup(
              _exportKeyCtrl.text.trim(),
            );
            setState(() => _exportedBundle = bundle);
            final now = DateTime.now();
            final filename =
                'kova_backup_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.kova';
            final shared = await widget.viewModel.nativeService.shareFile(
              filename: filename,
              content: bundle,
              subject: 'Bản sao lưu mã hóa Kova Vault',
            );
            if (!shared) {
              await Clipboard.setData(ClipboardData(text: bundle));
              widget.viewModel.showToast(
                'Đã tạo & sao chép chuỗi sao lưu AES-256',
              );
            }
          },
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(
                widget.viewModel.nativeService.isNativeIos
                    ? 'Lưu / Chia sẻ file .kova'
                    : 'Tạo mã & Sao chép',
                style: p.textStyle(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: p.brandFg,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImportBackupView(KovaPalette p) {
    return Column(
      key: const ValueKey('settings_import'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Khôi phục bản sao lưu'),
        const SizedBox(height: 14),
        if (widget.viewModel.nativeService.isNativeIos) ...[
          GestureDetector(
            onTap: () async {
              final content =
                  await widget.viewModel.nativeService.pickBackupFile();
              if (content != null && content.trim().isNotEmpty && mounted) {
                setState(() {
                  _importPayloadCtrl.text = content.trim();
                  _importError = null;
                });
                widget.viewModel.showToast('Đã đọc file sao lưu .kova');
              }
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.folder_fill, size: 16, color: p.accent),
                  const SizedBox(width: 8),
                  Text(
                    'Chọn file .kova từ Tệp (iCloud Drive)',
                    style: p.textStyle(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: p.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: p.elev1,
          ),
          child: TextField(
            controller: _importPayloadCtrl,
            maxLines: 3,
            style: p.textStyle(size: 12.5),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Hoặc dán chuỗi KOVA-VAULT-V1:...',
              hintStyle: p.textStyle(size: 12.5, color: p.muted),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            boxShadow: p.elev1,
          ),
          child: _passwordInputRow(
            p: p,
            controller: _importKeyCtrl,
            hint: 'Mật khẩu giải mã',
            obscure: true,
            onToggleObscure: null,
          ),
        ),
        if (_importError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.negSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _importError!,
              style: p.textStyle(
                size: 12,
                weight: FontWeight.w600,
                color: p.neg,
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () async {
            try {
              await widget.viewModel.importEncryptedBackup(
                _importPayloadCtrl.text.trim(),
                _importKeyCtrl.text.trim(),
              );
              widget.onClose();
            } catch (e) {
              setState(
                () => _importError = e.toString().replaceFirst(
                  'FormatException: ',
                  '',
                ),
              );
            }
          },
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(
                'Khôi phục két dữ liệu',
                style: p.textStyle(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: p.brandFg,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _subHeader(
    KovaPalette p,
    String title, {
    _SettingsPage? backTarget,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          _glassCircleButton(
            p: p,
            icon: CupertinoIcons.chevron_back,
            iconSize: 18,
            onTap: () => _openSubPage(backTarget ?? _returnPage),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: p.textStyle(size: 17, weight: FontWeight.w600),
            ),
          ),
          _glassCircleButton(
            p: p,
            icon: CupertinoIcons.xmark,
            iconSize: 15,
            onTap: widget.onClose,
          ),
        ],
      ),
    );
  }

  Widget _passwordInputRow({
    required KovaPalette p,
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback? onToggleObscure,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        children: [
          Icon(CupertinoIcons.lock_fill, size: 16, color: p.muted),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              onChanged: onChanged,
              style: p.textStyle(size: 14, weight: FontWeight.w500),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: p.textStyle(size: 13.5, color: p.muted),
              ),
            ),
          ),
          if (onToggleObscure != null)
            GestureDetector(
              onTap: onToggleObscure,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  obscure ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                  size: 17,
                  color: p.muted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Glossy iOS 27 30x30 rounded-square settings icon tile with subtle top sheen.
  Widget _iconBadge(IconData icon, Color bg) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.5),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(bg, Colors.white, 0.16)!,
            bg,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.22),
            blurRadius: 4,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Icon(icon, size: 16.5, color: Colors.white),
    );
  }

  Widget _insetDivider(KovaPalette p, {double indent = 60}) {
    return Divider(
      height: 0.5,
      thickness: 0.5,
      indent: indent,
      endIndent: 16,
      color: p.isDark
          ? Colors.white.withValues(alpha: 0.09)
          : const Color(0xFF3C3C43).withValues(alpha: 0.14),
    );
  }

  Widget _switchTile({
    required KovaPalette p,
    required IconData icon,
    required Color badgeColor,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          _iconBadge(icon, badgeColor),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: p.textStyle(size: 16, weight: FontWeight.w400),
            ),
          ),
          const SizedBox(width: 8),
          _Ios27PillSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _navTile({
    required KovaPalette p,
    required IconData icon,
    required Color badgeColor,
    required String title,
    required VoidCallback onTap,
    String? trailingText,
    Color? trailingColor,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            _iconBadge(icon, badgeColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: p.textStyle(size: 16, weight: FontWeight.w400),
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText,
                style: p.textStyle(
                  size: 15.5,
                  color: trailingColor ?? p.muted,
                ),
              ),
            ],
            const SizedBox(width: 6),
            Icon(
              CupertinoIcons.chevron_right,
              size: 14,
              color: p.muted.withValues(alpha: 0.55),
            ),
          ],
        ),
      ),
    );
  }
}

/// Signature iOS 26/27 Elastic Liquid Glass pill toggle switch:
/// stretches the white thumb capsule wider (`34 -> 42 -> 34`) mid-flight!
class _Ios27PillSwitch extends StatefulWidget {
  const _Ios27PillSwitch({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<_Ios27PillSwitch> createState() => _Ios27PillSwitchState();
}

class _Ios27PillSwitchState extends State<_Ios27PillSwitch> {
  bool _stretching = false;
  bool _down = false;

  void _triggerToggle() {
    HapticFeedback.selectionClick();
    setState(() {
      _down = false;
      _stretching = true;
    });
    widget.onChanged(!widget.value);
    Future<void>.delayed(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _stretching = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final stretched = _stretching || _down;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => _triggerToggle(),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        width: 58,
        height: 28,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: widget.value
              ? const Color(0xFF34C759)
              : (p.isDark
                    ? const Color(0x57787880)
                    : const Color(0x2E787880)),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 290),
          curve: KovaMotion.springCurve,
          alignment: widget.value
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            width: stretched ? 41 : 34,
            height: 24,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.white,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Exact Apple Account / Contacts Native-Style Avatar Picker Modal Sheet
/// (Camera, Photo Library, Pastel Monograms, Emoji Characters, Kova Logo Reset).
class _AvatarPickerSheet extends StatefulWidget {
  const _AvatarPickerSheet({
    required this.viewModel,
    required this.onClose,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  late String _type;
  late String _value;
  late int _colorValue;
  String _cachedPhotoB64 = '';
  bool _picking = false;

  static const _pastelColors = [
    0xFFB5D3D5,
    0xFFF29BB8,
    0xFFD1A397,
    0xFFA5B4FC,
  ];

  static const _characterAvatars = [
    ('🐻', 0xFFFDE68A),
    ('🐱', 0xFFFECDD3),
    ('🦊', 0xFFFED7AA),
    ('🐼', 0xFFE2E8F0),
    ('🦁', 0xFFFEF08A),
    ('🦉', 0xFFDDD6FE),
    ('🦈', 0xFFBAE6FD),
  ];

  static const _moreAvatars = [
    ('😊', 0xFFFDE68A),
    ('🏖️', 0xFFBAE6FD),
    ('⚽', 0xFFDDD6FE),
    ('💎', 0xFFA7F3D0),
    ('🚀', 0xFFC7D2FE),
    ('☕', 0xFFF5D0C5),
    ('🌿', 0xFFBBF7D0),
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.viewModel.settings;
    _type = s.avatarType;
    _value = s.avatarValue;
    _colorValue = s.avatarColorValue;
    if (_type == 'photo' && _value.isNotEmpty) {
      _cachedPhotoB64 = _value;
    }
  }

  bool get _hasChanges {
    final s = widget.viewModel.settings;
    return _type != s.avatarType ||
        _value != s.avatarValue ||
        _colorValue != s.avatarColorValue;
  }

  Future<void> _pickPhoto({required bool useCamera}) async {
    if (_picking) return;
    HapticFeedback.selectionClick();
    if (!widget.viewModel.nativeService.isNativeIos) {
      widget.viewModel.showToast(
        'Chọn ảnh từ Camera / Thư viện hoạt động trực tiếp trên iPhone (iOS)',
      );
      return;
    }
    setState(() => _picking = true);
    final b64 = await widget.viewModel.nativeService.pickAvatarPhoto(
      useCamera: useCamera,
    );
    if (!mounted) return;
    setState(() {
      _picking = false;
      if (b64 != null && b64.isNotEmpty) {
        _cachedPhotoB64 = b64;
        _type = 'photo';
        _value = b64;
      }
    });
  }

  void _cycleMonogram() {
    HapticFeedback.selectionClick();
    final curIdx = _type == 'monogram' ? _pastelColors.indexOf(_colorValue) : -1;
    final nextColor = _pastelColors[(curIdx + 1) % _pastelColors.length];
    setState(() {
      _type = 'monogram';
      _value = KovaAvatarCircle.initialsOf(widget.viewModel.settings.ownerName);
      _colorValue = nextColor;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final ownerName = vm.settings.ownerName;
    final blue = p.isDark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
    final blueSoft = blue.withValues(alpha: p.isDark ? 0.20 : 0.13);
    final sheetBg = vm.settings.isOledBlack
        ? const Color(0xFF0E0E10)
        : (p.isDark ? const Color(0xFF141417) : const Color(0xFFFFFFFF));
    final initials = KovaAvatarCircle.initialsOf(ownerName);

    Widget actionCircle(IconData icon, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(shape: BoxShape.circle, color: blueSoft),
          child: Icon(icon, size: 26, color: blue),
        ),
      );
    }

    Widget selectableCircle({
      required String t,
      required String v,
      required int c,
    }) {
      final selected = _type == t && _value == v && (_type != 'monogram' || _colorValue == c);
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _type = t;
            _value = v;
            _colorValue = c;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.all(selected ? 2.5 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: selected ? Border.all(color: blue, width: 2.5) : null,
          ),
          child: KovaAvatarCircle(
            ownerName: ownerName,
            avatarType: t,
            avatarValue: v,
            avatarColorValue: c,
            size: selected ? 59 : 64,
            isDark: p.isDark,
          ),
        ),
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Apple Cancel / Done Modal Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Text(
                      'Hủy',
                      style: p.textStyle(
                        size: 16.5,
                        weight: FontWeight.w400,
                        color: blue,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: !_hasChanges
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            await vm.setOwnerAvatar(
                              type: _type,
                              value: _value,
                              colorValue: _colorValue,
                            );
                            if (mounted) widget.onClose();
                          },
                    child: Text(
                      'Xong',
                      style: p.textStyle(
                        size: 16.5,
                        weight: FontWeight.w600,
                        color: _hasChanges
                            ? blue
                            : p.muted.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Big Centered Preview Avatar + Gray X Reset Badge
                    Center(
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              KovaAvatarCircle(
                                ownerName: ownerName,
                                avatarType: _type,
                                avatarValue: _value,
                                avatarColorValue: _colorValue,
                                size: 102,
                                isDark: p.isDark,
                              ),
                              if (_type != 'logo')
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        _type = 'logo';
                                        _value = '';
                                      });
                                    },
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xE08E8E93),
                                        border: Border.all(
                                          color: sheetBg,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.xmark,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            ownerName,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: p.textStyle(
                              size: 26,
                              weight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Row 1: 4 Soft-Blue Apple Action Circles (Camera | Photos | Emoji | Monogram)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        actionCircle(
                          CupertinoIcons.camera,
                          () => _pickPhoto(useCamera: true),
                        ),
                        actionCircle(
                          CupertinoIcons.photo_on_rectangle,
                          () => _pickPhoto(useCamera: false),
                        ),
                        actionCircle(
                          CupertinoIcons.smiley,
                          () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _type = 'emoji';
                              _value = '🐻';
                              _colorValue = 0xFFFDE68A;
                            });
                          },
                        ),
                        actionCircle(CupertinoIcons.pencil, _cycleMonogram),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Row 2: 4 Quick Pastel Monogram & Uploaded Photo / Logo Circles
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        selectableCircle(
                          t: 'monogram',
                          v: initials,
                          c: _pastelColors[0],
                        ),
                        _cachedPhotoB64.isNotEmpty
                            ? selectableCircle(
                                t: 'photo',
                                v: _cachedPhotoB64,
                                c: _pastelColors[0],
                              )
                            : selectableCircle(
                                t: 'logo',
                                v: '',
                                c: _pastelColors[0],
                              ),
                        selectableCircle(
                          t: 'monogram',
                          v: initials,
                          c: _pastelColors[1],
                        ),
                        selectableCircle(
                          t: 'monogram',
                          v: initials,
                          c: _pastelColors[2],
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Section: Biểu tượng (Memoji-style 4-col grid)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Biểu tượng',
                          style: p.textStyle(size: 18, weight: FontWeight.w700),
                        ),
                        GestureDetector(
                          onTap: () => _pickPhoto(useCamera: false),
                          child: Text(
                            'Chọn ảnh',
                            style: p.textStyle(size: 15, color: blue),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 4,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      children: [
                        Center(
                          child: actionCircle(
                            CupertinoIcons.plus,
                            () => _pickPhoto(useCamera: false),
                          ),
                        ),
                        for (final item in _characterAvatars)
                          Center(
                            child: selectableCircle(
                              t: 'emoji',
                              v: item.$1,
                              c: item.$2,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Section: Khác (More colorful emoji & monogram options)
                    Text(
                      'Khác',
                      style: p.textStyle(size: 18, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 4,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      children: [
                        Center(
                          child: actionCircle(
                            CupertinoIcons.plus,
                            _cycleMonogram,
                          ),
                        ),
                        for (final item in _moreAvatars)
                          Center(
                            child: selectableCircle(
                              t: 'emoji',
                              v: item.$1,
                              c: item.$2,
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
    );
  }
}

/// Tactile, zero-blur-jank circular Liquid Glass navigation button (`<` / `×`).
class _TactileGlassCircleButton extends StatefulWidget {
  const _TactileGlassCircleButton({
    required this.p,
    required this.icon,
    required this.iconSize,
    required this.onTap,
  });

  final KovaPalette p;
  final IconData icon;
  final double iconSize;
  final VoidCallback onTap;

  @override
  State<_TactileGlassCircleButton> createState() =>
      _TactileGlassCircleButtonState();
}

class _TactileGlassCircleButtonState extends State<_TactileGlassCircleButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        scale: _down ? 0.88 : 1.0,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.isDark
                  ? const [Color(0xEB2E2E34), Color(0xD91E1E22)]
                  : const [Color(0xFAFFFFFF), Color(0xEBEEF1F6)],
            ),
            border: Border.all(
              color: p.isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.96),
              width: 0.85,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.isDark ? 0.36 : 0.08),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Icon(widget.icon, size: widget.iconSize, color: p.text),
        ),
      ),
    );
  }
}
