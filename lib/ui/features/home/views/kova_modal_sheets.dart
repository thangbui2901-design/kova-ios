import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

/// Transaction Detail & Edit Sheet
class TransactionDetailSheet extends StatefulWidget {
  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    required this.viewModel,
    required this.onClose,
  });

  final FinanceTransaction transaction;
  final KovaViewModel viewModel;
  final VoidCallback onClose;

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late final TextEditingController _titleCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.transaction.title);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final tx = widget.transaction;
    final walletName = widget.viewModel.walletById(tx.walletId)?.name ?? '';

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              BrandSquircleBadge(
                logoKey: tx.brandLogo,
                colorValue: tx.brandColorValue,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tx.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(tx.amount)} ₫',
                      style: p.textStyle(
                        size: 22,
                        weight: FontWeight.w700,
                        color: tx.type == TransactionType.income
                            ? p.pos
                            : p.text,
                        tabular: true,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tx.categoryId.displayName} · $walletName · ${tx.dayLabel}, ${tx.timeLabel}',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                  ],
                ),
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
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: _titleCtrl,
              style: p.textStyle(size: 14, weight: FontWeight.w600),
              decoration: InputDecoration(
                border: InputBorder.none,
                labelText: 'Tên giao dịch / Ghi chú',
                labelStyle: p.textStyle(size: 12, color: p.muted),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    widget.onClose();
                    widget.viewModel.deleteTransactionWithUndo(tx.id);
                  },
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: p.negSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        'Xóa giao dịch',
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
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    widget.viewModel.updateTransactionTitle(
                      tx.id,
                      _titleCtrl.text,
                    );
                    widget.onClose();
                  },
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: p.brand,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        'Lưu thay đổi',
                        style: p.textStyle(
                          size: 13.5,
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
        ],
      ),
    );
  }
}

/// Blurred iOS Haptic Touch Context Menu Overlay (Long-Press / Right-Click)
class TransactionContextOverlay extends StatelessWidget {
  const TransactionContextOverlay({
    super.key,
    required this.transaction,
    required this.walletName,
    required this.onDismiss,
    required this.onDuplicate,
    required this.onEdit,
    required this.onDelete,
  });

