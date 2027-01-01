import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/use_cases/vietnamese_quick_parser.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_bank_card_artwork.dart';
import 'voice_receipt_sheets.dart';

enum _AddPickerTray { none, category, wallet, date }

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({
    super.key,
    required this.viewModel,
    required this.initialType,
    required this.initialWalletId,
    required this.focusSmartOnOpen,
    required this.onRequestAddWallet,
    required this.onRequestCreateCategory,
    required this.onDismissed,
    this.onOpenBatchSms,
    this.initialAmount,
    this.initialTitle,
    this.initialCategoryKey,
    this.initialDate,
    this.initialReceiptPath,
    this.openVoiceOnStart = false,
  });

  final KovaViewModel viewModel;
  final TransactionType initialType;
  final String initialWalletId;
  final bool focusSmartOnOpen;
  final VoidCallback onRequestAddWallet;
  final VoidCallback onRequestCreateCategory;
  final VoidCallback onDismissed;
  final ValueChanged<String?>? onOpenBatchSms;
  final int? initialAmount;
  final String? initialTitle;
  final String? initialCategoryKey;
  final DateTime? initialDate;
  final String? initialReceiptPath;
  final bool openVoiceOnStart;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;
  late TransactionType _type;
  late String _categoryKey;
  late String _walletId;
  late bool _smartOpen;
  late DateTime _selectedDate;
  String? _receiptPath;
  bool _scanningReceipt = false;

  _AddPickerTray _tray = _AddPickerTray.none;
  String _expr = '';
  bool _savedMorph = false;
  double _dragOffsetY = 0;
  int _amtPopTick = 0;

  final TextEditingController _noteCtrl = TextEditingController();
  final TextEditingController _smartCtrl = TextEditingController();
  final FocusNode _smartFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
    _type = widget.initialType == TransactionType.income
        ? TransactionType.income
        : TransactionType.expense;
    _categoryKey =
        widget.initialCategoryKey ??
        (_type == TransactionType.income
            ? CategoryId.income.name
            : CategoryId.food.name);
    _walletId = widget.initialWalletId;
    _smartOpen = widget.focusSmartOnOpen;
    _selectedDate = widget.initialDate ?? DateTime.now();
    _receiptPath = widget.initialReceiptPath;
    if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _expr = '${widget.initialAmount}';
    }
    if (widget.initialTitle != null && widget.initialTitle!.isNotEmpty) {
      _noteCtrl.text = widget.initialTitle!;
    }
    if (_smartOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _smartFocus.requestFocus();
      });
    } else if (widget.openVoiceOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openVoiceOverlay();
      });
    }
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _noteCtrl.dispose();
    _smartCtrl.dispose();
    _smartFocus.dispose();
    super.dispose();
  }

  int get _currentAmount => widget.viewModel.parser.evaluateExpression(_expr);

  void _applyParsedInput(ParsedQuickInput parsed) {
    setState(() {
      if (parsed.amount > 0) {
        _expr = '${parsed.amount}';
        _amtPopTick++;
      }
      _type = parsed.type == TransactionType.income
          ? TransactionType.income
          : TransactionType.expense;
      _categoryKey = parsed.customCategoryId ?? parsed.categoryId.name;
      if (parsed.walletId != null &&
          widget.viewModel.walletById(parsed.walletId!) != null) {
        _walletId = parsed.walletId!;
      }
      if (parsed.note.isNotEmpty) {
        _noteCtrl.text = parsed.note;
      }
    });
  }

  void _onSmartChanged(String raw) {
    final parsed = widget.viewModel.parser.parse(
      raw,
      availableWallets: widget.viewModel.wallets,
      customCategories: widget.viewModel.customCategories,
    );
    _applyParsedInput(parsed);
  }

  Future<void> _openVoiceOverlay() async {
    HapticFeedback.lightImpact();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return KovaThemeScope(
          palette: KovaThemeScope.of(context),
          child: VoiceDictationSheet(
            viewModel: widget.viewModel,
            onApply: (parsed, raw) {
              Navigator.of(ctx).pop();
              _applyParsedInput(parsed);
              _smartCtrl.text = raw;
            },
            onClose: () => Navigator.of(ctx).pop(),
          ),
        );
      },
    );
  }

  Future<void> _scanReceipt({required bool useCamera}) async {
    if (!widget.viewModel.nativeService.isNativeIos) {
      widget.viewModel.showToast(
        'Quét hóa đơn OCR Apple Vision hoạt động trực tiếp trên iPhone (iOS)',
      );
      return;
    }
    setState(() => _scanningReceipt = true);
    final res = await widget.viewModel.nativeService.scanReceipt(
      useCamera: useCamera,
    );
    if (!mounted) return;
    setState(() => _scanningReceipt = false);
    if (res == null) return;

    final parsed = widget.viewModel.receiptParser.parse(res.ocrText);
    setState(() {
      if (res.imagePath.isNotEmpty) {
        _receiptPath = res.imagePath;
      }
      if (parsed.amount > 0) {
        _expr = '${parsed.amount}';
        _amtPopTick++;
      }
      _type = TransactionType.expense;
      _categoryKey = parsed.categoryId.name;
      if (parsed.merchantName.isNotEmpty) {
        _noteCtrl.text = parsed.merchantName;
      }
      if (parsed.receiptDate != null) {
        _selectedDate = DateTime(
          parsed.receiptDate!.year,
          parsed.receiptDate!.month,
          parsed.receiptDate!.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      }
    });
    widget.viewModel.showToast(
      parsed.amount > 0
          ? 'Đã đọc hóa đơn: ${parsed.merchantName} · ${VnFormat.shortVnd(parsed.amount)}'
          : 'Đã đính kèm ảnh hóa đơn',
    );
  }

  Future<void> _showReceiptSourcePicker() async {
    HapticFeedback.selectionClick();
    final p = KovaThemeScope.of(context);
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: const Text('Quét hóa đơn offline (Apple Vision)'),
        message: const Text(
          'Tự động đọc tên quán, tổng tiền & ngày ngay trên máy',
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              _scanReceipt(useCamera: true);
            },
            child: Text(
              'Chụp ảnh hóa đơn',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w600),
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              _scanReceipt(useCamera: false);
            },
            child: Text(
              'Chọn từ thư viện ảnh',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Hủy'),
        ),
      ),
    );
  }

  Future<void> _pasteBankSms() async {
    HapticFeedback.selectionClick();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    if (raw.trim().isEmpty) {
      widget.viewModel.showToast('Clipboard đang trống');
      return;
    }
    final multi = widget.viewModel.bankSmsParser.parseMultiple(
      raw,
      availableWallets: widget.viewModel.wallets,
    );
    if (multi.length >= 2 && widget.onOpenBatchSms != null) {
      widget.onOpenBatchSms!(raw);
      return;
    }
    final detected = multi.firstOrNull ??
        widget.viewModel.bankSmsParser.tryParse(
          raw,
          availableWallets: widget.viewModel.wallets,
        );
    if (detected == null) {
      // Fall back to natural Vietnamese parser
      _onSmartChanged(raw);
      widget.viewModel.showToast('Đã phân tích nội dung từ Clipboard');
      return;
    }
    setState(() {
      _expr = '${detected.amount}';
      _amtPopTick++;
      _type = detected.type;
      _categoryKey = detected.categoryId.name;
      _noteCtrl.text = detected.title;
      if (detected.matchedWalletId != null) {
        _walletId = detected.matchedWalletId!;
      }
    });
    widget.viewModel.showToast(
      'Đã đọc tin nhắn ${detected.bankName} · ${VnFormat.shortVnd(detected.amount)}',
    );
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

  String _shortDateLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(d).inDays;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    if (diff == 0) return 'Hôm nay · $hh:$mm';
    if (diff == 1) return 'Hôm qua · $hh:$mm';
    return '${dt.day}/${dt.month}/${dt.year} · $hh:$mm';
  }

  Future<void> _save({bool keepOpen = false}) async {
    if (_savedMorph) return;
    final amount = _currentAmount;
    if (amount <= 0) {
      widget.viewModel.showToast('Hãy nhập số tiền');
      return;
    }

    var targetWalletId = _walletId;
    if (widget.viewModel.wallets.isEmpty) {
      final created = await widget.viewModel.addWallet(
        name: 'Tiền mặt',
        label: 'Ví cá nhân',
        initialBalance: 0,
        network: CardNetwork.ewallet,
        colorValue: 0xFFD97706,
        gradientColors: const [0xFFD97706, 0xFF92400E],
      );
      targetWalletId = created.id;
    } else if (widget.viewModel.walletById(targetWalletId) == null) {
      targetWalletId = widget.viewModel.wallets.first.id;
    }

    final desc = widget.viewModel.categoryDescriptorForKey(_categoryKey);
    final builtInCat = desc.builtIn ??
        (_type == TransactionType.income ? CategoryId.income : CategoryId.other);

    HapticFeedback.mediumImpact();
    setState(() => _savedMorph = true);

    await widget.viewModel.addTransaction(
      amount: amount,
      type: _type,
      categoryId: builtInCat,
      customCategoryId: desc.isCustom ? desc.key : null,
      walletId: targetWalletId,
      title: _noteCtrl.text,
      createdAt: _selectedDate,
      receiptImagePath: _receiptPath,
      switchToHome: !keepOpen,
    );

    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;
    if (keepOpen) {
      setState(() {
        _savedMorph = false;
        _expr = '';
        _noteCtrl.clear();
        _smartCtrl.clear();
        _receiptPath = null;
        _amtPopTick++;
      });
    } else {
      widget.onDismissed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final screenSize = MediaQuery.sizeOf(context);
    final isCompact = screenSize.height < 700 || screenSize.width < 380;
    final isExp = _type == TransactionType.expense;
    final availableCats = isExp ? vm.expenseCategories : vm.incomeCategories;
    if (!availableCats.any((c) => c.key == _categoryKey) &&
        availableCats.isNotEmpty) {
      _categoryKey = availableCats.first.key;
    }
    final activeCat = vm.categoryDescriptorForKey(_categoryKey);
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

    final kbInset = MediaQuery.viewInsetsOf(context).bottom;

    return SizedBox.expand(
      child: ColoredBox(
        color: p.card,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: _enterCtrl,
            builder: (context, child) {
              final tHeader = Curves.easeOutCubic.transform(
                (_enterCtrl.value / 0.6).clamp(0.0, 1.0),
              );
              final tHero = Curves.easeOutBack.transform(
                ((_enterCtrl.value - 0.08) / 0.68).clamp(0.0, 1.0),
              );
              final tBody = Curves.easeOutCubic.transform(
                ((_enterCtrl.value - 0.14) / 0.86).clamp(0.0, 1.0),
              );

              return LayoutBuilder(
                builder: (context, constraints) {
                  return Transform.translate(
                    offset: Offset(0, _dragOffsetY),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        isCompact ? 8 : 12,
                        20,
                        kbInset + (isCompact ? 12 : 18),
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight -
                                  kbInset -
                                  (isCompact ? 20 : 30))
                              .clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Top section: Header + Smart Tools + Hero Amount
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Swipe down on header to dismiss smoothly
                                GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onVerticalDragUpdate: (d) {
                                    setState(() {
                                      _dragOffsetY =
                                          (_dragOffsetY + d.delta.dy).clamp(
                                            0.0,
                                            320.0,
                                          );
                                    });
                                  },
                                  onVerticalDragEnd: (d) {
                                    if (_dragOffsetY > 95 ||
                                        (d.primaryVelocity ?? 0) > 650) {
                                      widget.onDismissed();
                                    } else {
                                      setState(() => _dragOffsetY = 0);
                                    }
                                  },
                                  child: Opacity(
                                    opacity: tHeader,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - tHeader) * 10),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              widget.onDismissed();
                                            },
                                            child: Container(
                                              width: isCompact ? 34 : 38,
                                              height: isCompact ? 34 : 38,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: p.cardSub,
                                              ),
                                              child: Icon(
                                                CupertinoIcons.xmark,
                                                size: 15,
                                                color: p.text,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Container(
                                                padding: const EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color: p.cardSub,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _typePill(
                                                      p,
                                                      'Chi tiêu',
                                                      TransactionType.expense,
                                                    ),
                                                    _typePill(
                                                      p,
                                                      'Thu nhập',
                                                      TransactionType.income,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              setState(
                                                () => _smartOpen = !_smartOpen,
                                              );
                                              if (_smartOpen) {
                                                WidgetsBinding.instance
                                                    .addPostFrameCallback((_) {
                                                      if (mounted) {
                                                        _smartFocus
                                                            .requestFocus();
                                                      }
                                                    });
                                              }
                                            },
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 180,
                                              ),
                                              width: isCompact ? 34 : 38,
                                              height: isCompact ? 34 : 38,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: _smartOpen
                                                    ? p.accentSoft
                                                    : p.cardSub,
                                              ),
                                              child: Icon(
                                                CupertinoIcons.bolt_fill,
                                                size: 15,
                                                color: _smartOpen
                                                    ? p.accent
                                                    : p.muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                SizedBox(height: isCompact ? 10 : 14),

                                // Lazy-Input Accessory Strip: Voice | Scan Receipt OCR | Paste SMS
                                Opacity(
                                  opacity: tHeader,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _smartToolPill(
                                          p: p,
                                          icon: CupertinoIcons.mic_fill,
                                          label: 'Giọng nói',
                                          onTap: _openVoiceOverlay,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _smartToolPill(
                                          p: p,
                                          icon: _scanningReceipt
                                              ? CupertinoIcons.hourglass
                                              : CupertinoIcons.camera_viewfinder,
                                          label: _receiptPath != null
                                              ? 'Đã đính bill'
                                              : 'Quét bill',
                                          active: _receiptPath != null,
                                          onTap: _showReceiptSourcePicker,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: _smartToolPill(
                                          p: p,
                                          icon: CupertinoIcons.doc_on_clipboard,
                                          label: 'Dán SMS',
                                          onTap: _pasteBankSms,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Collapsible Vietnamese Smart Input Bar
                                AnimatedCrossFade(
                                  duration: const Duration(milliseconds: 180),
                                  crossFadeState: _smartOpen
                                      ? CrossFadeState.showFirst
                                      : CrossFadeState.showSecond,
                                  firstChild: Container(
                                    margin: const EdgeInsets.only(top: 10),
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
                                            onSubmitted: (_) => _save(),
                                            style: p.textStyle(size: 13),
                                            decoration: InputDecoration(
                                              isDense: true,
                                              border: InputBorder.none,
                                              hintText:
                                                  'Gõ nhanh: cà phê highlands 55k...',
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
                                  secondChild: const SizedBox.shrink(),
                                ),
                              ],
                            ),

                            // 2. Hero Amount Focus Area (breathes naturally in full-screen!)
                            Opacity(
                              opacity: tHeader,
                              child: Transform.scale(
                                scale: 0.90 + 0.10 * tHero,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: isCompact ? 8 : 18,
                                  ),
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
                                        duration: const Duration(
                                          milliseconds: 145,
                                        ),
                                        curve: Curves.easeOutQuart,
                                        builder: (context, sc, inner) =>
                                            Transform.scale(
                                              scale: sc,
                                              child: inner,
                                            ),
                                        child: Text.rich(
                                          TextSpan(
                                            children: [
                                              if (amount > 0)
                                                TextSpan(
                                                  text: isExp ? '−' : '+',
                                                  style: p.textStyle(
                                                    size: isCompact ? 28 : 34,
                                                    weight: FontWeight.w600,
                                                    color: isExp
                                                        ? p.muted
                                                        : p.pos,
                                                  ),
                                                ),
                                              TextSpan(
                                                text: VnFormat.vnd(amount),
                                                style: p.textStyle(
                                                  size: isCompact ? 38 : 48,
                                                  weight: FontWeight.w700,
                                                  letterSpacing: -1.5,
                                                  height: 1.05,
                                                  color: isExp
                                                      ? p.text
                                                      : (amount > 0
                                                            ? p.pos
                                                            : p.text),
                                                  tabular: true,
                                                ),
                                              ),
                                              TextSpan(
                                                text: ' ₫',
                                                style: p.textStyle(
                                                  size: isCompact ? 20 : 24,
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
                              ),
                            ),

                            // Bottom anchored section: Card + Quick Chips + Tactile Keypad + CTA
                            Opacity(
                              opacity: tBody,
                              child: Transform.translate(
                                offset: Offset(0, (1 - tBody) * 16),
                                child: child,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 3. ONE Unified iOS Grouped Inset Card (Category | Wallet | Date | Note)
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
                                    vertical: 11,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Danh mục',
                                        style: p.textStyle(
                                          size: 11,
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
                                              color: Color(activeCat.colorValue),
                                            ),
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              activeCat.name,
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
                                  if (vm.wallets.isEmpty) {
                                    widget.onRequestAddWallet();
                                    return;
                                  }
                                  setState(() {
                                    _tray = _tray == _AddPickerTray.wallet
                                        ? _AddPickerTray.none
                                        : _AddPickerTray.wallet;
                                  });
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 11,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Từ ví',
                                        style: p.textStyle(
                                          size: 11,
                                          color: p.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Builder(
                                            builder: (context) {
                                              final wSpec = curWallet != null
                                                  ? KovaBankSpec.resolve(
                                                      curWallet.name,
                                                      badge: curWallet.badge,
                                                    )
                                                  : null;
                                              if (wSpec != null &&
                                                  wSpec.hasAssetLogo) {
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        right: 7,
                                                      ),
                                                  child: BankLogoImage(
                                                    spec: wSpec,
                                                    height: 15,
                                                    maxWidth: 38,
                                                    platinumSilver: p.isDark,
                                                  ),
                                                );
                                              }
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 7,
                                                ),
                                                child: Container(
                                                  width: 9,
                                                  height: 9,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: Color(
                                                      curWallet?.colorValue ??
                                                          0xFFD97706,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          Expanded(
                                            child: Text(
                                              curWallet?.name ?? 'Tiền mặt (mới)',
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

                      Divider(
                        height: 1,
                        thickness: 1,
                        color: p.muted.withValues(alpha: 0.14),
                      ),

                      // Date & Time Row (toggles Date Picker tray)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _tray = _tray == _AddPickerTray.date
                                ? _AddPickerTray.none
                                : _AddPickerTray.date;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                CupertinoIcons.calendar,
                                size: 15,
                                color: p.accent,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  _shortDateLabel(_selectedDate),
                                  style: p.textStyle(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    tabular: true,
                                  ),
                                ),
                              ),
                              if (_receiptPath != null) ...[
                                GestureDetector(
                                  onTap: () => setState(() => _receiptPath = null),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.accentSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.photo,
                                          size: 11,
                                          color: p.accent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Bill ×',
                                          style: p.textStyle(
                                            size: 11,
                                            weight: FontWeight.w600,
                                            color: p.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              Icon(
                                _tray == _AddPickerTray.date
                                    ? CupertinoIcons.chevron_up
                                    : CupertinoIcons.chevron_down,
                                size: 13,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      ),

                      if (_tray != _AddPickerTray.none) ...[
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: p.muted.withValues(alpha: 0.14),
                        ),
                        if (_tray == _AddPickerTray.date)
                          _buildDateTray(p)
                        else
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _tray == _AddPickerTray.category
                                  ? [
                                      ...availableCats.map((c) {
                                        final on = _categoryKey == c.key;
                                        return _trayChip(
                                          p: p,
                                          label: c.name,
                                          dotColor: Color(c.colorValue),
                                          selected: on,
                                          onTap: () => setState(() {
                                            _categoryKey = c.key;
                                            _tray = _AddPickerTray.none;
                                          }),
                                        );
                                      }),
                                      GestureDetector(
                                        onTap: widget.onRequestCreateCategory,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 7,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.accentSoft,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            '+ Tạo mới',
                                            style: p.textStyle(
                                              size: 12,
                                              weight: FontWeight.w700,
                                              color: p.accent,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ]
                                  : vm.wallets.map((w) {
                                      final on = _walletId == w.id;
                                      final wSpec = KovaBankSpec.resolve(
                                        w.name,
                                        badge: w.badge,
                                      );
                                      return _trayChip(
                                        p: p,
                                        label: w.name,
                                        dotColor: Color(w.colorValue),
                                        bankSpec: wSpec,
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

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Builder(
                              builder: (context) {
                                final noteVal = _noteCtrl.text.trim();
                                if (noteVal.isEmpty) {
                                  return Icon(
                                    CupertinoIcons.pencil,
                                    size: 16,
                                    color: p.muted.withValues(alpha: 0.7),
                                  );
                                }
                                final detected = vm.parser.detectBrand(
                                  noteVal,
                                  activeCat.builtIn ?? CategoryId.other,
                                );
                                return BrandSquircleBadge(
                                  logoKey: detected.logoKey,
                                  colorValue: detected.colorValue,
                                  size: 24,
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _noteCtrl,
                                onChanged: (_) => setState(() {}),
                                style: p.textStyle(size: 13),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  hintText:
                                      'Ghi chú (vd: Vé xe bus, VinBus, Highlands)...',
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

                const SizedBox(height: 8),

                // 4. Smart Adaptive Quick-Amount Accessory Strip
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: vm.smartQuickAmounts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (context, idx) {
                      final val = vm.smartQuickAmounts[idx];
                      final isPlus = amount > 0;
                      return GestureDetector(
                        onTap: () => _addDelta(val),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          decoration: BoxDecoration(
                            color: p.cardSub,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Center(
                            child: Text(
                              '${isPlus ? '+' : ''}${VnFormat.shortVnd(val)}',
                              style: p.textStyle(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: p.text,
                                tabular: true,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 6),

                // 5. Open Borderless 3-Column Tactile Keypad (Spring Press Physics)
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: isCompact ? 2.75 : 2.35,
                  mainAxisSpacing: isCompact ? 2 : 4,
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
                      _TactileKeypadKey(
                        onTap: () => _tapKey(k),
                        child: k == 'back'
                            ? Icon(
                                CupertinoIcons.delete_left,
                                size: isCompact ? 19 : 21,
                                color: p.muted,
                              )
                            : Text(
                                k,
                                style: p.textStyle(
                                  size: k == '000'
                                      ? (isCompact ? 14.5 : 16)
                                      : (isCompact ? 21 : 24),
                                  weight: k == '000'
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: k == '000' ? p.muted : p.text,
                                  tabular: true,
                                ),
                              ),
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                // 6. Bottom '+' Math Circle + Save & Add Another + Live Amount CTA
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _tapKey('+'),
                      child: Container(
                        width: isCompact ? 44 : 48,
                        height: isCompact ? 44 : 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.cardSub,
                        ),
                        child: Center(
                          child: Text(
                            '+',
                            style: p.textStyle(
                              size: 21,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _save(keepOpen: true),
                      child: Container(
                        height: isCompact ? 44 : 48,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: p.cardSub,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            'Thêm tiếp',
                            style: p.textStyle(
                              size: 12.5,
                              weight: FontWeight.w600,
                              color: amount > 0 ? p.accent : p.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ApplePayMorphSaveButton(
                        saved: _savedMorph,
                        enabled: amount > 0,
                        label: amount > 0
                            ? 'Lưu · ${VnFormat.shortVnd(amount)} ₫'
                            : 'Lưu giao dịch',
                        idleColor: p.brand,
                        idleFgColor: p.brandFg,
                        successColor: p.pos,
                        height: isCompact ? 44 : 48,
                        boxShadow: p.elevBtn,
                        textStyle: p.textStyle(
                          size: 14,
                          weight: FontWeight.w600,
                          tabular: true,
                        ),
                        onTap: () => _save(keepOpen: false),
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

  Widget _buildDateTray(KovaPalette p) {
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Column(
        children: [
          Row(
            children: [
              _quickDayChip(p, 'Hôm nay', now),
              const SizedBox(width: 6),
              _quickDayChip(
                p,
                'Hôm qua',
                now.subtract(const Duration(days: 1)),
              ),
              const SizedBox(width: 6),
              _quickDayChip(
                p,
                '2 ngày trước',
                now.subtract(const Duration(days: 2)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 120,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: p.isDark ? Brightness.dark : Brightness.light,
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.dateAndTime,
                use24hFormat: true,
                initialDateTime: _selectedDate,
                maximumDate: DateTime(now.year + 1, 12, 31),
                onDateTimeChanged: (dt) => setState(() => _selectedDate = dt),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickDayChip(KovaPalette p, String label, DateTime target) {
    final same =
        _selectedDate.year == target.year &&
        _selectedDate.month == target.month &&
        _selectedDate.day == target.day;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedDate = target);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: same ? p.card : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: same ? p.elevBtn : null,
          ),
          child: Center(
            child: Text(
              label,
              style: p.textStyle(
                size: 11.5,
                weight: FontWeight.w600,
                color: same ? p.text : p.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _smartToolPill({
    required KovaPalette p,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.cardSub,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13.5, color: active ? p.accent : p.muted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: p.textStyle(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: active ? p.accent : p.text,
                ),
              ),
            ),
          ],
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
          _categoryKey = target == TransactionType.income
              ? CategoryId.income.name
              : CategoryId.food.name;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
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
    KovaBankSpec? bankSpec,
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
            if (bankSpec != null && bankSpec.hasAssetLogo)
              BankLogoImage(
                spec: bankSpec,
                height: 14,
                maxWidth: 38,
                platinumSilver: p.isDark,
              )
            else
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

class _TactileKeypadKey extends StatefulWidget {
  const _TactileKeypadKey({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_TactileKeypadKey> createState() => _TactileKeypadKeyState();
}

class _TactileKeypadKeyState extends State<_TactileKeypadKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 95),
        curve: Curves.easeOutCubic,
        scale: _down ? 0.90 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 95),
          decoration: BoxDecoration(
            color: _down ? p.cardSub : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(child: widget.child),
        ),
      ),
    );
  }
}
