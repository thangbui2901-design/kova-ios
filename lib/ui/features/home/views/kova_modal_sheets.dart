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
    final walletName = widget.viewModel.walletById(tx.walletId)?.name ?? 'Ví';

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
              _closeCircle(p, widget.onClose),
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
              tween: Tween(begin: 0.92, end: 1.0),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutQuart,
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

/// Top-Up & Delete Saving Pot Sheet with flexible source wallet selector
class TopUpGoalSheet extends StatefulWidget {
  const TopUpGoalSheet({
    super.key,
    required this.goal,
    required this.wallets,
    required this.onTopUp,
    required this.onDelete,
    required this.onClose,
  });

  final SavingGoal goal;
  final List<WalletAccount> wallets;
  final void Function(int amount, String? fromWalletId) onTopUp;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  State<TopUpGoalSheet> createState() => _TopUpGoalSheetState();
}

class _TopUpGoalSheetState extends State<TopUpGoalSheet> {
  String? _selectedWalletId;
  final _customAmtCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedWalletId = widget.wallets.firstOrNull?.id;
  }

  @override
  void dispose() {
    _customAmtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final goal = widget.goal;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nạp vào hũ tích lũy',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      goal.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.textStyle(size: 20, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              _closeCircle(p, widget.onClose),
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
          if (widget.wallets.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Trích từ ví',
              style: p.textStyle(size: 12, color: p.muted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.wallets.map((w) {
                final on = _selectedWalletId == w.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedWalletId = w.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.brand : p.cardSub,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      w.name,
                      style: p.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: on ? p.brandFg : p.text,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, amt) in [500000, 1000000, 2000000].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      widget.onTopUp(amt, _selectedWalletId);
                      widget.onClose();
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _inputBox(
                  p,
                  _customAmtCtrl,
                  'Hoặc nhập số tiền khác (VND)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  final amt =
                      int.tryParse(
                        _customAmtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      ) ??
                      0;
                  if (amt <= 0) return;
                  widget.onTopUp(amt, _selectedWalletId);
                  widget.onClose();
                },
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      'Nạp',
                      style: p.textStyle(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onDelete();
              widget.onClose();
            },
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: p.negSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  'Xóa hũ tích lũy này',
                  style: p.textStyle(
                    size: 13,
                    weight: FontWeight.w600,
                    color: p.neg,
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
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 14),
          _inputBox(p, _nameCtrl, 'Tên hũ (vd: Quỹ dự phòng, Du lịch)'),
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
                    border: on ? Border.all(color: p.text, width: 2.5) : null,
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
              widget.onCreate(
                name,
                _subCtrl.text.trim(),
                target,
                _selectedColor,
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

/// Real Internal Wallet-to-Wallet Transfer Sheet (pick BOTH From & To wallets!)
class WalletTransferSheet extends StatefulWidget {
  const WalletTransferSheet({
    super.key,
    required this.initialFromWallet,
    required this.wallets,
    required this.onTransfer,
    required this.onClose,
  });

  final WalletAccount initialFromWallet;
  final List<WalletAccount> wallets;
  final void Function(String fromId, String toId, int amount) onTransfer;
  final VoidCallback onClose;

  @override
  State<WalletTransferSheet> createState() => _WalletTransferSheetState();
}

class _WalletTransferSheetState extends State<WalletTransferSheet> {
  late String _fromWalletId;
  late String _toWalletId;
  final _amountCtrl = TextEditingController(text: '500000');

  @override
  void initState() {
    super.initState();
    _fromWalletId = widget.initialFromWallet.id;
    _toWalletId = widget.wallets
        .firstWhere(
          (w) => w.id != _fromWalletId,
          orElse: () => widget.initialFromWallet,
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
    final targets = widget.wallets.where((w) => w.id != _fromWalletId).toList();
    if (!targets.any((w) => w.id == _toWalletId) && targets.isNotEmpty) {
      _toWalletId = targets.first.id;
    }

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Chuyển tiền giữa các ví',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 14),
          Text('Từ ví nguồn', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.wallets.map((w) {
              final on = _fromWalletId == w.id;
              return GestureDetector(
                onTap: () => setState(() => _fromWalletId = w.id),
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
          Text('Đến ví nhận', style: p.textStyle(size: 12, color: p.muted)),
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
                    color: on ? p.accent : p.cardSub,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    w.name,
                    style: p.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: on ? Colors.white : p.text,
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
              for (final amt in [200000, 500000, 1000000, 2000000])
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
              if (amt <= 0 || _fromWalletId == _toWalletId) return;
              widget.onTransfer(_fromWalletId, _toWalletId, amt);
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

/// Add New Wallet Sheet with quick bank presets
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
    int? creditLimit,
  )
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<AddWalletSheet> {
  final _nameCtrl = TextEditingController();
  final _labelCtrl = TextEditingController(text: 'Tài khoản chính');
  final _balCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  int _styleIdx = 0;

  static const _styles = [
    ('Vietcombank', 0xFF0A6E4B, [0xFF0A6E4B, 0xFF053E2B], CardNetwork.visa),
    ('Techcombank', 0xFFE11D48, [0xFFBE123C, 0xFF7F1D1D], CardNetwork.visa),
    ('MB Bank', 0xFF1D4ED8, [0xFF2563EB, 0xFF1E3A8A], CardNetwork.visa),
    ('MoMo', 0xFFAE2070, [0xFFB91C6C, 0xFF680E3E], CardNetwork.ewallet),
    ('Thẻ tín dụng', 0xFF1E293B, [0xFF252832, 0xFF111318], CardNetwork.mastercard),
    ('Tiền mặt', 0xFFD97706, [0xFFD97706, 0xFF92400E], CardNetwork.ewallet),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _labelCtrl.dispose();
    _balCtrl.dispose();
    _limitCtrl.dispose();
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
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Chọn nhanh mẫu ngân hàng / ví',
            style: p.textStyle(size: 12, color: p.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: List.generate(_styles.length, (i) {
              final st = _styles[i];
              final on = _styleIdx == i;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _styleIdx = i;
                    _nameCtrl.text = st.$1;
                    _labelCtrl.text = st.$4 == CardNetwork.ewallet
                        ? (st.$1 == 'Tiền mặt' ? 'Ví cá nhân' : 'Ví điện tử')
                        : (st.$4 == CardNetwork.mastercard
                              ? 'Thẻ tín dụng'
                              : 'Tài khoản ngân hàng');
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: on
                        ? LinearGradient(colors: st.$3.map(Color.new).toList())
                        : null,
                    color: on ? null : p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    st.$1,
                    style: p.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                      color: on ? Colors.white : p.text,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          _inputBox(p, _nameCtrl, 'Tên ngân hàng / ví (vd: Vietcombank)'),
          const SizedBox(height: 10),
          _inputBox(p, _labelCtrl, 'Loại tài khoản (vd: Tài khoản chi tiêu)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _balCtrl,
            'Số dư hiện tại (VND, để trống = 0)',
            keyboardType: TextInputType.number,
          ),
          if (_styles[_styleIdx].$4 == CardNetwork.mastercard) ...[
            const SizedBox(height: 10),
            _inputBox(
              p,
              _limitCtrl,
              'Hạn mức tín dụng (không bắt buộc)',
              keyboardType: TextInputType.number,
            ),
          ],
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
              final lim = int.tryParse(
                _limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              final st = _styles[_styleIdx];
              widget.onCreate(
                name,
                _labelCtrl.text.trim(),
                bal,
                st.$4,
                st.$2,
                st.$3,
                lim != null && lim > 0 ? lim : null,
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

/// Edit or Delete an Existing Wallet/Card Sheet (Ảnh 3!)
class EditWalletSheet extends StatefulWidget {
  const EditWalletSheet({
    super.key,
    required this.wallet,
    required this.onSave,
    required this.onDelete,
    required this.onClose,
  });

  final WalletAccount wallet;
  final void Function(String name, String label, int balance) onSave;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  State<EditWalletSheet> createState() => _EditWalletSheetState();
}

class _EditWalletSheetState extends State<EditWalletSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _labelCtrl;
  late final TextEditingController _balCtrl;
  bool _confirmDelete = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.wallet.name);
    _labelCtrl = TextEditingController(text: widget.wallet.label);
    _balCtrl = TextEditingController(text: '${widget.wallet.balance}');
  }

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
                'Quản lý ví · ${widget.wallet.name}',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 14),
          _inputBox(p, _nameCtrl, 'Tên ví / ngân hàng'),
          const SizedBox(height: 10),
          _inputBox(p, _labelCtrl, 'Mô tả tài khoản'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _balCtrl,
            'Điều chỉnh số dư (VND)',
            keyboardType: const TextInputType.numberWithOptions(signed: true),
          ),
          const SizedBox(height: 16),
          if (!_confirmDelete)
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _confirmDelete = true),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: p.negSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Xóa thẻ / ví',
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
                      final bal =
                          int.tryParse(
                            _balCtrl.text.replaceAll(RegExp(r'[^0-9-]'), ''),
                          ) ??
                          widget.wallet.balance;
                      widget.onSave(_nameCtrl.text, _labelCtrl.text, bal);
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
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bạn chắc chắn muốn xóa ví "${widget.wallet.name}"?',
                  textAlign: TextAlign.center,
                  style: p.textStyle(
                    size: 13,
                    weight: FontWeight.w600,
                    color: p.neg,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _confirmDelete = false),
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: p.cardSub,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              'Hủy',
                              style: p.textStyle(
                                size: 13.5,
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
                        onTap: () {
                          HapticFeedback.heavyImpact();
                          widget.onDelete();
                          widget.onClose();
                        },
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: p.neg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: Text(
                              'Xác nhận xóa',
                              style: p.textStyle(
                                size: 13.5,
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
        ],
      ),
    );
  }
}

/// Add Recurring Bill Sheet (Spotify, iCloud+, Netflix, Rent, etc.)
class AddRecurringBillSheet extends StatefulWidget {
  const AddRecurringBillSheet({
    super.key,
    required this.wallets,
    required this.onCreate,
    required this.onClose,
  });

  final List<WalletAccount> wallets;
  final void Function(String name, int amount, String due, String walletBadge)
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddRecurringBillSheet> createState() => _AddRecurringBillSheetState();
}

class _AddRecurringBillSheetState extends State<AddRecurringBillSheet> {
  final _nameCtrl = TextEditingController();
  final _amtCtrl = TextEditingController();
  final _dueCtrl = TextEditingController(text: 'Ngày 01 hàng tháng');
  String _walletBadge = 'Ví';

  static const _quickServices = [
    ('iCloud+ 200GB', 69000),
    ('Spotify', 59000),
    ('Netflix', 260000),
    ('YouTube Premium', 79000),
    ('Tiền thuê nhà', 4500000),
  ];

  @override
  void initState() {
    super.initState();
    _walletBadge = widget.wallets.firstOrNull?.badge ?? 'Ví';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amtCtrl.dispose();
    _dueCtrl.dispose();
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
                'Thêm khoản định kỳ',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _quickServices.map((s) {
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _nameCtrl.text = s.$1;
                    _amtCtrl.text = '${s.$2}';
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.$1,
                    style: p.textStyle(size: 12, weight: FontWeight.w600),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _inputBox(p, _nameCtrl, 'Tên dịch vụ (vd: Spotify, Netflix, iCloud+)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _amtCtrl,
            'Số tiền mỗi kỳ (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          _inputBox(p, _dueCtrl, 'Ngày gia hạn (vd: 05 hàng tháng)'),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              final amt =
                  int.tryParse(
                    _amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (_nameCtrl.text.trim().isEmpty || amt <= 0) return;
              widget.onCreate(
                _nameCtrl.text.trim(),
                amt,
                _dueCtrl.text.trim(),
                _walletBadge,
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
                  'Thêm định kỳ',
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

/// Real Month & Year Picker Sheet
class MonthPickerSheet extends StatefulWidget {
  const MonthPickerSheet({
    super.key,
    required this.selectedYear,
    required this.selectedMonth,
    required this.onSelect,
    required this.onClose,
  });

  final int selectedYear;
  final int selectedMonth;
  final void Function(int year, int month) onSelect;
  final VoidCallback onClose;

  @override
  State<MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<MonthPickerSheet> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.selectedYear;
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => setState(() => _year--),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.cardSub,
                  ),
                  child: Icon(CupertinoIcons.chevron_left, size: 16, color: p.text),
                ),
              ),
              Text(
                'Năm $_year',
                style: p.textStyle(
                  size: 18,
                  weight: FontWeight.w700,
                  tabular: true,
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _year++),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.cardSub,
                  ),
                  child: Icon(CupertinoIcons.chevron_right, size: 16, color: p.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.0,
            ),
            itemBuilder: (context, i) {
              final m = i + 1;
              final on = _year == widget.selectedYear && m == widget.selectedMonth;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onSelect(_year, m);
                  widget.onClose();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: on ? p.brand : p.cardSub,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: Text(
                      'Tháng $m',
                      style: p.textStyle(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: on ? p.brandFg : p.text,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

Widget _closeCircle(KovaPalette p, VoidCallback onTap) {
  return GestureDetector(
    onTap: onTap,
    child: Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.cardSub),
      child: Icon(CupertinoIcons.xmark, size: 14, color: p.muted),
    ),
  );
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
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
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