  final FinanceTransaction transaction;
  final String walletName;
  final VoidCallback onDismiss;
  final VoidCallback onDuplicate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return GestureDetector(
      onTap: onDismiss,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: const Color(0x7306080E),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.9, end: 1.0),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              builder: (context, sc, child) =>
                  Transform.scale(scale: sc, child: child),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  KovaSurfaceCard(
                    hero: true,
                    radius: 24,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        BrandSquircleBadge(
                          logoKey: transaction.brandLogo,
                          colorValue: transaction.brandColorValue,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                transaction.title,
                                style: p.textStyle(
                                  size: 14.5,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$walletName · ${transaction.dayLabel}, ${transaction.timeLabel}',
                                style: p.textStyle(size: 12, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${transaction.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(transaction.amount)} ₫',
                          style: p.textStyle(
                            size: 14,
                            weight: FontWeight.w700,
                            color: transaction.type == TransactionType.income
                                ? p.pos
                                : p.text,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 248,
                    child: KovaSurfaceCard(
                      hero: true,
                      radius: 22,
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _ctxRow(
                            p: p,
                            label: 'Ghi lặp lại khoản này',
                            icon: CupertinoIcons.doc_on_doc,
                            onTap: () {
                              onDismiss();
                              onDuplicate();
                            },
                          ),
                          Divider(
                            height: 1,
                            color: p.muted.withValues(alpha: 0.14),
                          ),
                          _ctxRow(
                            p: p,
                            label: 'Sửa thông tin',
                            icon: CupertinoIcons.pencil,
                            onTap: () {
                              onDismiss();
                              onEdit();
                            },
                          ),
                          Divider(
                            height: 1,
                            color: p.muted.withValues(alpha: 0.14),
                          ),
                          _ctxRow(
                            p: p,
                            label: 'Xóa giao dịch',
                            icon: CupertinoIcons.trash,
                            color: p.neg,
                            onTap: () {
                              onDismiss();
                              onDelete();
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ctxRow({
    required KovaPalette p,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? p.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: p.textStyle(size: 13, weight: FontWeight.w600, color: c),
            ),
            Icon(icon, size: 16, color: c.withValues(alpha: 0.8)),
          ],
        ),
      ),
    );
  }
}

/// Top-Up Saving Pot Sheet (+500k / +1 tr / +2 tr)
class TopUpGoalSheet extends StatelessWidget {
  const TopUpGoalSheet({
    super.key,
    required this.goal,
    required this.onTopUp,
    required this.onClose,
  });

  final SavingGoal goal;
  final ValueChanged<int> onTopUp;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final pct = (goal.progress * 100).round();
    final color = Color(goal.colorValue);

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nạp vào hũ tích lũy',
                    style: p.textStyle(size: 12, color: p.muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    goal.name,
                    style: p.textStyle(size: 20, weight: FontWeight.w700),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.cardSub,
                  ),
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tiến độ hiện tại',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    Text(
                      '$pct%',
                      style: p.textStyle(
                        size: 12.5,
                        weight: FontWeight.w700,
                        color: color,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: goal.progress,
                    minHeight: 8,
                    backgroundColor: p.card,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${VnFormat.vnd(goal.currentAmount)} ₫',
                      style: p.textStyle(
                        size: 12.5,
                        weight: FontWeight.w700,
                        tabular: true,
                      ),
                    ),
                    Text(
                      'Mục tiêu ${VnFormat.vnd(goal.targetAmount)} ₫',
                      style: p.textStyle(
                        size: 12,
                        color: p.muted,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Chọn mức trích nhanh từ Vietcombank',
            style: p.textStyle(size: 12, color: p.muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (i, amt) in [500000, 1000000, 2000000].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      onTopUp(amt);
                      onClose();
                    },
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: p.brand,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          '+${VnFormat.shortVnd(amt)}',
                          style: p.textStyle(
                            size: 13,
                            weight: FontWeight.w700,
                            color: p.brandFg,
                            tabular: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Create New Saving Pot Sheet
class CreateGoalSheet extends StatefulWidget {
  const CreateGoalSheet({
    super.key,
    required this.onCreate,
    required this.onClose,
  });

  final void Function(String name, String subtitle, int target, int colorValue)
  onCreate;
  final VoidCallback onClose;

  @override
  State<CreateGoalSheet> createState() => _CreateGoalSheetState();
}

class _CreateGoalSheetState extends State<CreateGoalSheet> {
  final _nameCtrl = TextEditingController();
  final _subCtrl = TextEditingController();
  final _targetCtrl = TextEditingController(text: '10000000');
  int _selectedColor = 0xFF10B981;

  static const _colors = [
    0xFF10B981,
    0xFF0EA5E9,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFFEC4899,
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _subCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tạo hũ tích lũy mới',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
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
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _inputBox(p, _nameCtrl, 'Tên hũ (vd: MacBook Pro)'),
          const SizedBox(height: 10),
          _inputBox(p, _subCtrl, 'Mô tả ngắn (vd: Mục tiêu quý 3)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _targetCtrl,
            'Số tiền mục tiêu (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          Row(
            children: _colors.map((c) {
              final on = _selectedColor == c;
              return GestureDetector(
                onTap: () => setState(() => _selectedColor = c),
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(c),
                    border: on
                        ? Border.all(color: p.text, width: 2.5)
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () {
              final name = _nameCtrl.text.trim();
              final target =
                  int.tryParse(
                    _targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  10000000;
              if (name.isEmpty || target <= 0) return;
              widget.onCreate(name, _subCtrl.text.trim(), target, _selectedColor);
              widget.onClose();
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  'Tạo hũ mới',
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
      ),
    );
  }
}

/// Real Internal Wallet-to-Wallet Transfer Sheet
class WalletTransferSheet extends StatefulWidget {
  const WalletTransferSheet({
    super.key,
    required this.fromWallet,
    required this.wallets,
    required this.onTransfer,
    required this.onClose,
  });

  final WalletAccount fromWallet;
  final List<WalletAccount> wallets;
  final void Function(String fromId, String toId, int amount) onTransfer;
  final VoidCallback onClose;

  @override
  State<WalletTransferSheet> createState() => _WalletTransferSheetState();
}

class _WalletTransferSheetState extends State<WalletTransferSheet> {
  late String _toWalletId;
  final _amountCtrl = TextEditingController(text: '500000');

  @override
  void initState() {
    super.initState();
    _toWalletId = widget.wallets
        .firstWhere(
          (w) => w.id != widget.fromWallet.id,
          orElse: () => widget.fromWallet,
        )
        .id;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final targets = widget.wallets
        .where((w) => w.id != widget.fromWallet.id)
        .toList();

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Chuyển tiền từ ${widget.fromWallet.name}',
                style: p.textStyle(size: 17, weight: FontWeight.w700),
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
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Chọn ví nhận', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: targets.map((w) {
              final on = _toWalletId == w.id;
              return GestureDetector(
                onTap: () => setState(() => _toWalletId = w.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: on ? p.brand : p.cardSub,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    w.name,
                    style: p.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: on ? p.brandFg : p.text,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          _inputBox(
            p,
            _amountCtrl,
            'Số tiền chuyển (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final amt in [500000, 1000000, 2000000])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () => setState(() => _amountCtrl.text = '$amt'),
                      child: Container(
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.cardSub,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            VnFormat.shortVnd(amt),
                            style: p.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                              color: p.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              final amt =
                  int.tryParse(
                    _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (amt <= 0) return;
              widget.onTransfer(widget.fromWallet.id, _toWalletId, amt);
              widget.onClose();
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  'Xác nhận chuyển ví',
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
      ),
    );
  }
}

/// Add New Wallet Sheet
class AddWalletSheet extends StatefulWidget {
  const AddWalletSheet({
    super.key,
    required this.onCreate,
    required this.onClose,
  });

  final void Function(
    String name,
    String label,
    int balance,
    CardNetwork network,
    int color,
    List<int> gradient,
  )
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<AddWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _labelCtrl = TextEditingController(text: 'Tài khoản phụ');
  final _balCtrl = TextEditingController(text: '5000000');
  int _styleIdx = 0;

  static const _styles = [
    (0xFF0A6E4B, [0xFF0A6E4B, 0xFF053E2B], CardNetwork.visa),
    (0xFF1D4ED8, [0xFF2563EB, 0xFF1E3A8A], CardNetwork.visa),
    (0xFF1E293B, [0xFF252832, 0xFF111318], CardNetwork.mastercard),
    (0xFFAE2070, [0xFFB91C6C, 0xFF680E3E], CardNetwork.ewallet),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _labelCtrl.dispose();
    _balCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Thêm thẻ / ví mới',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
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
                  child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _inputBox(p, _nameCtrl, 'Tên ngân hàng / ví (vd: Techcombank)'),
          const SizedBox(height: 10),
          _inputBox(p, _labelCtrl, 'Loại tài khoản (vd: Tài khoản chi tiêu)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _balCtrl,
            'Số dư ban đầu (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_styles.length, (i) {
              final st = _styles[i];
              final on = _styleIdx == i;
              return GestureDetector(
                onTap: () => setState(() => _styleIdx = i),
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  width: 42,
                  height: 28,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      colors: st.$2.map(Color.new).toList(),
                    ),
                    border: on
                        ? Border.all(color: p.accent, width: 2.2)
                        : null,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;
              final bal =
                  int.tryParse(
                    _balCtrl.text.replaceAll(RegExp(r'[^0-9-]'), ''),
                  ) ??
                  0;
              final st = _styles[_styleIdx];
              widget.onCreate(
                name,
                _labelCtrl.text.trim(),
                bal,
                st.$3,
                st.$1,
                st.$2,
              );
              widget.onClose();
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  'Thêm ví',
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
      ),
    );
  }
}

class _BaseBottomSheet extends StatelessWidget {
  const _BaseBottomSheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x59000000),
            blurRadius: 44,
            offset: Offset(0, -14),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 22,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4.5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

Widget _inputBox(
  KovaPalette p,
  TextEditingController ctrl,
  String hint, {
  TextInputType? keyboardType,
}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    decoration: BoxDecoration(
      color: p.cardSub,
      borderRadius: BorderRadius.circular(16),
    ),
    child: TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      style: p.textStyle(size: 13.5, weight: FontWeight.w500),
      decoration: InputDecoration(
        border: InputBorder.none,
        hintText: hint,
        hintStyle: p.textStyle(size: 13.5, color: p.muted),
      ),
    ),
  );
}
