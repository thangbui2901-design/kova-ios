import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/cloud_sync_service.dart';
import '../../../../domain/models/finance_models.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_brand_logo.dart';
import '../../add_transaction/views/voice_receipt_sheets.dart';

enum _SettingsPage {
  main,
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
  bool _confirmWipe = false;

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
  void dispose() {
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

  void _openSubPage(_SettingsPage next) {
    HapticFeedback.selectionClick();
    setState(() {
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

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF0E121B) : const Color(0xFFF3F5FA),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 48,
            offset: Offset(0, -14),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottomInset + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: p.text.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutQuart,
                child: switch (_page) {
                  _SettingsPage.main => _buildMainView(p),
                  _SettingsPage.editProfile => _buildEditProfileView(p),
                  _SettingsPage.categories => _buildCategoriesView(p),
                  _SettingsPage.shortcuts => _buildShortcutsView(p),
                  _SettingsPage.cloudSync => _buildCloudSyncView(p),
                  _SettingsPage.changePassword => _buildChangePasswordView(p),
                  _SettingsPage.exportBackup => _buildExportBackupView(p),
                  _SettingsPage.importBackup => _buildImportBackupView(p),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainView(KovaPalette p) {
    final vm = widget.viewModel;
    final s = vm.settings;
    final hh = s.dailyReminderHour.toString().padLeft(2, '0');
    final mm = s.dailyReminderMinute.toString().padLeft(2, '0');

    return Column(
      key: const ValueKey('settings_main'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Cài đặt',
              style: p.textStyle(size: 24, weight: FontWeight.w700),
            ),
            GestureDetector(
              onTap: widget.onClose,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.card,
                ),
                child: Icon(CupertinoIcons.xmark, size: 15, color: p.muted),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Vault Profile Banner Card (tap name to rename!)
        GestureDetector(
          onTap: () => _openSubPage(_SettingsPage.editProfile),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(24),
              boxShadow: p.elev1,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: p.splashBg,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Center(
                    child: KovaBrandLogo(isDark: p.isDark, size: 42),
                  ),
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
                              s.ownerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: p.textStyle(
                                size: 15,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(
                            CupertinoIcons.pencil,
                            size: 12,
                            color: p.muted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: p.pos,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Kova Vault · AES-256 Offline',
                            style: p.textStyle(size: 11.5, color: p.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    widget.onClose();
                    widget.onReplaySplash();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.lock_fill,
                          size: 12,
                          color: p.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Khóa',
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
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Group 1: Appearance
        _groupLabel(p, 'GIAO DIỆN'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: p.elev1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _iconBadge(
                        p.isDark
                            ? CupertinoIcons.moon_fill
                            : CupertinoIcons.sun_max_fill,
                        p.isDark
                            ? const Color(0xFF6366F1)
                            : const Color(0xFFF59E0B),
                      ),
                      const SizedBox(width: 11),
                      Text(
                        'Chế độ màu',
                        style: p.textStyle(size: 14, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final preset in ThemeModePreset.values)
                          _segItem(
                            p,
                            preset.label,
                            s.resolvedThemePreset == preset,
                            () => vm.setThemePreset(preset),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Divider(
                  height: 1,
                  color: p.muted.withValues(alpha: 0.12),
                ),
              ),
              Text(
                'Màu nhấn',
                style: p.textStyle(
                  size: 12,
                  color: p.muted,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: AccentPreset.values.map((preset) {
                  final on = s.accent == preset;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      vm.setAccent(preset);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: on ? p.card : p.cardSub,
                        borderRadius: BorderRadius.circular(12),
                        border: on
                            ? Border.all(
                                color: Color(preset.previewColorValue),
                                width: 1.4,
                              )
                            : null,
                        boxShadow: on ? p.elevBtn : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(preset.previewColorValue),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            preset.label,
                            style: p.textStyle(
                              size: 12,
                              weight: on ? FontWeight.w700 : FontWeight.w500,
                              color: on ? p.text : p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(
                'Kiểu thanh điều hướng',
                style: p.textStyle(
                  size: 12,
                  color: p.muted,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.cardSub,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: BottomBarStyle.values.map((style) {
                    final on = s.barStyle == style;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          vm.setBarStyle(style);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: on ? p.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                            boxShadow: on ? p.elevBtn : null,
                          ),
                          child: Center(
                            child: Text(
                              style.label,
                              style: p.textStyle(
                                size: 12,
                                weight: on ? FontWeight.w700 : FontWeight.w500,
                                color: on ? p.text : p.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Group 2: Smart Tools, Categories, Shortcuts & Reminders
        _groupLabel(p, 'TIỆN ÍCH THÔNG MINH & NHẮC LỊCH'),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              _navTile(
                p: p,
                icon: CupertinoIcons.square_grid_2x2_fill,
                badgeColor: const Color(0xFF8B5CF6),
                title: 'Danh mục tùy chỉnh',
                trailingText: '${vm.customCategories.length} riêng',
                onTap: () => _openSubPage(_SettingsPage.categories),
              ),
              _insetDivider(p),
              _navTile(
                p: p,
                icon: CupertinoIcons.bolt_horizontal_circle_fill,
                badgeColor: const Color(0xFF0EA5E9),
                title: 'Apple Shortcuts & Phím tắt iOS',
                trailingText: 'kova://',
                onTap: () => _openSubPage(_SettingsPage.shortcuts),
              ),
              _insetDivider(p),
              _switchTile(
                p: p,
                icon: CupertinoIcons.doc_on_clipboard_fill,
                badgeColor: const Color(0xFF10B981),
                title: 'Tự bắt tin nhắn ngân hàng',
                subtitle: 'Gợi ý ghi ngay khi copy biến động số dư',
                value: s.clipboardAutoDetect,
                onChanged: vm.setClipboardAutoDetect,
              ),
              _insetDivider(p),
              _switchTile(
                p: p,
                icon: CupertinoIcons.bell_fill,
                badgeColor: const Color(0xFFF59E0B),
                title: 'Nhắc ghi chi tiêu ($hh:$mm)',
                subtitle: 'Thông báo offline hằng ngày trên iPhone',
                value: s.dailyReminderEnabled,
                onChanged: (v) => vm.setDailyReminder(enabled: v),
              ),
              if (s.dailyReminderEnabled) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(55, 0, 14, 12),
                  child: Row(
                    children: [20, 21, 22].map((hr) {
                      final on = s.dailyReminderHour == hr;
                      return GestureDetector(
                        onTap: () => vm.setDailyReminder(
                          enabled: true,
                          hour: hr,
                          minute: 0,
                        ),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: on ? p.accentSoft : p.cardSub,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$hr:00',
                            style: p.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                              color: on ? p.accent : p.muted,
                              tabular: true,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              _insetDivider(p),
              _switchTile(
                p: p,
                icon: CupertinoIcons.calendar_badge_plus,
                badgeColor: const Color(0xFFEC4899),
                title: 'Nhắc lịch định kỳ & thẻ tín dụng',
                subtitle: 'Báo trước kỳ hạn tiền nhà, gói dịch vụ, sao kê',
                value: s.billReminderEnabled,
                onChanged: vm.setBillReminderEnabled,
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Group 3: Security & Auto-Lock
        _groupLabel(p, 'BẢO MẬT & QUYỀN RIÊNG TƯ'),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              _switchTile(
                p: p,
                icon: vm.isTouchIdDevice
                    ? CupertinoIcons.lock_shield
                    : CupertinoIcons.viewfinder,
                badgeColor: const Color(0xFF10B981),
                title: 'Mở khóa bằng ${vm.biometricLabel}',
                subtitle: 'Sử dụng sinh trắc học iPhone',
                value: s.faceIdEnabled,
                onChanged: vm.setFaceIdEnabled,
              ),
              _insetDivider(p),
              _switchTile(
                p: p,
                icon: CupertinoIcons.eye_slash_fill,
                badgeColor: const Color(0xFF6366F1),
                title: 'Che mờ App Switcher',
                subtitle: 'Bảo vệ số dư khi chuyển ứng dụng',
                value: s.privacyBlurOnBackground,
                onChanged: vm.setPrivacyBlurOnBackground,
              ),
              _insetDivider(p),
              _switchTile(
                p: p,
                icon: CupertinoIcons.lock_shield_fill,
                badgeColor: const Color(0xFF0EA5E9),
                title: 'Mặc định ẩn số dư',
                subtitle: 'Phủ sương số tiền khi vừa mở app',
                value: s.hideBalanceByDefault,
                onChanged: vm.setHideBalanceByDefault,
              ),
              _insetDivider(p),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _iconBadge(
                          CupertinoIcons.timer,
                          const Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 11),
                        Text(
                          'Tự khóa khi rời ứng dụng',
                          style: p.textStyle(size: 14, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: p.cardSub,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Row(
                        children: [
                          for (final opt in [
                            (0, 'Tắt'),
                            (1, 'Ngay'),
                            (60, '1 phút'),
                            (300, '5 phút'),
                          ])
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  vm.setAutoLockSeconds(opt.$1);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: s.autoLockSeconds == opt.$1
                                        ? p.card
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      opt.$2,
                                      style: p.textStyle(
                                        size: 11.5,
                                        weight: s.autoLockSeconds == opt.$1
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: s.autoLockSeconds == opt.$1
                                            ? p.text
                                            : p.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _insetDivider(p),
              _navTile(
                p: p,
                icon: CupertinoIcons.lock_rotation,
                badgeColor: const Color(0xFFF59E0B),
                title: 'Đổi mật khẩu két',
                trailingText: vm.isUsingDefaultPassword ? 'Mặc định' : null,
                onTap: () => _openSubPage(_SettingsPage.changePassword),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Group 4: Realtime Cloud Sync, Offline Backup & Wipe
        _groupLabel(p, 'ĐỒNG BỘ REALTIME & SAO LƯU'),
        Container(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: p.elev1,
          ),
          child: Column(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _openSubPage(_SettingsPage.cloudSync),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      _iconBadge(
                        CupertinoIcons.arrow_2_circlepath_circle_fill,
                        const Color(0xFF0EA5E9),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Đồng bộ Realtime giữa các máy',
                              style: p.textStyle(
                                size: 14,
                                weight: FontWeight.w600,
                              ),
                            ),
                            if (vm.syncStatus.lastSyncedMs > 0 &&
                                vm.syncConfig.enabled)
                              Text(
                                vm.syncStatus.lastSyncedDeviceName.isNotEmpty
                                    ? 'Từ ${vm.syncStatus.lastSyncedDeviceName}'
                                    : 'Đã đồng bộ AES-256 E2EE',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.textStyle(size: 11.5, color: p.muted),
                              ),
                          ],
                        ),
                      ),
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
                            CloudSyncState.offline => const Color(0xFFF59E0B),
                            CloudSyncState.error => p.neg,
                            CloudSyncState.disabled => p.muted,
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        switch (vm.syncStatus.state) {
                          CloudSyncState.connected => 'Bật',
                          CloudSyncState.connecting ||
                          CloudSyncState.syncing =>
                            'Đang sync',
                          CloudSyncState.offline => 'Chờ mạng',
                          CloudSyncState.error => 'Lỗi',
                          CloudSyncState.disabled => 'Tắt',
                        },
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: vm.syncStatus.state == CloudSyncState.error
                              ? p.neg
                              : p.muted,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        CupertinoIcons.chevron_right,
                        size: 14,
                        color: p.muted.withValues(alpha: 0.65),
                      ),
                    ],
                  ),
                ),
              ),
              _insetDivider(p),
              _navTile(
                p: p,
                icon: CupertinoIcons.cloud_upload_fill,
                badgeColor: const Color(0xFF10B981),
                title: 'Xuất file sao lưu AES-256 (.kova)',
                onTap: () => _openSubPage(_SettingsPage.exportBackup),
              ),
              _insetDivider(p),
              _navTile(
                p: p,
                icon: CupertinoIcons.cloud_download_fill,
                badgeColor: const Color(0xFF3B82F6),
                title: 'Khôi phục từ file hoặc chuỗi sao lưu',
                onTap: () => _openSubPage(_SettingsPage.importBackup),
              ),
              _insetDivider(p),
              _navTile(
                p: p,
                icon: CupertinoIcons.table_fill,
                badgeColor: const Color(0xFF8B5CF6),
                title: 'Xuất bảng giao dịch CSV',
                onTap: () async {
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
                },
              ),
              _insetDivider(p),
              if (!_confirmWipe)
                _navTile(
                  p: p,
                  icon: CupertinoIcons.trash_fill,
                  badgeColor: p.neg,
                  title: 'Xóa toàn bộ dữ liệu',
                  titleColor: p.neg,
                  onTap: () => setState(() => _confirmWipe = true),
                )
              else
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Xóa sạch toàn bộ ví, giao dịch, hũ tiết kiệm, sổ nợ và hạn mức?',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.neg,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _confirmWipe = false),
                              child: Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  color: p.cardSub,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(
                                    'Hủy',
                                    style: p.textStyle(
                                      size: 13,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                HapticFeedback.heavyImpact();
                                await vm.clearAllData();
                                widget.onClose();
                              },
                              child: Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  color: p.neg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Center(
                                  child: Text(
                                    'Xác nhận xóa sạch',
                                    style: p.textStyle(
                                      size: 13,
                                      weight: FontWeight.w700,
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEditProfileView(KovaPalette p) {
    return Column(
      key: const ValueKey('settings_profile'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _subHeader(p, 'Tên hiển thị'),
        const SizedBox(height: 14),
        Text(
          'Tên này sẽ hiển thị trên màn hình đăng nhập, thẻ Kova Private và thanh đầu trang.',
          style: p.textStyle(size: 12.5, color: p.muted, height: 1.4),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(18),
            boxShadow: p.elev1,
          ),
          child: TextField(
            controller: _ownerNameCtrl,
            autofocus: true,
            style: p.textStyle(size: 15, weight: FontWeight.w600),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: 'Nhập tên của bạn',
              hintStyle: p.textStyle(size: 14, color: p.muted),
            ),
          ),
        ),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () async {
            final name = _ownerNameCtrl.text.trim();
            if (name.isEmpty) return;
            await widget.viewModel.setOwnerName(name);
            if (mounted) _openSubPage(_SettingsPage.main);
          },
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Center(
              child: Text(
                'Lưu tên hiển thị',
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

  Widget _subHeader(KovaPalette p, String title) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _openSubPage(_SettingsPage.main),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.card),
            child: Icon(CupertinoIcons.back, size: 17, color: p.text),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.textStyle(size: 19, weight: FontWeight.w700),
          ),
        ),
        GestureDetector(
          onTap: widget.onClose,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.card),
            child: Icon(CupertinoIcons.xmark, size: 15, color: p.muted),
          ),
        ),
      ],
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

  Widget _groupLabel(KovaPalette p, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 8),
      child: Text(
        text,
        style: p.textStyle(
          size: 11,
          weight: FontWeight.w700,
          color: p.muted,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _iconBadge(IconData icon, Color bg) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Icon(icon, size: 16, color: bg),
    );
  }

  Widget _segItem(KovaPalette p, String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: on ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: on ? p.elevBtn : null,
        ),
        child: Text(
          label,
          style: p.textStyle(
            size: 12.5,
            weight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? p.text : p.muted,
          ),
        ),
      ),
    );
  }

  Widget _insetDivider(KovaPalette p) {
    return Divider(
      height: 1,
      indent: 55,
      endIndent: 14,
      color: p.muted.withValues(alpha: 0.12),
    );
  }

  Widget _switchTile({
    required KovaPalette p,
    required IconData icon,
    required Color badgeColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          _iconBadge(icon, badgeColor),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: p.textStyle(size: 14, weight: FontWeight.w600),
                ),
                const SizedBox(height: 1),
                Text(subtitle, style: p.textStyle(size: 11.5, color: p.muted)),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: p.accent,
            onChanged: onChanged,
          ),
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
    Color? titleColor,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            _iconBadge(icon, badgeColor),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: p.textStyle(
                  size: 14,
                  weight: FontWeight.w600,
                  color: titleColor ?? p.text,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: p.textStyle(size: 12, color: p.muted),
              ),
              const SizedBox(width: 4),
            ],
            Icon(CupertinoIcons.chevron_right, size: 14, color: p.muted),
          ],
        ),
      ),
    );
  }
}
