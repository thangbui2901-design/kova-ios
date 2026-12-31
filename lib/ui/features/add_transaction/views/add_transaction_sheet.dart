import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';

enum _AddPickerTray { none, category, wallet }

/// Ultra-clean Apple Cash / Revolut style Quick Add Sheet:
/// - Interactive drag-to-dismiss handle driving background stage un-scale
/// - Collapsible offline Vietnamese smart-input bar
/// - Giant tabular amount focus area + inline '+' math
/// - ONE unified iOS Grouped Inset Card (Category | Wallet + expandable tray + Note)
/// - ONE unified 4-column quick-amount accessory strip (+50k..+500k)
/// - Open borderless 3-column keypad + animated green checkmark save morph
class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.viewModel,
    required this.initialType,
    required this.initialWalletId,
    required this.focusSmartOnOpen,
    required this.onDragProgress,
    required this.onDismissed,
  });

  final KovaViewModel viewModel;
  final TransactionType initialType;
  final String initialWalletId;
  final bool focusSmartOnOpen;
  final ValueChanged<double> onDragProgress;
  final VoidCallback onDismissed;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  late TransactionType _type;
  late CategoryId _category;
  late String _walletId;
  late bool _smartOpen;

  _AddPickerTray _tray = _AddPickerTray.none;
  String _expr = '';
  bool _savedMorph = false;
  double _dragOffsetY = 0;
  int _amtPopTick = 0;

  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _smartCtrl = TextEditingController();
  final FocusNode _smartFocus = FocusNode();

  static const _expenseCats = [
    CategoryId.food,
    CategoryId.transport,
    CategoryId.shopping,
    CategoryId.bills,
    CategoryId.fun,
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _category = _type == TransactionType.income
        ? CategoryId.income
        : CategoryId.food;
    _walletId = widget.initialWalletId;
    _smartOpen = widget.focusSmartOnOpen;
    if (_smartOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _smartFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _smartCtrl.dispose();
    _smartFocus.dispose();
    super.dispose();
  }

  int get _currentAmount => widget.viewModel.parser.evaluateExpression(_expr);

  void _onSmartChanged(String raw) {
    final parsed = widget.viewModel.parser.parse(raw);
    setState(() {
      if (parsed.amount > 0) {
        _expr = '${parsed.amount}';
        _amtPopTick++;
      }
      _type = parsed.type;
      _category = parsed.categoryId;
      if (parsed.walletId != null &&
          widget.viewModel.walletById(parsed.walletId!) != null) {
        _walletId = parsed.walletId!;
      }
      if (parsed.note.isNotEmpty) {
        _noteCtrl.text = parsed.note;
      }
    });
  }

  void _tapKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == 'back') {
        if (_expr.isNotEmpty) {
          _expr = _expr.substring(0, _expr.length - 1);
        }
      } else if (key == '+') {
        if (_expr.isNotEmpty && !_expr.endsWith('+')) {
          _expr = '$_expr+';
        }
      } else {
        final parts = _expr.split('+');
        final last = parts.last;
        if (last.length < 10) {
          parts[parts.length - 1] = (last == '0' ? '' : last) + key;
          _expr = parts.join('+');
          _amtPopTick++;
        }
      }
    });
  }

  void _addDelta(int delta) {
    HapticFeedback.lightImpact();
    setState(() {
      _expr = '${_currentAmount + delta}';
      _amtPopTick++;
    });
  }

  Future<void> _save() async {
    if (_savedMorph) return;
    final amount = _currentAmount;
    if (amount <= 0) {
      widget.viewModel.showToast('Hãy nhập số tiền');
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _savedMorph = true);

    await widget.viewModel.addTransaction(
      amount: amount,
      type: _type,
      categoryId: _category,
      walletId: _walletId,
      title: _noteCtrl.text,
    );

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final isExp = _type == TransactionType.expense;
    final availableCats = isExp ? _expenseCats : const [CategoryId.income];
    if (!availableCats.contains(_category)) {
      _category = availableCats.first;
    }
    final curWallet =
        vm.walletById(_walletId) ??
        (vm.wallets.isNotEmpty ? vm.wallets.first : null);
    final amount = _currentAmount;
    final formulaText = _expr.contains('+')
        ? _expr
              .split('+')
              .map((s) => s.isEmpty ? '' : VnFormat.vnd(int.tryParse(s) ?? 0))
              .join(' + ')
        : '';

    return Transform.translate(
      offset: Offset(0, _dragOffsetY),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Interactive Drag-to-Dismiss Handle
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (d) {
                    setState(() {
                      _dragOffsetY = (_dragOffsetY + d.delta.dy).clamp(
                        0.0,
                        420.0,
                      );
                    });
                    widget.onDragProgress((_dragOffsetY / 260.0).clamp(0.0, 1.0));
                  },
                  onVerticalDragEnd: (d) {
                    if (_dragOffsetY > 95 ||
                        (d.primaryVelocity ?? 0) > 650) {
                      widget.onDismissed();
                    } else {
                      setState(() => _dragOffsetY = 0);
                      widget.onDragProgress(0);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: p.text.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),

                // 1. Compact 3-part Header: Close | Chi tiêu/Thu nhập | Smart ⚡
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: widget.onDismissed,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.cardSub,
                        ),
                        child: Icon(
                          CupertinoIcons.xmark,
                          size: 15,
                          color: p.muted,
                        ),
                      ),
                    ),

                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: p.cardSub,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _typePill(p, 'Chi tiêu', TransactionType.expense),
                          _typePill(p, 'Thu nhập', TransactionType.income),
                        ],
                      ),
                    ),

                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _smartOpen = !_smartOpen);
                        if (_smartOpen) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _smartFocus.requestFocus();
                          });
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _smartOpen ? p.accentSoft : p.cardSub,
                        ),
                        child: Icon(
                          CupertinoIcons.bolt_fill,
                          size: 16,
                          color: _smartOpen ? p.accent : p.muted,
                        ),
                      ),
                    ),
                  ],
                ),

                // Collapsible Vietnamese Smart Input Bar
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 200),
                  crossFadeState: _smartOpen
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: Container(
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.cardSub,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.bolt_fill,
                          size: 15,
                          color: p.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _smartCtrl,
                            focusNode: _smartFocus,
                            onChanged: _onSmartChanged,
                            style: p.textStyle(size: 13),
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: 'Gõ nhanh: phở bò 55k momo...',
                              hintStyle: p.textStyle(size: 13, color: p.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  secondChild: const SizedBox.shrink(),
                ),

                // 2. Hero Amount Focus Area with Micro-Pop
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 18),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 16,
                        child: Text(
                          formulaText,
                          style: p.textStyle(
                            size: 12,
                            color: p.muted,
                            tabular: true,
                          ),
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        key: ValueKey(_amtPopTick),
                        tween: Tween(begin: 1.045, end: 1.0),
                        duration: const Duration(milliseconds: 170),
                        curve: Curves.easeOutCubic,
                        builder: (context, sc, child) =>
                            Transform.scale(scale: sc, child: child),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: VnFormat.vnd(amount),
                                style: p.textStyle(
                                  size: 46,
                                  weight: FontWeight.w700,
                                  letterSpacing: -1.4,
                                  height: 1.05,
                                  tabular: true,
                                ),
                              ),
                              TextSpan(
                                text: ' ₫',
                                style: p.textStyle(
                                  size: 24,
                                  weight: FontWeight.w500,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. ONE Unified iOS Grouped Inset Card (Category | Wallet + Tray + Note)
                Container(
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _tray = _tray == _AddPickerTray.category
                                        ? _AddPickerTray.none
                                        : _AddPickerTray.category;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Danh mục',
                                        style: p.textStyle(
                                          size: 11.5,
                                          color: p.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            width: 9,
                                            height: 9,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(_category.colorValue),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              _category.displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: p.textStyle(
                                                size: 13.5,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            CupertinoIcons.chevron_down,
                                            size: 13,
                                            color: p.muted,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              thickness: 1,
                              color: p.muted.withValues(alpha: 0.14),
                            ),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _tray = _tray == _AddPickerTray.wallet
                                        ? _AddPickerTray.none
                                        : _AddPickerTray.wallet;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Từ ví',
                                        style: p.textStyle(
                                          size: 11.5,
                                          color: p.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            width: 9,
                                            height: 9,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: Color(
                                                curWallet?.colorValue ??
                                                    0xFF059669,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              curWallet?.name ?? 'Ví',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: p.textStyle(
                                                size: 13.5,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            CupertinoIcons.chevron_down,
                                            size: 13,
                                            color: p.muted,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Nested Expandable Picker Tray
                      if (_tray != _AddPickerTray.none) ...[
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: p.muted.withValues(alpha: 0.14),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _tray == _AddPickerTray.category
                                ? availableCats.map((c) {
                                    final on = _category == c;
                                    return _trayChip(
                                      p: p,
                                      label: c.displayName,
                                      dotColor: Color(c.colorValue),
                                      selected: on,
                                      onTap: () => setState(() {
                                        _category = c;
                                        _tray = _AddPickerTray.none;
                                      }),
                                    );
                                  }).toList()
                                : vm.wallets.map((w) {
                                    final on = _walletId == w.id;
                                    return _trayChip(
                                      p: p,
                                      label: w.name,
                                      dotColor: Color(w.colorValue),
                                      selected: on,
                                      onTap: () => setState(() {
                                        _walletId = w.id;
                                        _tray = _AddPickerTray.none;
                                      }),
                                    );
                                  }).toList(),
                          ),
                        ),
                      ],

                      Divider(
                        height: 1,
                        thickness: 1,
                        color: p.muted.withValues(alpha: 0.14),
                      ),

                      // Integrated Note Row
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              CupertinoIcons.pencil,
                              size: 16,
                              color: p.muted.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _noteCtrl,
                                style: p.textStyle(size: 13),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  hintText: 'Thêm ghi chú (vd: Cà phê sáng)...',
                                  hintStyle: p.textStyle(
                                    size: 13,
                                    color: p.muted,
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

                const SizedBox(height: 10),

                // 4. ONE Unified 4-Column Quick-Amount Accessory Strip
                Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.cardSub,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      for (final (i, item) in [
                        ('+50k', 50000),
                        ('+100k', 100000),
                        ('+200k', 200000),
                        ('+500k', 500000),
                      ].indexed) ...[
                        if (i > 0)
                          VerticalDivider(
                            width: 1,
                            thickness: 1,
                            indent: 8,
                            endIndent: 8,
                            color: p.muted.withValues(alpha: 0.16),
                          ),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _addDelta(item.$2),
                            child: Center(
                              child: Text(
                                item.$1,
                                style: p.textStyle(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: p.muted,
                                  tabular: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 5. Open Borderless 3-Column Apple Cash Keypad
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: 2.25,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 6,
                  children: [
                    for (final k in [
                      '1',
                      '2',
                      '3',
                      '4',
                      '5',
                      '6',
                      '7',
                      '8',
                      '9',
                      '000',
                      '0',
                      'back',
                    ])
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _tapKey(k),
                        child: Center(
                          child: k == 'back'
                              ? Icon(
                                  CupertinoIcons.delete_left,
                                  size: 21,
                                  color: p.muted,
                                )
                              : Text(
                                  k,
                                  style: p.textStyle(
                                    size: k == '000' ? 16 : 24,
                                    weight: k == '000'
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: k == '000' ? p.muted : p.text,
                                    tabular: true,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 10),

                // 6. Bottom '+' Math Circle + Live Amount CTA Morphing to Green Checkmark
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _tapKey('+'),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.cardSub,
                        ),
                        child: Center(
                          child: Text(
                            '+',
                            style: p.textStyle(
                              size: 22,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: _save,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 48,
                          decoration: BoxDecoration(
                            color: _savedMorph
                                ? p.pos
                                : p.brand.withValues(
                                    alpha: amount > 0 ? 1.0 : 0.45,
                                  ),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: p.elevBtn,
                          ),
                          child: Center(
                            child: _savedMorph
                                ? const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        CupertinoIcons.checkmark_alt,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Đã lưu',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  )
                                : Text(
                                    amount > 0
                                        ? 'Lưu · ${VnFormat.vnd(amount)} ₫'
                                        : 'Lưu giao dịch',
                                    style: p.textStyle(
                                      size: 14.5,
                                      weight: FontWeight.w600,
                                      color: p.brandFg,
                                      tabular: true,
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
        ),
      ),
    );
  }

  Widget _typePill(KovaPalette p, String label, TransactionType target) {
    final on = _type == target;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _type = target;
          _tray = _AddPickerTray.none;
          _category = target == TransactionType.income
              ? CategoryId.income
              : CategoryId.food;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: on ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: p.textStyle(
            size: 12.5,
            weight: FontWeight.w600,
            color: on ? p.text : p.muted,
          ),
        ),
      ),
    );
  }

  Widget _trayChip({
    required KovaPalette p,
    required String label,
    required Color dotColor,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected ? p.elevBtn : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: p.textStyle(
                size: 12.5,
                weight: FontWeight.w600,
                color: selected ? p.text : p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
