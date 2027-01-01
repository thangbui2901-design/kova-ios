import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/use_cases/bank_sms_parser.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_bank_card_artwork.dart';
import '../../../core/widgets/kova_micro_widgets.dart';
import '../../add_transaction/views/voice_receipt_sheets.dart';

/// Full Transaction Detail & Editor Sheet (edit amount, type, title, category,
/// wallet(s), date/time, and view/attach/remove receipt photo).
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
  late final TextEditingController _amountCtrl;
  late TransactionType _type;
  late String _categoryKey;
  late String _walletId;
  String? _toWalletId;
  late DateTime _createdAt;
  String? _receiptPath;
  bool _showDatePicker = false;

  @override
  void initState() {
    super.initState();
    final tx = widget.transaction;
    _titleCtrl = TextEditingController(text: tx.title);
    _amountCtrl = TextEditingController(text: '${tx.amount}');
    _type = tx.type;
    _categoryKey = tx.categoryKey;
    _walletId = tx.walletId;
    _toWalletId = tx.toWalletId;
    _createdAt = tx.createdAt;
    _receiptPath = tx.receiptImagePath;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _attachReceipt() async {
    if (!widget.viewModel.nativeService.isNativeIos) {
      widget.viewModel.showToast(
        'Đính kèm ảnh hóa đơn hoạt động trực tiếp trên iPhone (iOS)',
      );
      return;
    }
    final res = await widget.viewModel.nativeService.scanReceipt(
      useCamera: false,
    );
    if (mounted && res != null && res.imagePath.isNotEmpty) {
      setState(() => _receiptPath = res.imagePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final tx = widget.transaction;
    final isTransfer = _type == TransactionType.transfer;
    final cats = _type == TransactionType.income
        ? vm.incomeCategories
        : vm.expenseCategories;
    if (!isTransfer && !cats.any((c) => c.key == _categoryKey) && cats.isNotEmpty) {
      _categoryKey = cats.first.key;
    }
    final hh = _createdAt.hour.toString().padLeft(2, '0');
    final mm = _createdAt.minute.toString().padLeft(2, '0');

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
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isTransfer ? 'Chi tiết chuyển ví' : 'Sửa giao dịch',
                      style: p.textStyle(size: 17, weight: FontWeight.w700),
                    ),
                    Text(
                      '${_createdAt.day}/${_createdAt.month}/${_createdAt.year} · $hh:$mm',
                      style: p.textStyle(
                        size: 12,
                        color: p.muted,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),

          const SizedBox(height: 14),

          if (!isTransfer) ...[
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _segChoice(
                      p,
                      'Chi tiêu',
                      _type == TransactionType.expense,
                      () => setState(() {
                        _type = TransactionType.expense;
                        _categoryKey = CategoryId.food.name;
                      }),
                    ),
                  ),
                  Expanded(
                    child: _segChoice(
                      p,
                      'Thu nhập',
                      _type == TransactionType.income,
                      () => setState(() {
                        _type = TransactionType.income;
                        _categoryKey = CategoryId.income.name;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Amount & Title inputs
          _inputBox(
            p,
            _amountCtrl,
            'Số tiền (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          _inputBox(p, _titleCtrl, 'Tên giao dịch / Ghi chú'),

          if (!isTransfer) ...[
            const SizedBox(height: 12),
            Text('Danh mục', style: p.textStyle(size: 12, color: p.muted)),
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: cats.map((c) {
                final on = _categoryKey == c.key;
                return GestureDetector(
                  onTap: () => setState(() => _categoryKey = c.key),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.brand : p.cardSub,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: on ? p.brandFg : Color(c.colorValue),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          c.name,
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: on ? p.brandFg : p.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          if (vm.wallets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              isTransfer ? 'Từ ví nguồn' : 'Ví thanh toán',
              style: p.textStyle(size: 12, color: p.muted),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: vm.wallets.map((w) {
                final on = _walletId == w.id;
                return GestureDetector(
                  onTap: () => setState(() => _walletId = w.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.brand : p.cardSub,
                      borderRadius: BorderRadius.circular(12),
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
            if (isTransfer) ...[
              const SizedBox(height: 10),
              Text('Đến ví nhận', style: p.textStyle(size: 12, color: p.muted)),
              const SizedBox(height: 7),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: vm.wallets.where((w) => w.id != _walletId).map((w) {
                  final on = _toWalletId == w.id;
                  return GestureDetector(
                    onTap: () => setState(() => _toWalletId = w.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: on ? p.accent : p.cardSub,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        w.name,
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: on ? Colors.white : p.text,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],

          const SizedBox(height: 12),

          // Date & Time toggle
          GestureDetector(
            onTap: () => setState(() => _showDatePicker = !_showDatePicker),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(CupertinoIcons.calendar, size: 15, color: p.accent),
                      const SizedBox(width: 8),
                      Text(
                        'Ngày & giờ giao dịch',
                        style: p.textStyle(size: 12.5, color: p.muted),
                      ),
                    ],
                  ),
                  Text(
                    '${_createdAt.day}/${_createdAt.month}/${_createdAt.year} $hh:$mm',
                    style: p.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_showDatePicker) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 130,
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: p.isDark ? Brightness.dark : Brightness.light,
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.dateAndTime,
                  use24hFormat: true,
                  initialDateTime: _createdAt,
                  onDateTimeChanged: (dt) => setState(() => _createdAt = dt),
                ),
              ),
            ),
          ],

          // Attached Receipt Preview / Add Button
          if (!isTransfer) ...[
            const SizedBox(height: 12),
            if (_receiptPath != null) ...[
              Stack(
                children: [
                  ReceiptThumbnail(
                    nativeService: vm.nativeService,
                    relativePath: _receiptPath!,
                    height: 130,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ReceiptFullscreenViewer(
                            nativeService: vm.nativeService,
                            relativePath: _receiptPath!,
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _receiptPath = null),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Gỡ ảnh',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              GestureDetector(
                onTap: _attachReceipt,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.photo_on_rectangle,
                        size: 15,
                        color: p.accent,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Đính kèm ảnh hóa đơn',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],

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
                        'Xóa',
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
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    final parsedAmt =
                        int.tryParse(
                          _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        tx.amount;
                    if (parsedAmt <= 0) return;
                    final desc = vm.categoryDescriptorForKey(_categoryKey);
                    final builtIn = isTransfer
                        ? CategoryId.transfer
                        : (desc.builtIn ??
                              (_type == TransactionType.income
                                  ? CategoryId.income
                                  : CategoryId.other));
                    vm.updateTransaction(
                      txId: tx.id,
                      title: _titleCtrl.text,
                      amount: parsedAmt,
                      type: _type,
                      categoryId: builtIn,
                      customCategoryId:
                          !isTransfer && desc.isCustom ? desc.key : null,
                      walletId: _walletId,
                      toWalletId: isTransfer ? _toWalletId : null,
                      createdAt: _createdAt,
                      receiptImagePath: _receiptPath,
                      clearReceipt: _receiptPath == null,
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
    final amtPrefix = switch (transaction.type) {
      TransactionType.income => '+',
      TransactionType.transfer => '⇄ ',
      TransactionType.expense => '−',
    };
    return GestureDetector(
      onTap: onDismiss,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          color: const Color(0x7306080E),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.88, end: 1.0),
              duration: const Duration(milliseconds: 300),
              curve: KovaMotion.springCurve,
              builder: (context, sc, child) => Opacity(
                opacity: sc.clamp(0.0, 1.0),
                child: Transform.scale(scale: sc, child: child),
              ),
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
                          '$amtPrefix${VnFormat.vnd(transaction.amount)} ₫',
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
                            label: 'Sửa đầy đủ thông tin',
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

enum _GoalMode { topUp, withdraw, edit }

/// Upgraded Saving Pot Sheet: Nạp vào · Rút về ví · Sửa mục tiêu & deadline · Xóa
class TopUpGoalSheet extends StatefulWidget {
  const TopUpGoalSheet({
    super.key,
    required this.goal,
    required this.wallets,
    required this.onTopUp,
    required this.onWithdraw,
    required this.onUpdate,
    required this.onDelete,
    required this.onClose,
  });

  final SavingGoal goal;
  final List<WalletAccount> wallets;
  final void Function(int amount, String? fromWalletId) onTopUp;
  final void Function(int amount, String? toWalletId) onWithdraw;
  final void Function(
    String name,
    String subtitle,
    int targetAmount,
    int colorValue,
    DateTime? deadline,
    bool clearDeadline,
  )
  onUpdate;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  State<TopUpGoalSheet> createState() => _TopUpGoalSheetState();
}

class _TopUpGoalSheetState extends State<TopUpGoalSheet> {
  _GoalMode _mode = _GoalMode.topUp;
  String? _selectedWalletId;
  final _customAmtCtrl = TextEditingController();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _subCtrl;
  late final TextEditingController _targetCtrl;
  late int _colorValue;
  DateTime? _deadline;
  bool _showDeadlinePicker = false;

  static const _colors = [
    0xFF10B981,
    0xFF0EA5E9,
    0xFF8B5CF6,
    0xFFF59E0B,
    0xFFEC4899,
  ];

  @override
  void initState() {
    super.initState();
    _selectedWalletId = widget.wallets.firstOrNull?.id;
    _nameCtrl = TextEditingController(text: widget.goal.name);
    _subCtrl = TextEditingController(text: widget.goal.subtitle);
    _targetCtrl = TextEditingController(text: '${widget.goal.targetAmount}');
    _colorValue = widget.goal.colorValue;
    _deadline = widget.goal.deadline;
  }

  @override
  void dispose() {
    _customAmtCtrl.dispose();
    _nameCtrl.dispose();
    _subCtrl.dispose();
    _targetCtrl.dispose();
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
                      goal.deadline != null
                          ? 'Hạn mục tiêu: ${goal.deadline!.day}/${goal.deadline!.month}/${goal.deadline!.year}'
                          : 'Hũ tích lũy',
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
          const SizedBox(height: 14),

          // Progress banner
          Container(
            padding: const EdgeInsets.all(14),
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
                      '${VnFormat.vnd(goal.currentAmount)} ₫',
                      style: p.textStyle(
                        size: 14,
                        weight: FontWeight.w700,
                        tabular: true,
                      ),
                    ),
                    Text(
                      '$pct% · ${VnFormat.shortVnd(goal.targetAmount)}',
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
                    minHeight: 7,
                    backgroundColor: p.card,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Mode Switcher: Nạp | Rút | Sửa
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _segChoice(
                    p,
                    'Nạp vào',
                    _mode == _GoalMode.topUp,
                    () => setState(() => _mode = _GoalMode.topUp),
                  ),
                ),
                Expanded(
                  child: _segChoice(
                    p,
                    'Rút về ví',
                    _mode == _GoalMode.withdraw,
                    () => setState(() => _mode = _GoalMode.withdraw),
                  ),
                ),
                Expanded(
                  child: _segChoice(
                    p,
                    'Sửa hũ',
                    _mode == _GoalMode.edit,
                    () => setState(() => _mode = _GoalMode.edit),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (_mode == _GoalMode.edit)
            _buildEditGoalForm(p)
          else
            _buildMoveMoneyForm(p, isWithdraw: _mode == _GoalMode.withdraw),
        ],
      ),
    );
  }

  Widget _buildMoveMoneyForm(KovaPalette p, {required bool isWithdraw}) {
    final presets = isWithdraw
        ? [200000, 500000, widget.goal.currentAmount]
        : [500000, 1000000, 2000000];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.wallets.isNotEmpty) ...[
          Text(
            isWithdraw ? 'Nhận về ví' : 'Trích từ ví',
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
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            for (final (i, amt) in presets.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: amt <= 0
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          if (isWithdraw) {
                            widget.onWithdraw(amt, _selectedWalletId);
                          } else {
                            widget.onTopUp(amt, _selectedWalletId);
                          }
                          widget.onClose();
                        },
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: isWithdraw ? p.cardSub : p.brand,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        isWithdraw && i == 2
                            ? 'Rút hết'
                            : '${isWithdraw ? '−' : '+'}${VnFormat.shortVnd(amt)}',
                        style: p.textStyle(
                          size: 12.5,
                          weight: FontWeight.w700,
                          color: isWithdraw ? p.text : p.brandFg,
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
                isWithdraw ? 'Số tiền muốn rút (VND)' : 'Số tiền nạp khác (VND)',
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
                if (isWithdraw) {
                  widget.onWithdraw(amt, _selectedWalletId);
                } else {
                  widget.onTopUp(amt, _selectedWalletId);
                }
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
                    isWithdraw ? 'Rút' : 'Nạp',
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
      ],
    );
  }

  Widget _buildEditGoalForm(KovaPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _inputBox(p, _nameCtrl, 'Tên hũ tích lũy'),
        const SizedBox(height: 10),
        _inputBox(p, _subCtrl, 'Mô tả ngắn'),
        const SizedBox(height: 10),
        _inputBox(
          p,
          _targetCtrl,
          'Mục tiêu (VND)',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => setState(() => _showDeadlinePicker = !_showDeadlinePicker),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ngày hoàn thành (tùy chọn)',
                  style: p.textStyle(size: 12.5, color: p.muted),
                ),
                Row(
                  children: [
                    Text(
                      _deadline == null
                          ? 'Không đặt'
                          : '${_deadline!.day}/${_deadline!.month}/${_deadline!.year}',
                      style: p.textStyle(
                        size: 12.5,
                        weight: FontWeight.w600,
                        tabular: true,
                      ),
                    ),
                    if (_deadline != null) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => setState(() => _deadline = null),
                        child: Icon(
                          CupertinoIcons.xmark_circle_fill,
                          size: 15,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_showDeadlinePicker)
          SizedBox(
            height: 120,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: p.isDark ? Brightness.dark : Brightness.light,
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime:
                    _deadline ?? DateTime.now().add(const Duration(days: 90)),
                onDateTimeChanged: (dt) => setState(() => _deadline = dt),
              ),
            ),
          ),
        const SizedBox(height: 12),
        Row(
          children: _colors.map((c) {
            final on = _colorValue == c;
            return GestureDetector(
              onTap: () => setState(() => _colorValue = c),
              child: Container(
                margin: const EdgeInsets.only(right: 10),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(c),
                  border: on ? Border.all(color: p.text, width: 2.5) : null,
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  widget.onDelete();
                  widget.onClose();
                },
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.negSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      'Xóa hũ',
                      style: p.textStyle(
                        size: 13,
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
              flex: 2,
              child: GestureDetector(
                onTap: () {
                  final target =
                      int.tryParse(
                        _targetCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      ) ??
                      widget.goal.targetAmount;
                  if (_nameCtrl.text.trim().isEmpty || target <= 0) return;
                  widget.onUpdate(
                    _nameCtrl.text.trim(),
                    _subCtrl.text.trim(),
                    target,
                    _colorValue,
                    _deadline,
                    _deadline == null,
                  );
                  widget.onClose();
                },
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.brand,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Center(
                    child: Text(
                      'Lưu hũ',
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
    );
  }
}

/// Create New Saving Pot Sheet with optional Deadline
class CreateGoalSheet extends StatefulWidget {
  const CreateGoalSheet({
    super.key,
    required this.onCreate,
    required this.onClose,
  });

  final void Function(
    String name,
    String subtitle,
    int target,
    int colorValue,
    DateTime? deadline,
  )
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
  DateTime? _deadline;
  bool _showPicker = false;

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
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              setState(() {
                _showPicker = !_showPicker;
                _deadline ??= DateTime.now().add(const Duration(days: 90));
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hạn hoàn thành (tùy chọn)',
                    style: p.textStyle(size: 12.5, color: p.muted),
                  ),
                  Text(
                    _deadline == null
                        ? 'Chọn ngày'
                        : '${_deadline!.day}/${_deadline!.month}/${_deadline!.year}',
                    style: p.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showPicker)
            SizedBox(
              height: 120,
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: p.isDark ? Brightness.dark : Brightness.light,
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime:
                      _deadline ?? DateTime.now().add(const Duration(days: 90)),
                  onDateTimeChanged: (dt) => setState(() => _deadline = dt),
                ),
              ),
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
                _deadline,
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

/// Real Internal Wallet-to-Wallet Transfer Sheet (logs Transfer history!)
class WalletTransferSheet extends StatefulWidget {
  const WalletTransferSheet({
    super.key,
    required this.initialFromWallet,
    this.initialToWalletId,
    this.initialAmount,
    required this.wallets,
    required this.onTransfer,
    required this.onClose,
  });

  final WalletAccount initialFromWallet;
  final String? initialToWalletId;
  final int? initialAmount;
  final List<WalletAccount> wallets;
  final void Function(String fromId, String toId, int amount, String note)
  onTransfer;
  final VoidCallback onClose;

  @override
  State<WalletTransferSheet> createState() => _WalletTransferSheetState();
}

class _WalletTransferSheetState extends State<WalletTransferSheet> {
  late String _fromWalletId;
  late String _toWalletId;
  late final TextEditingController _amountCtrl;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fromWalletId = widget.initialFromWallet.id;
    _toWalletId =
        widget.initialToWalletId ??
        widget.wallets
            .firstWhere(
              (w) => w.id != _fromWalletId,
              orElse: () => widget.initialFromWallet,
            )
            .id;
    _amountCtrl = TextEditingController(
      text: '${widget.initialAmount ?? 500000}',
    );
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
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
          const SizedBox(height: 12),
          // Luminous Wallet-to-Wallet Particle Transfer Flow Preview
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.wallets
                            .where((w) => w.id == _fromWalletId)
                            .firstOrNull
                            ?.name ??
                        'Ví nguồn',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: p.textStyle(size: 11.5, weight: FontWeight.w700),
                  ),
                ),
              ),
              Expanded(
                child: WalletTransferParticleFlow(
                  active: true,
                  color: p.accent,
                ),
              ),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.wallets
                            .where((w) => w.id == _toWalletId)
                            .firstOrNull
                            ?.name ??
                        'Ví nhận',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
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
          const SizedBox(height: 12),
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
          _inputBox(p, _noteCtrl, 'Ghi chú (không bắt buộc)'),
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
              widget.onTransfer(
                _fromWalletId,
                _toWalletId,
                amt,
                _noteCtrl.text.trim(),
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

/// Add New Wallet Sheet with bank presets + Credit Card statement & due days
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
    int? statementDay,
    int? paymentDueDay,
  )
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<AddWalletSheet> {
  final _nameCtrl = TextEditingController(text: 'MB Bank');
  final _labelCtrl = TextEditingController(text: 'Debit Platinum');
  final _balCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  final _stmtCtrl = TextEditingController();
  final _dueCtrl = TextEditingController();
  int _bankIdx = 0;
  bool _isCreditCard = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _labelCtrl.dispose();
    _balCtrl.dispose();
    _limitCtrl.dispose();
    _stmtCtrl.dispose();
    _dueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final selectedBank = KovaBankSpec.catalog[_bankIdx];
    final isCredit = _isCreditCard;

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

          // Live Mini Sculpted 3D Platinum Card Preview
          Container(
            height: 126,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selectedBank.cardGradient.map(Color.new).toList(),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.34),
                  blurRadius: 20,
                  spreadRadius: -6,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: BankPlatinumReliefBackdrop(
                      spec: selectedBank,
                      compact: true,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            BankLogoImage(
                              spec: selectedBank,
                              height: 22,
                              maxWidth: 105,
                              platinumSilver: true,
                            ),
                            Text(
                              isCredit
                                  ? 'Credit'
                                  : (selectedBank.defaultNetwork ==
                                            CardNetwork.ewallet
                                        ? 'E-Wallet'
                                        : 'Debit'),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '•••• 3422',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 12.5,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CardNetworkMark(
                                  network: isCredit
                                      ? CardNetwork.mastercard
                                      : selectedBank.defaultNetwork,
                                ),
                                if (selectedBank.defaultNetwork !=
                                        CardNetwork.ewallet ||
                                    isCredit)
                                  Text(
                                    'Platinum',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.72,
                                      ),
                                      fontSize: 9.5,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          Text(
            'Chọn ngân hàng / ví gốc (22 ngân hàng & ví)',
            style: p.textStyle(size: 12, color: p.muted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: KovaBankSpec.catalog.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, i) {
                final bank = KovaBankSpec.catalog[i];
                final on = _bankIdx == i;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _bankIdx = i;
                      _nameCtrl.text = bank.name;
                      _labelCtrl.text = _isCreditCard
                          ? 'Thẻ tín dụng'
                          : bank.defaultLabel;
                      if (bank.defaultNetwork == CardNetwork.ewallet) {
                        _isCreditCard = false;
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: on
                          ? LinearGradient(
                              colors: bank.cardGradient.map(Color.new).toList(),
                            )
                          : null,
                      color: on ? null : p.cardSub,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (bank.hasAssetLogo) ...[
                          BankLogoImage(
                            spec: bank,
                            height: 15,
                            maxWidth: 46,
                            platinumSilver: on || p.isDark,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          bank.shortName == 'TM' ? bank.name : bank.name,
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: on ? Colors.white : p.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          if (selectedBank.defaultNetwork != CardNetwork.ewallet) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đây là thẻ tín dụng (có hạn mức & sao kê)',
                    style: p.textStyle(size: 12.5, weight: FontWeight.w600),
                  ),
                  CupertinoSwitch(
                    value: _isCreditCard,
                    activeTrackColor: p.accent,
                    onChanged: (v) => setState(() {
                      _isCreditCard = v;
                      _labelCtrl.text = v
                          ? 'Thẻ tín dụng'
                          : selectedBank.defaultLabel;
                    }),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          _inputBox(p, _nameCtrl, 'Tên ngân hàng / ví (vd: MB Bank, Vietcombank)'),
          const SizedBox(height: 10),
          _inputBox(p, _labelCtrl, 'Loại tài khoản (vd: Debit Platinum)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _balCtrl,
            isCredit
                ? 'Dư nợ hiện tại (VND, để trống = 0)'
                : 'Số dư hiện tại (VND, để trống = 0)',
            keyboardType: TextInputType.number,
          ),
          if (isCredit) ...[
            const SizedBox(height: 10),
            _inputBox(
              p,
              _limitCtrl,
              'Hạn mức tín dụng (vd: 30000000)',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _inputBox(
                    p,
                    _stmtCtrl,
                    'Ngày chốt sao kê (1-31)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _inputBox(
                    p,
                    _dueCtrl,
                    'Ngày hạn thanh toán',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          GestureDetector(
            onTap: () {
              final name = _nameCtrl.text.trim();
              if (name.isEmpty) return;
              final rawBal =
                  int.tryParse(
                    _balCtrl.text.replaceAll(RegExp(r'[^0-9-]'), ''),
                  ) ??
                  0;
              final lim = int.tryParse(
                _limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              final stmt = int.tryParse(
                _stmtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              final due = int.tryParse(
                _dueCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              final matched =
                  KovaBankSpec.resolve(name) ?? selectedBank;
              final isCreditWallet = isCredit && lim != null && lim > 0;
              final normalizedBal =
                  isCreditWallet && rawBal > 0 ? -rawBal : rawBal;
              widget.onCreate(
                name,
                _labelCtrl.text.trim(),
                normalizedBal,
                isCreditWallet ? CardNetwork.mastercard : matched.defaultNetwork,
                matched.brandColor,
                matched.cardGradient,
                isCreditWallet ? lim : null,
                stmt != null && stmt >= 1 && stmt <= 31 ? stmt : null,
                due != null && due >= 1 && due <= 31 ? due : null,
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

/// Edit or Delete an Existing Wallet/Card Sheet
class EditWalletSheet extends StatefulWidget {
  const EditWalletSheet({
    super.key,
    required this.wallet,
    required this.onSave,
    required this.onDelete,
    required this.onClose,
  });

  final WalletAccount wallet;
  final void Function(
    String name,
    String label,
    int balance,
    int? creditLimit,
    int? statementDay,
    int? paymentDueDay,
  )
  onSave;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  State<EditWalletSheet> createState() => _EditWalletSheetState();
}

class _EditWalletSheetState extends State<EditWalletSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _labelCtrl;
  late final TextEditingController _balCtrl;
  late final TextEditingController _limitCtrl;
  late final TextEditingController _stmtCtrl;
  late final TextEditingController _dueCtrl;
  bool _confirmDelete = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.wallet.name);
    _labelCtrl = TextEditingController(text: widget.wallet.label);
    _balCtrl = TextEditingController(text: '${widget.wallet.balance}');
    _limitCtrl = TextEditingController(
      text: widget.wallet.creditLimit?.toString() ?? '',
    );
    _stmtCtrl = TextEditingController(
      text: widget.wallet.statementDay?.toString() ?? '',
    );
    _dueCtrl = TextEditingController(
      text: widget.wallet.paymentDueDay?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _labelCtrl.dispose();
    _balCtrl.dispose();
    _limitCtrl.dispose();
    _stmtCtrl.dispose();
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
            'Điều chỉnh số dư (VND, thẻ tín dụng dùng số âm cho dư nợ)',
            keyboardType: const TextInputType.numberWithOptions(signed: true),
          ),
          if (widget.wallet.isCreditCard) ...[
            const SizedBox(height: 10),
            _inputBox(
              p,
              _limitCtrl,
              'Hạn mức tín dụng (VND)',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _inputBox(
                    p,
                    _stmtCtrl,
                    'Ngày sao kê (1-31)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _inputBox(
                    p,
                    _dueCtrl,
                    'Hạn TT (1-31)',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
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
                      final lim = int.tryParse(
                        _limitCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      );
                      final stmt = int.tryParse(
                        _stmtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      );
                      final due = int.tryParse(
                        _dueCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                      );
                      widget.onSave(
                        _nameCtrl.text,
                        _labelCtrl.text,
                        bal,
                        lim != null && lim > 0 ? lim : null,
                        stmt != null && stmt >= 1 && stmt <= 31 ? stmt : null,
                        due != null && due >= 1 && due <= 31 ? due : null,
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

/// Upgraded Add Recurring Bill Sheet with dueDay, wallet link & reminder days
class AddRecurringBillSheet extends StatefulWidget {
  const AddRecurringBillSheet({
    super.key,
    required this.wallets,
    required this.onCreate,
    required this.onClose,
  });

  final List<WalletAccount> wallets;
  final void Function(
    String name,
    int amount,
    int dueDay,
    String? walletId,
    String walletBadge,
    int remindDaysBefore,
    bool autoPay,
  )
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddRecurringBillSheet> createState() => _AddRecurringBillSheetState();
}

class _AddRecurringBillSheetState extends State<AddRecurringBillSheet> {
  final _nameCtrl = TextEditingController();
  final _amtCtrl = TextEditingController();
  final _dueDayCtrl = TextEditingController(text: '5');
  String? _selectedWalletId;
  int _remindDays = 2;
  bool _autoPay = false;

  static const _quickServices = [
    ('Vé tháng xe buýt HN', 140000, 'thevebus', 0xFF059669),
    ('ChatGPT Plus', 500000, 'chatgpt', 0xFF10A37F),
    ('Spotify', 59000, 'spotify', 0xFF1DB954),
    ('Netflix', 260000, 'netflix', 0xFF141414),
    ('YouTube Premium', 79000, 'youtube', 0xFFFF0000),
    ('iCloud+ 50GB', 19000, 'icloud', 0xFF0A84FF),
    ('Internet FPT', 235000, 'fpt', 0xFFEA580C),
    ('Tiền điện EVN', 680000, 'evn', 0xFF1D4ED8),
    ('Tiền thuê nhà', 4500000, 'homeRent', 0xFF047857),
  ];

  @override
  void initState() {
    super.initState();
    _selectedWalletId = widget.wallets.firstOrNull?.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amtCtrl.dispose();
    _dueDayCtrl.dispose();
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
                  padding: const EdgeInsets.fromLTRB(7, 5, 11, 5),
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandSquircleBadge(
                        logoKey: s.$3,
                        colorValue: s.$4,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.$1,
                        style: p.textStyle(size: 12, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _inputBox(p, _nameCtrl, 'Tên dịch vụ (vd: Spotify, Netflix, iCloud+)'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _inputBox(
                  p,
                  _amtCtrl,
                  'Số tiền mỗi kỳ (VND)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _inputBox(
                  p,
                  _dueDayCtrl,
                  'Ngày (1-28)',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          if (widget.wallets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Ví thanh toán mặc định',
              style: p.textStyle(size: 12, color: p.muted),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: widget.wallets.map((w) {
                final on = _selectedWalletId == w.id;
                return GestureDetector(
                  onTap: () => setState(() => _selectedWalletId = w.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.brand : p.cardSub,
                      borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nhắc trước kỳ hạn',
                style: p.textStyle(size: 12.5, color: p.muted),
              ),
              Row(
                children: [1, 2, 3].map((d) {
                  final on = _remindDays == d;
                  return GestureDetector(
                    onTap: () => setState(() => _remindDays = d),
                    child: Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: on ? p.accentSoft : p.cardSub,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$d ngày',
                        style: p.textStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: on ? p.accent : p.muted,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tự động ghi khi đến ngày',
                        style: p.textStyle(size: 13, weight: FontWeight.w600),
                      ),
                      Text(
                        'Tự trừ ví & tạo giao dịch khi tới kỳ hạn',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: _autoPay,
                  activeTrackColor: p.accent,
                  onChanged: (v) => setState(() => _autoPay = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              final amt =
                  int.tryParse(
                    _amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              final dueDay = (int.tryParse(_dueDayCtrl.text.trim()) ?? 1)
                  .clamp(1, 28);
              if (_nameCtrl.text.trim().isEmpty || amt <= 0) return;
              final w = widget.wallets
                  .where((e) => e.id == _selectedWalletId)
                  .firstOrNull;
              widget.onCreate(
                _nameCtrl.text.trim(),
                amt,
                dueDay,
                w?.id,
                w?.name ?? 'Ví',
                _remindDays,
                _autoPay,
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

/// Add Debt / Loan Sheet (Sổ Vay / Cho mượn)
class AddDebtSheet extends StatefulWidget {
  const AddDebtSheet({
    super.key,
    required this.wallets,
    required this.onCreate,
    required this.onClose,
  });

  final List<WalletAccount> wallets;
  final void Function({
    required String personName,
    required int amount,
    required DebtDirection direction,
    String? walletId,
    required String note,
    DateTime? dueDate,
    required bool adjustWallet,
  })
  onCreate;
  final VoidCallback onClose;

  @override
  State<AddDebtSheet> createState() => _AddDebtSheetState();
}

class _AddDebtSheetState extends State<AddDebtSheet> {
  DebtDirection _direction = DebtDirection.lend;
  final _personCtrl = TextEditingController();
  final _amtCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _walletId;
  bool _adjustWallet = true;
  DateTime? _dueDate;
  bool _showPicker = false;

  @override
  void initState() {
    super.initState();
    _walletId = widget.wallets.firstOrNull?.id;
  }

  @override
  void dispose() {
    _personCtrl.dispose();
    _amtCtrl.dispose();
    _noteCtrl.dispose();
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
                'Ghi sổ vay / cho mượn',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _segChoice(
                    p,
                    'Cho mượn (Họ nợ mình)',
                    _direction == DebtDirection.lend,
                    () => setState(() => _direction = DebtDirection.lend),
                  ),
                ),
                Expanded(
                  child: _segChoice(
                    p,
                    'Đi vay (Mình nợ họ)',
                    _direction == DebtDirection.borrow,
                    () => setState(() => _direction = DebtDirection.borrow),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _inputBox(p, _personCtrl, 'Tên người (vd: Minh, Lan, Anh Hùng)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _amtCtrl,
            'Số tiền (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 10),
          _inputBox(p, _noteCtrl, 'Ghi chú (vd: Tiền ăn nhóm, Mượn đóng học)'),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              setState(() {
                _showPicker = !_showPicker;
                _dueDate ??= DateTime.now().add(const Duration(days: 14));
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ngày hẹn trả (tùy chọn)',
                    style: p.textStyle(size: 12.5, color: p.muted),
                  ),
                  Text(
                    _dueDate == null
                        ? 'Chọn ngày'
                        : '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}',
                    style: p.textStyle(
                      size: 12.5,
                      weight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showPicker)
            SizedBox(
              height: 116,
              child: CupertinoTheme(
                data: CupertinoThemeData(
                  brightness: p.isDark ? Brightness.dark : Brightness.light,
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime:
                      _dueDate ?? DateTime.now().add(const Duration(days: 14)),
                  onDateTimeChanged: (dt) => setState(() => _dueDate = dt),
                ),
              ),
            ),
          if (widget.wallets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _direction == DebtDirection.lend
                      ? 'Trừ ngay từ ví'
                      : 'Cộng ngay vào ví',
                  style: p.textStyle(size: 13, weight: FontWeight.w600),
                ),
                CupertinoSwitch(
                  value: _adjustWallet,
                  activeTrackColor: p.accent,
                  onChanged: (v) => setState(() => _adjustWallet = v),
                ),
              ],
            ),
            if (_adjustWallet) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: widget.wallets.map((w) {
                  final on = _walletId == w.id;
                  return GestureDetector(
                    onTap: () => setState(() => _walletId = w.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: on ? p.brand : p.cardSub,
                        borderRadius: BorderRadius.circular(12),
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
          ],
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              final person = _personCtrl.text.trim();
              final amt =
                  int.tryParse(
                    _amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (person.isEmpty || amt <= 0) return;
              widget.onCreate(
                personName: person,
                amount: amt,
                direction: _direction,
                walletId: _adjustWallet ? _walletId : null,
                note: _noteCtrl.text.trim(),
                dueDate: _dueDate,
                adjustWallet: _adjustWallet,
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
                  'Lưu khoản ghi nợ',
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

/// Debt Detail & Partial Payment / 1-Tap Settle Sheet
class DebtDetailSheet extends StatefulWidget {
  const DebtDetailSheet({
    super.key,
    required this.debt,
    required this.wallets,
    required this.onPayPartial,
    required this.onSettle,
    required this.onDelete,
    required this.onClose,
  });

  final DebtRecord debt;
  final List<WalletAccount> wallets;
  final void Function(int amount, String? walletId, bool adjustWallet)
  onPayPartial;
  final void Function(String? walletId, bool adjustWallet) onSettle;
  final VoidCallback onDelete;
  final VoidCallback onClose;

  @override
  State<DebtDetailSheet> createState() => _DebtDetailSheetState();
}

class _DebtDetailSheetState extends State<DebtDetailSheet> {
  final _payCtrl = TextEditingController();
  String? _walletId;
  bool _adjustWallet = true;

  @override
  void initState() {
    super.initState();
    _walletId = widget.debt.walletId ?? widget.wallets.firstOrNull?.id;
  }

  @override
  void dispose() {
    _payCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final d = widget.debt;
    final isLend = d.direction == DebtDirection.lend;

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
                      isLend ? 'Người khác nợ bạn' : 'Bạn đang nợ',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    Text(
                      d.personName,
                      style: p.textStyle(size: 20, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Còn lại',
                      style: p.textStyle(size: 12, color: p.muted),
                    ),
                    Text(
                      '${VnFormat.vnd(d.remainingAmount)} ₫',
                      style: p.textStyle(
                        size: 18,
                        weight: FontWeight.w700,
                        color: isLend ? p.pos : p.neg,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Đã thanh toán ${VnFormat.vnd(d.paidAmount)} / ${VnFormat.vnd(d.amount)} ₫'
                  '${d.note.isNotEmpty ? ' · ${d.note}' : ''}',
                  style: p.textStyle(size: 12, color: p.muted, tabular: true),
                ),
              ],
            ),
          ),
          if (!d.isSettled) ...[
            if (widget.wallets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isLend ? 'Cộng tiền thu hồi vào ví' : 'Trừ tiền trả nợ từ ví',
                    style: p.textStyle(size: 13, weight: FontWeight.w600),
                  ),
                  CupertinoSwitch(
                    value: _adjustWallet,
                    activeTrackColor: p.accent,
                    onChanged: (v) => setState(() => _adjustWallet = v),
                  ),
                ],
              ),
              if (_adjustWallet) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: widget.wallets.map((w) {
                    final on = _walletId == w.id;
                    return GestureDetector(
                      onTap: () => setState(() => _walletId = w.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: on ? p.brand : p.cardSub,
                          borderRadius: BorderRadius.circular(12),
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
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _inputBox(
                    p,
                    _payCtrl,
                    'Trả một phần (VND)',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    final amt =
                        int.tryParse(
                          _payCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                        ) ??
                        0;
                    if (amt <= 0) return;
                    widget.onPayPartial(amt, _walletId, _adjustWallet);
                    widget.onClose();
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        'Ghi nhận',
                        style: p.textStyle(size: 13, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                widget.onSettle(_walletId, _adjustWallet);
                widget.onClose();
              },
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: p.pos,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Center(
                  child: Text(
                    'Tất toán toàn bộ (${VnFormat.shortVnd(d.remainingAmount)})',
                    style: p.textStyle(
                      size: 14,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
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
                  'Xóa khoản này',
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

/// Multi-Condition Advanced Filter Sheet (date range, amount range, types, wallets, categories)
class AdvancedFilterSheet extends StatefulWidget {
  const AdvancedFilterSheet({
    super.key,
    required this.viewModel,
    required this.onClose,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;

  @override
  State<AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends State<AdvancedFilterSheet> {
  late Set<TransactionType> _types;
  late Set<String> _walletIds;
  late Set<String> _categoryKeys;
  late final TextEditingController _minCtrl;
  late final TextEditingController _maxCtrl;
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final f = widget.viewModel.transactionFilter;
    _types = Set<TransactionType>.from(f.types);
    _walletIds = Set<String>.from(f.walletIds);
    _categoryKeys = Set<String>.from(f.categoryKeys);
    _minCtrl = TextEditingController(text: f.minAmount?.toString() ?? '');
    _maxCtrl = TextEditingController(text: f.maxAmount?.toString() ?? '');
    _startDate = f.startDate;
    _endDate = f.endDate;
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  void _applyDatePreset(int? daysBack) {
    final now = DateTime.now();
    setState(() {
      if (daysBack == null) {
        _startDate = null;
        _endDate = null;
      } else {
        _endDate = now;
        _startDate = now.subtract(Duration(days: daysBack));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final cats = vm.allCategories;

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bộ lọc nâng cao',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _types.clear();
                        _walletIds.clear();
                        _categoryKeys.clear();
                        _minCtrl.clear();
                        _maxCtrl.clear();
                        _startDate = null;
                        _endDate = null;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(
                        'Đặt lại',
                        style: p.textStyle(
                          size: 13,
                          weight: FontWeight.w600,
                          color: p.accent,
                        ),
                      ),
                    ),
                  ),
                  _closeCircle(p, widget.onClose),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text('Loại giao dịch', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final item in [
                (TransactionType.expense, 'Chi tiêu'),
                (TransactionType.income, 'Thu nhập'),
                (TransactionType.transfer, 'Chuyển ví'),
              ])
                _multiChip(
                  p,
                  item.$2,
                  _types.contains(item.$1),
                  () => setState(() {
                    if (!_types.remove(item.$1)) _types.add(item.$1);
                  }),
                ),
            ],
          ),

          const SizedBox(height: 12),
          Text('Khoảng thời gian', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _multiChip(
                p,
                'Tháng đang xem',
                _startDate == null && _endDate == null,
                () => _applyDatePreset(null),
              ),
              _multiChip(
                p,
                '7 ngày qua',
                _startDate != null &&
                    DateTime.now().difference(_startDate!).inDays <= 8,
                () => _applyDatePreset(7),
              ),
              _multiChip(
                p,
                '30 ngày qua',
                _startDate != null &&
                    DateTime.now().difference(_startDate!).inDays >= 28 &&
                    DateTime.now().difference(_startDate!).inDays <= 32,
                () => _applyDatePreset(30),
              ),
              _multiChip(
                p,
                '90 ngày qua',
                _startDate != null &&
                    DateTime.now().difference(_startDate!).inDays >= 85,
                () => _applyDatePreset(90),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Text('Khoảng số tiền (VND)', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: _inputBox(
                  p,
                  _minCtrl,
                  'Từ (vd: 500000)',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _inputBox(
                  p,
                  _maxCtrl,
                  'Đến (tùy chọn)',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),

          if (vm.wallets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Ví / Thẻ', style: p.textStyle(size: 12, color: p.muted)),
            const SizedBox(height: 7),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: vm.wallets.map((w) {
                final on = _walletIds.contains(w.id);
                return _multiChip(
                  p,
                  w.name,
                  on,
                  () => setState(() {
                    if (!_walletIds.remove(w.id)) _walletIds.add(w.id);
                  }),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 12),
          Text('Danh mục', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: cats.map((c) {
              final on = _categoryKeys.contains(c.key);
              return _multiChip(
                p,
                c.name,
                on,
                () => setState(() {
                  if (!_categoryKeys.remove(c.key)) _categoryKeys.add(c.key);
                }),
              );
            }).toList(),
          ),

          const SizedBox(height: 18),
          GestureDetector(
            onTap: () {
              final minV = int.tryParse(
                _minCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              final maxV = int.tryParse(
                _maxCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
              );
              vm.setTransactionFilter(
                TransactionFilter(
                  types: _types,
                  walletIds: _walletIds,
                  categoryKeys: _categoryKeys,
                  minAmount: minV != null && minV > 0 ? minV : null,
                  maxAmount: maxV != null && maxV > 0 ? maxV : null,
                  startDate: _startDate,
                  endDate: _endDate,
                ),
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
                  'Áp dụng bộ lọc',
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

  Widget _multiChip(
    KovaPalette p,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.brand : p.cardSub,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: p.textStyle(
            size: 12,
            weight: FontWeight.w600,
            color: selected ? p.brandFg : p.text,
          ),
        ),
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
                  child: Icon(
                    CupertinoIcons.chevron_left,
                    size: 16,
                    color: p.text,
                  ),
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
                  child: Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: p.text,
                  ),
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
              final on =
                  _year == widget.selectedYear && m == widget.selectedMonth;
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

Widget _segChoice(
  KovaPalette p,
  String label,
  bool selected,
  VoidCallback onTap,
) {
  return GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: selected ? p.card : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Center(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: p.textStyle(
            size: 12,
            weight: FontWeight.w600,
            color: selected ? p.text : p.muted,
          ),
        ),
      ),
    ),
  );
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
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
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

/// 1-Tap Quick Template Creator Sheet (Cà phê 35k, Cơm trưa 45k, Đổ xăng 70k...)
class CreateQuickTemplateSheet extends StatefulWidget {
  const CreateQuickTemplateSheet({
    super.key,
    required this.viewModel,
    required this.onClose,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;

  @override
  State<CreateQuickTemplateSheet> createState() =>
      _CreateQuickTemplateSheetState();
}

class _CreateQuickTemplateSheetState extends State<CreateQuickTemplateSheet> {
  final _titleCtrl = TextEditingController();
  final _amtCtrl = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String _categoryKey = CategoryId.food.name;
  String? _walletId;

  static const _presets = [
    ('Vé xe buýt', 7000, CategoryId.transport, 'bus_ticket', 0xFF10B981),
    ('VinBus', 8000, CategoryId.transport, 'vinbus', 0xFF059669),
    ('Hà Nội Metro', 12000, CategoryId.transport, 'hanoimetro', 0xFF2563EB),
    ('Gửi xe', 5000, CategoryId.transport, 'parking', 0xFF007AFF),
    ('Highlands', 55000, CategoryId.food, 'highlands', 0xFFB22830),
    ('Đổ xăng Petrolimex', 80000, CategoryId.transport, 'petrolimex', 0xFFEA580C),
    ('Cà phê sáng', 35000, CategoryId.food, 'coffee_daily', 0xFF92400E),
    ('Cơm trưa', 45000, CategoryId.food, 'food', 0xFFF59E0B),
  ];

  @override
  void initState() {
    super.initState();
    _walletId = widget.viewModel.wallets.firstOrNull?.id;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final cats = _type == TransactionType.income
        ? vm.incomeCategories
        : vm.expenseCategories;
    if (!cats.any((c) => c.key == _categoryKey) && cats.isNotEmpty) {
      _categoryKey = cats.first.key;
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
                'Tạo mẫu ghi nhanh 1 chạm',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Chọn nhanh gợi ý hoặc tự điền:',
            style: p.textStyle(size: 12, color: p.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _presets.map((pr) {
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _type = TransactionType.expense;
                    _titleCtrl.text = pr.$1;
                    _amtCtrl.text = '${pr.$2}';
                    _categoryKey = pr.$3.name;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(7, 5, 11, 5),
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BrandSquircleBadge(
                        logoKey: pr.$4,
                        colorValue: pr.$5,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${pr.$1} · ${VnFormat.shortVnd(pr.$2)}',
                        style: p.textStyle(size: 12, weight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _segChoice(
                    p,
                    'Chi tiêu',
                    _type == TransactionType.expense,
                    () => setState(() {
                      _type = TransactionType.expense;
                      _categoryKey = CategoryId.food.name;
                    }),
                  ),
                ),
                Expanded(
                  child: _segChoice(
                    p,
                    'Thu nhập',
                    _type == TransactionType.income,
                    () => setState(() {
                      _type = TransactionType.income;
                      _categoryKey = CategoryId.income.name;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _inputBox(p, _titleCtrl, 'Tên khoản (vd: Cà phê sáng)'),
          const SizedBox(height: 10),
          _inputBox(
            p,
            _amtCtrl,
            'Số tiền (VND, vd: 35000)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          Text('Danh mục', style: p.textStyle(size: 12, color: p.muted)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: cats.take(10).map((c) {
              final on = _categoryKey == c.key;
              return GestureDetector(
                onTap: () => setState(() => _categoryKey = c.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: on ? p.brand : p.cardSub,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    c.name,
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
          if (vm.wallets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Ví mặc định', style: p.textStyle(size: 12, color: p.muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: vm.wallets.map((w) {
                final on = _walletId == w.id;
                return GestureDetector(
                  onTap: () => setState(() => _walletId = w.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: on ? p.brand : p.cardSub,
                      borderRadius: BorderRadius.circular(12),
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
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () async {
              final amt =
                  int.tryParse(
                    _amtCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                  ) ??
                  0;
              if (_titleCtrl.text.trim().isEmpty || amt <= 0) {
                vm.showToast('Hãy nhập tên mẫu và số tiền hợp lệ');
                return;
              }
              final desc = vm.categoryDescriptorForKey(_categoryKey);
              final catId =
                  desc.builtIn ??
                  (_type == TransactionType.income
                      ? CategoryId.income
                      : CategoryId.other);
              await vm.addQuickTemplate(
                title: _titleCtrl.text.trim(),
                amount: amt,
                type: _type,
                categoryId: catId,
                customCategoryId: desc.isCustom ? desc.key : null,
                walletId: _walletId,
              );
              if (mounted) widget.onClose();
            },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: p.brand,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  'Ghim mẫu 1 chạm',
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

/// Real-Balance Wallet Reconciliation Sheet
class ReconcileWalletSheet extends StatefulWidget {
  const ReconcileWalletSheet({
    super.key,
    required this.wallet,
    required this.onReconcile,
    required this.onClose,
  });

  final WalletAccount wallet;
  final void Function(int actualBalance, bool createAdjustmentTx) onReconcile;
  final VoidCallback onClose;

  @override
  State<ReconcileWalletSheet> createState() => _ReconcileWalletSheetState();
}

class _ReconcileWalletSheetState extends State<ReconcileWalletSheet> {
  late final TextEditingController _actualCtrl;
  bool _createAdjustmentTx = true;

  @override
  void initState() {
    super.initState();
    _actualCtrl = TextEditingController(
      text: widget.wallet.isCreditCard
          ? '${widget.wallet.creditDebt}'
          : '${widget.wallet.balance}',
    );
  }

  @override
  void dispose() {
    _actualCtrl.dispose();
    super.dispose();
  }

  int _parseActual() {
    final raw = _actualCtrl.text.replaceAll(RegExp(r'[^0-9-]'), '');
    final v = int.tryParse(raw) ?? widget.wallet.balance;
    return widget.wallet.isCreditCard ? -v.abs() : v;
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final w = widget.wallet;
    final actual = _parseActual();
    final diff = actual - w.balance;

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Đối soát số dư · ${w.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: p.textStyle(size: 18, weight: FontWeight.w700),
                ),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  w.isCreditCard ? 'Dư nợ trên Kova' : 'Số dư trên Kova',
                  style: p.textStyle(size: 12.5, color: p.muted),
                ),
                Text(
                  '${VnFormat.vnd(w.isCreditCard ? w.creditDebt : w.balance)} ₫',
                  style: p.textStyle(
                    size: 15,
                    weight: FontWeight.w700,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            w.isCreditCard
                ? 'Nhập dư nợ thực tế ngân hàng đang báo (VND)'
                : 'Nhập số dư thực tế trong ví / app ngân hàng (VND)',
            style: p.textStyle(size: 12, color: p.muted),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: _actualCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              onChanged: (_) => setState(() {}),
              style: p.textStyle(
                size: 17,
                weight: FontWeight.w700,
                tabular: true,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: '0',
                suffixText: '₫',
                hintStyle: p.textStyle(size: 17, color: p.muted),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: diff == 0
                  ? p.posSoft
                  : (diff > 0 ? p.posSoft : p.negSoft),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  diff == 0
                      ? 'Đã khớp hoàn toàn'
                      : (diff > 0 ? 'Chênh lệch tăng' : 'Chênh lệch thiếu'),
                  style: p.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: diff >= 0 ? p.pos : p.neg,
                  ),
                ),
                Text(
                  diff == 0
                      ? '0 ₫'
                      : '${diff > 0 ? '+' : '−'}${VnFormat.vnd(diff.abs())} ₫',
                  style: p.textStyle(
                    size: 14,
                    weight: FontWeight.w700,
                    color: diff >= 0 ? p.pos : p.neg,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tạo giao dịch "Điều chỉnh số dư"',
                        style: p.textStyle(size: 13, weight: FontWeight.w600),
                      ),
                      Text(
                        'Giúp lịch sử dòng tiền khớp từng đồng',
                        style: p.textStyle(size: 11.5, color: p.muted),
                      ),
                    ],
                  ),
                ),
                CupertinoSwitch(
                  value: _createAdjustmentTx,
                  activeTrackColor: p.accent,
                  onChanged: (v) => setState(() => _createAdjustmentTx = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onReconcile(actual, _createAdjustmentTx);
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
                  'Cập nhật số dư thực tế',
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

/// Multi-Line / Batch Bank SMS Import Sheet
class BatchSmsImportSheet extends StatefulWidget {
  const BatchSmsImportSheet({
    super.key,
    required this.viewModel,
    required this.onClose,
    this.initialRawText,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;
  final String? initialRawText;

  @override
  State<BatchSmsImportSheet> createState() => _BatchSmsImportSheetState();
}

class _BatchSmsImportSheetState extends State<BatchSmsImportSheet> {
  final _rawCtrl = TextEditingController();
  List<DetectedBankSms> _parsed = const [];
  final Set<int> _selectedIndices = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialRawText != null &&
        widget.initialRawText!.trim().isNotEmpty) {
      _rawCtrl.text = widget.initialRawText!;
      _parseNow(widget.initialRawText!);
    }
  }

  @override
  void dispose() {
    _rawCtrl.dispose();
    super.dispose();
  }

  void _parseNow(String raw) {
    final items = widget.viewModel.bankSmsParser.parseMultiple(
      raw,
      availableWallets: widget.viewModel.wallets,
    );
    setState(() {
      _parsed = items;
      _selectedIndices
        ..clear()
        ..addAll(List.generate(items.length, (i) => i));
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final selectedCount = _selectedIndices.length;

    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nhập nhiều tin nhắn ngân hàng',
                style: p.textStyle(size: 18, weight: FontWeight.w700),
              ),
              _closeCircle(p, widget.onClose),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Dán nhiều tin nhắn biến động số dư (VCB, MB, Techcombank, ACB, MoMo...) mỗi dòng 1 tin — Kova tự tách và ghi hàng loạt 100% offline.',
            style: p.textStyle(size: 12, color: p.muted, height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.cardSub,
              borderRadius: BorderRadius.circular(18),
            ),
            child: TextField(
              controller: _rawCtrl,
              maxLines: 5,
              minLines: 3,
              onChanged: _parseNow,
              style: p.textStyle(size: 12.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText:
                    'VD:\nSD TK VCB -55,000 VND. ND: Highlands Coffee\nMB Bank -120,000 VND tai GrabCar...',
                hintStyle: p.textStyle(size: 12, color: p.muted),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: () async {
                HapticFeedback.selectionClick();
                final clip = await Clipboard.getData(Clipboard.kTextPlain);
                final t = clip?.text ?? '';
                if (t.trim().isEmpty) {
                  vm.showToast('Clipboard đang trống');
                  return;
                }
                _rawCtrl.text = t;
                _parseNow(t);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Dán từ Clipboard',
                  style: p.textStyle(
                    size: 12,
                    weight: FontWeight.w700,
                    color: p.accent,
                  ),
                ),
              ),
            ),
          ),
          if (_parsed.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Phát hiện ${_parsed.length} giao dịch:',
              style: p.textStyle(size: 12.5, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < _parsed.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 14,
                        endIndent: 14,
                        color: p.muted.withValues(alpha: 0.14),
                      ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() {
                          if (!_selectedIndices.remove(i)) {
                            _selectedIndices.add(i);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _selectedIndices.contains(i)
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.circle,
                              size: 20,
                              color: _selectedIndices.contains(i)
                                  ? p.accent
                                  : p.muted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _parsed[i].title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.textStyle(
                                      size: 13.5,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${_parsed[i].bankName} · ${_parsed[i].categoryId.displayName}',
                                    style: p.textStyle(
                                      size: 11.5,
                                      color: p.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${_parsed[i].type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(_parsed[i].amount)} ₫',
                              style: p.textStyle(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color: _parsed[i].type == TransactionType.income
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
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          GestureDetector(
            onTap: selectedCount == 0
                ? null
                : () async {
                    HapticFeedback.mediumImpact();
                    final chosen = [
                      for (var i = 0; i < _parsed.length; i++)
                        if (_selectedIndices.contains(i)) _parsed[i],
                    ];
                    await vm.logBatchBankSms(chosen);
                    if (mounted) widget.onClose();
                  },
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: p.brand.withValues(alpha: selectedCount > 0 ? 1.0 : 0.4),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Center(
                child: Text(
                  selectedCount > 0
                      ? 'Ghi tất cả ($selectedCount giao dịch)'
                      : 'Dán tin nhắn để tự tách',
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

/// Category / Day Transaction Drill-Down Sheet (tapped directly from Stats charts!)
class CategoryDrilldownSheet extends StatelessWidget {
  const CategoryDrilldownSheet({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.transactions,
    required this.viewModel,
    required this.onSelectTransaction,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final List<FinanceTransaction> transactions;
  final KovaViewModel viewModel;
  final ValueChanged<FinanceTransaction> onSelectTransaction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final total = transactions.fold<int>(0, (s, t) => s + t.amount);
    return _BaseBottomSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: p.textStyle(size: 18, weight: FontWeight.w700),
                    ),
                    Text(
                      '$subtitle · ${transactions.length} giao dịch · ${VnFormat.vnd(total)} ₫',
                      style: p.textStyle(
                        size: 12,
                        color: p.muted,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              _closeCircle(p, onClose),
            ],
          ),
          const SizedBox(height: 14),
          if (transactions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Không có giao dịch nào.',
                  style: p.textStyle(size: 13, color: p.muted),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: p.cardSub,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < transactions.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 62,
                        endIndent: 14,
                        color: p.muted.withValues(alpha: 0.12),
                      ),
                    InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onSelectTransaction(transactions[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            BrandSquircleBadge(
                              logoKey: transactions[i].brandLogo,
                              colorValue: transactions[i].brandColorValue,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transactions[i].title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.textStyle(
                                      size: 14,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${viewModel.walletById(transactions[i].walletId)?.name ?? 'Ví'} · ${transactions[i].dayLabel} ${transactions[i].timeLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: p.textStyle(
                                      size: 11.5,
                                      color: p.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '${transactions[i].type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(transactions[i].amount)} ₫',
                              style: p.textStyle(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color:
                                    transactions[i].type ==
                                        TransactionType.income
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
                ],
              ),
            ),
        ],
      ),
    );
  }
}
