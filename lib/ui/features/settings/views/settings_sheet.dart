import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';

/// Complete Offline Security, Theme Customization & Encrypted Backup Sheet.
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
  Future<void> _showChangePasswordDialog() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final p = KovaThemeScope.of(context);
          return AlertDialog(
            backgroundColor: p.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Đổi mật khẩu két',
              style: p.textStyle(size: 17, weight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(p, oldCtrl, 'Mật khẩu hiện tại (mặc định 123456)'),
                const SizedBox(height: 10),
                _dialogField(p, newCtrl, 'Mật khẩu mới (tối thiểu 4 ký tự)'),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: p.textStyle(size: 12, color: p.neg),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Hủy', style: p.textStyle(color: p.muted)),
              ),
              TextButton(
                onPressed: () async {
                  final ok = await widget.viewModel.verifyPassword(
                    oldCtrl.text.trim(),
                  );
                  if (!ok) {
                    setLocal(() => error = 'Mật khẩu hiện tại chưa đúng.');
                    return;
                  }
                  if (newCtrl.text.trim().length < 4) {
                    setLocal(() => error = 'Mật khẩu mới cần tối thiểu 4 ký tự.');
                    return;
                  }
                  await widget.viewModel.changePassword(newCtrl.text.trim());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: Text(
                  'Cập nhật',
                  style: p.textStyle(
                    weight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
    oldCtrl.dispose();
    newCtrl.dispose();
  }

  Future<void> _showExportEncryptedDialog() async {
    final passCtrl = TextEditingController();
    String? exported;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final p = KovaThemeScope.of(context);
          return AlertDialog(
            backgroundColor: p.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Sao lưu mã hóa AES-256',
              style: p.textStyle(size: 17, weight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Đặt mật khẩu khóa cho chuỗi sao lưu offline này.',
                  style: p.textStyle(size: 12.5, color: p.muted),
                ),
                const SizedBox(height: 10),
                _dialogField(p, passCtrl, 'Mật khẩu sao lưu (tối thiểu 4 ký tự)'),
                if (exported != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: SelectableText(
                      exported!,
                      maxLines: 4,
                      style: p.textStyle(size: 11, color: p.muted),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Đóng', style: p.textStyle(color: p.muted)),
              ),
              TextButton(
                onPressed: () async {
                  if (passCtrl.text.trim().length < 4) return;
                  final bundle = widget.viewModel.exportEncryptedBackup(
                    passCtrl.text.trim(),
                  );
                  await Clipboard.setData(ClipboardData(text: bundle));
                  setLocal(() => exported = bundle);
                  widget.viewModel.showToast('Đã sao chép bản sao lưu AES-256');
                },
                child: Text(
                  'Tạo & Sao chép',
                  style: p.textStyle(weight: FontWeight.w700, color: p.accent),
                ),
              ),
            ],
          );
        },
      ),
    );
    passCtrl.dispose();
  }

  Future<void> _showImportEncryptedDialog() async {
    final payloadCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final p = KovaThemeScope.of(context);
          return AlertDialog(
            backgroundColor: p.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Khôi phục bản sao lưu',
              style: p.textStyle(size: 17, weight: FontWeight.w700),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogField(
                  p,
                  payloadCtrl,
                  'Dán chuỗi KOVA-VAULT-V1:...',
                  obscure: false,
                ),
                const SizedBox(height: 10),
                _dialogField(p, passCtrl, 'Mật khẩu giải mã'),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(error!, style: p.textStyle(size: 12, color: p.neg)),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Hủy', style: p.textStyle(color: p.muted)),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await widget.viewModel.importEncryptedBackup(
                      payloadCtrl.text.trim(),
                      passCtrl.text.trim(),
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    widget.onClose();
                  } catch (e) {
                    setLocal(() => error = e.toString().replaceFirst('FormatException: ', ''));
                  }
                },
                child: Text(
                  'Khôi phục',
                  style: p.textStyle(weight: FontWeight.w700, color: p.accent),
                ),
              ),
            ],
          );
        },
      ),
    );
    payloadCtrl.dispose();
    passCtrl.dispose();
  }

  Widget _dialogField(
    KovaPalette p,
    TextEditingController ctrl,
    String hint, {
    bool obscure = true,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: p.cardSub,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        style: p.textStyle(size: 13),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: p.textStyle(size: 12.5, color: p.muted),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final s = vm.settings;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 48,
            offset: Offset(0, -16),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: p.text.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kova Vault · 100% Offline',
                        style: p.textStyle(size: 12, color: p.accent, weight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Giao diện & Bảo mật',
                        style: p.textStyle(size: 20, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: p.cardSub,
                      ),
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 14,
                        color: p.muted,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Section 1: Theme & Bar Style
              _sectionTitle(p, 'Giao diện'),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cardSub,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Chế độ hiển thị',
                          style: p.textStyle(size: 13.5, weight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            _miniChoice(
                              p: p,
                              label: 'Sáng',
                              on: !s.isDarkMode,
                              onTap: () => vm.setDarkMode(false),
                            ),
                            const SizedBox(width: 6),
                            _miniChoice(
                              p: p,
                              label: 'Tối',
                              on: s.isDarkMode,
                              onTap: () => vm.setDarkMode(true),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Màu nhấn thương hiệu',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: AccentPreset.values.map((preset) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _miniChoice(
                              p: p,
                              label: preset.label,
                              on: s.accent == preset,
                              onTap: () => vm.setAccent(preset),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Thanh điều hướng dưới',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: BottomBarStyle.values.map((style) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: _miniChoice(
                              p: p,
                              label: style.label.replaceFirst('Bar ', ''),
                              on: s.barStyle == style,
                              onTap: () => vm.setBarStyle(style),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Section 2: Security
              _sectionTitle(p, 'Bảo mật AES-256 & Quyền riêng tư'),
              Container(
                decoration: BoxDecoration(
                  color: p.cardSub,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    _switchRow(
                      p: p,
                      title: 'Mở khóa bằng Face ID',
                      subtitle: 'Dùng sinh trắc học iOS Keychain',
                      value: s.faceIdEnabled,
                      onChanged: vm.setFaceIdEnabled,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _switchRow(
                      p: p,
                      title: 'Che mờ App Switcher',
                      subtitle: 'Tự làm mờ khi chuyển ứng dụng nền',
                      value: s.privacyBlurOnBackground,
                      onChanged: vm.setPrivacyBlurOnBackground,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _switchRow(
                      p: p,
                      title: 'Mặc định ẩn số dư',
                      subtitle: 'Phủ sương số tiền khi vừa mở khóa',
                      value: s.hideBalanceByDefault,
                      onChanged: vm.setHideBalanceByDefault,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.lock_rotation,
                      label: 'Đổi mật khẩu két bảo mật',
                      onTap: _showChangePasswordDialog,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.lock_shield,
                      label: 'Khóa ứng dụng & xem lại Splash',
                      onTap: () {
                        widget.onClose();
                        widget.onReplaySplash();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Section 3: Offline Encrypted Backup & Export
              _sectionTitle(p, 'Sao lưu & Xuất dữ liệu 100% Offline'),
              Container(
                decoration: BoxDecoration(
                  color: p.cardSub,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.cloud_upload,
                      label: 'Xuất sao lưu mã hóa AES-256',
                      onTap: _showExportEncryptedDialog,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.cloud_download,
                      label: 'Khôi phục từ bản sao lưu',
                      onTap: _showImportEncryptedDialog,
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.table,
                      label: 'Xuất bảng giao dịch CSV (sao chép)',
                      onTap: () async {
                        final csv = vm.exportCsv();
                        await Clipboard.setData(ClipboardData(text: csv));
                        vm.showToast('Đã sao chép bảng CSV giao dịch');
                      },
                    ),
                    Divider(height: 1, color: p.muted.withValues(alpha: 0.14)),
                    _actionRow(
                      p: p,
                      icon: CupertinoIcons.arrow_counterclockwise,
                      label: 'Khôi phục dữ liệu mẫu ban đầu',
                      color: p.neg,
                      onTap: () async {
                        await vm.resetDemoData();
                        widget.onClose();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(KovaPalette p, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: p.textStyle(size: 12.5, weight: FontWeight.w700, color: p.muted),
      ),
    );
  }

  Widget _miniChoice({
    required KovaPalette p,
    required String label,
    required bool on,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? p.brand : p.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: p.textStyle(
              size: 12,
              weight: FontWeight.w600,
              color: on ? p.brandFg : p.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _switchRow({
    required KovaPalette p,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: p.textStyle(size: 13.5, weight: FontWeight.w600),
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

  Widget _actionRow({
    required KovaPalette p,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? p.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 17, color: c),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: p.textStyle(size: 13.5, weight: FontWeight.w600, color: c),
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 14, color: p.muted),
          ],
        ),
      ),
    );
  }
}
