import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../data/services/kova_native_service.dart';
import '../../../../domain/models/finance_models.dart';
import '../../../../domain/use_cases/vietnamese_quick_parser.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/brand_badge.dart';

/// Live Vietnamese Speech-to-Text sheet powered by iOS SFSpeechRecognizer.
/// Also provides a manual text fallback when previewed on Web.
class VoiceDictationSheet extends StatefulWidget {
  const VoiceDictationSheet({
    super.key,
    required this.viewModel,
    required this.onApply,
    required this.onClose,
  });

  final KovaViewModel viewModel;
  final void Function(ParsedQuickInput parsed, String rawTranscript) onApply;
  final VoidCallback onClose;

  @override
  State<VoiceDictationSheet> createState() => _VoiceDictationSheetState();
}

class _VoiceDictationSheetState extends State<VoiceDictationSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  StreamSubscription<VoiceInputEvent>? _voiceSub;
  bool _listening = false;
  String _transcript = '';
  String? _errorMsg;
  final _fallbackCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
    _voiceSub = widget.viewModel.nativeService.voiceStream.listen((event) {
      if (!mounted) return;
      setState(() {
        if (event.error != null) {
          _errorMsg = event.error;
          _listening = false;
        } else {
          if (event.text.isNotEmpty) {
            _transcript = event.text;
          }
          if (event.isFinal) {
            _listening = false;
          }
        }
      });
    });
    _startListening();
  }

  @override
  void dispose() {
    _voiceSub?.cancel();
    widget.viewModel.nativeService.stopVoiceInput();
    _waveCtrl.dispose();
    _fallbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    setState(() {
      _errorMsg = null;
      _listening = true;
    });
    final err = await widget.viewModel.nativeService.startVoiceInput();
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _errorMsg = err;
        _listening = false;
      });
    }
  }

  Future<void> _stopListening() async {
    await widget.viewModel.nativeService.stopVoiceInput();
    if (mounted) {
      setState(() => _listening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final activeText = _transcript.isNotEmpty ? _transcript : _fallbackCtrl.text;
    final parsed = activeText.trim().isEmpty
        ? null
        : vm.parser.parse(
            activeText,
            availableWallets: vm.wallets,
            customCategories: vm.customCategories,
          );

    return Container(
      decoration: BoxDecoration(
        color: p.card,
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
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4.5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ghi bằng giọng nói',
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
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 14,
                        color: p.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Animated Pulsing Mic Orb
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (_listening) {
                    _stopListening();
                  } else {
                    _startListening();
                  }
                },
                child: AnimatedBuilder(
                  animation: _waveCtrl,
                  builder: (context, child) {
                    final pulse = _listening
                        ? 1.0 + math.sin(_waveCtrl.value * math.pi * 2) * 0.12
                        : 1.0;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_listening)
                          Transform.scale(
                            scale: pulse * 1.25,
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.accent.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                        Transform.scale(
                          scale: pulse,
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _listening ? p.accent : p.cardSub,
                              boxShadow: _listening ? p.elevBtn : null,
                            ),
                            child: Icon(
                              _listening
                                  ? CupertinoIcons.mic_fill
                                  : CupertinoIcons.mic,
                              size: 30,
                              color: _listening ? Colors.white : p.text,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _listening
                    ? 'Đang nghe... Nói VD: "Bún chả 45 nghìn tiền mặt"'
                    : (_errorMsg ?? 'Chạm micro để nói lại'),
                textAlign: TextAlign.center,
                style: p.textStyle(
                  size: 12.5,
                  color: _errorMsg != null ? p.neg : p.muted,
                ),
              ),

              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.cardSub,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (vm.nativeService.isNativeIos)
                      Text(
                        _transcript.isEmpty
                            ? 'Lời nói của bạn sẽ hiện ở đây...'
                            : _transcript,
                        style: p.textStyle(
                          size: 14.5,
                          weight: _transcript.isEmpty
                              ? FontWeight.w400
                              : FontWeight.w600,
                          color: _transcript.isEmpty ? p.muted : p.text,
                        ),
                      )
                    else
                      TextField(
                        controller: _fallbackCtrl,
                        onChanged: (_) => setState(() {}),
                        style: p.textStyle(size: 14, weight: FontWeight.w600),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText:
                              'Thử gõ câu nói: "Ăn trưa bún chả 45 nghìn momo"',
                          hintStyle: p.textStyle(size: 13, color: p.muted),
                        ),
                      ),
                    if (parsed != null && parsed.amount > 0) ...[
                      const SizedBox(height: 10),
                      Divider(
                        height: 1,
                        color: p.muted.withValues(alpha: 0.14),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          BrandSquircleBadge(
                            logoKey: parsed.brandLogo,
                            colorValue: parsed.brandColorValue,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  parsed.note.isEmpty
                                      ? parsed.categoryId.displayName
                                      : parsed.note,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: p.textStyle(
                                    size: 13.5,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  parsed.categoryId.displayName,
                                  style: p.textStyle(
                                    size: 11.5,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${parsed.type == TransactionType.income ? '+' : '−'}${VnFormat.vnd(parsed.amount)} ₫',
                            style: p.textStyle(
                              size: 14.5,
                              weight: FontWeight.w700,
                              color: parsed.type == TransactionType.income
                                  ? p.pos
                                  : p.text,
                              tabular: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.onClose,
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: p.cardSub,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            'Đóng',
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
                      onTap: parsed == null
                          ? null
                          : () {
                              HapticFeedback.mediumImpact();
                              _stopListening();
                              widget.onApply(parsed, activeText);
                            },
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: parsed != null
                              ? p.brand
                              : p.brand.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            'Điền giao dịch',
                            style: p.textStyle(
                              size: 13.5,
                              weight: FontWeight.w700,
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
        ),
      ),
    );
  }
}

/// Loads and displays an attached local receipt JPEG via native iOS bridge.
class ReceiptThumbnail extends StatefulWidget {
  const ReceiptThumbnail({
    super.key,
    required this.nativeService,
    required this.relativePath,
    this.height = 120,
    this.onTap,
  });

  final KovaNativeService nativeService;
  final String relativePath;
  final double height;
  final VoidCallback? onTap;

  @override
  State<ReceiptThumbnail> createState() => _ReceiptThumbnailState();
}

class _ReceiptThumbnailState extends State<ReceiptThumbnail> {
  Uint8List? _bytes;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ReceiptThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.relativePath != widget.relativePath) {
      _load();
    }
  }

  Future<void> _load() async {
    final data = await widget.nativeService.readReceiptImage(
      widget.relativePath,
    );
    if (mounted) {
      setState(() {
        _bytes = data;
        _loaded = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: widget.height,
          width: double.infinity,
          color: p.cardSub,
          child: !_loaded
              ? Center(
                  child: CupertinoActivityIndicator(color: p.muted),
                )
              : (_bytes != null
                    ? Image.memory(_bytes!, fit: BoxFit.cover)
                    : Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.doc_text_fill,
                              size: 16,
                              color: p.muted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Đã đính kèm ảnh hóa đơn',
                              style: p.textStyle(size: 12.5, color: p.muted),
                            ),
                          ],
                        ),
                      )),
        ),
      ),
    );
  }
}

/// Fullscreen receipt viewer modal
class ReceiptFullscreenViewer extends StatelessWidget {
  const ReceiptFullscreenViewer({
    super.key,
    required this.nativeService,
    required this.relativePath,
  });

  final KovaNativeService nativeService;
  final String relativePath;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.94),
      child: SafeArea(
        child: Stack(
          children: [
            Center(
              child: FutureBuilder<Uint8List?>(
                future: nativeService.readReceiptImage(relativePath),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const CupertinoActivityIndicator(
                      color: Colors.white,
                    );
                  }
                  if (snap.data == null) {
                    return const Text(
                      'Không tìm thấy ảnh hóa đơn trên thiết bị',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    );
                  }
                  return InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Image.memory(snap.data!, fit: BoxFit.contain),
                  );
                },
              ),
            ),
            Positioned(
              top: 12,
              right: 16,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0x33FFFFFF),
                  ),
                  child: const Icon(
                    CupertinoIcons.xmark,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create Custom Category Sheet (accessible from Settings & Add Transaction picker)
class CreateCategorySheet extends StatefulWidget {
  const CreateCategorySheet({
    super.key,
    this.initialIsIncome = false,
    required this.onCreate,
    required this.onClose,
  });

  final bool initialIsIncome;
  final void Function(String name, String iconKey, int colorValue, bool isIncome)
  onCreate;
  final VoidCallback onClose;

  @override
  State<CreateCategorySheet> createState() => _CreateCategorySheetState();
}

class _CreateCategorySheetState extends State<CreateCategorySheet> {
  final _nameCtrl = TextEditingController();
  late bool _isIncome;
  String _iconKey = 'star';
  int _colorValue = 0xFF10B981;

  static const _icons = [
    'star',
    'bus_ticket',
    'bus_pass',
    'metro_daily',
    'parking',
    'fuel',
    'car_wash',
    'food',
    'coffee_daily',
    'boba',
    'beer',
    'bag',
    'barber',
    'gym',
    'health',
    'homeRent',
    'water',
    'education',
    'family',
    'invest',
    'gift',
    'airplane',
    'paw',
    'briefcase',
    'music',
    'game',
    'wrench',
  ];

  static const _colors = [
    0xFF10B981,
    0xFF0EA5E9,
    0xFF6366F1,
    0xFF8B5CF6,
    0xFFEC4899,
    0xFFEF4444,
    0xFFF59E0B,
    0xFF64748B,
  ];

  @override
  void initState() {
    super.initState();
    _isIncome = widget.initialIsIncome;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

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
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4.5,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: p.text.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tạo danh mục riêng',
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
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 14,
                        color: p.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  BrandSquircleBadge(
                    logoKey: _iconKey,
                    colorValue: _colorValue,
                    size: 48,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.cardSub,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        controller: _nameCtrl,
                        autofocus: true,
                        style: p.textStyle(size: 14, weight: FontWeight.w600),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Tên danh mục (vd: Thú cưng, Du lịch)',
                          hintStyle: p.textStyle(size: 13.5, color: p.muted),
                        ),
                      ),
                    ),
                  ),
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
                      child: GestureDetector(
                        onTap: () => setState(() => _isIncome = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: !_isIncome ? p.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(
                              'Chi tiêu',
                              style: p.textStyle(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: !_isIncome ? p.text : p.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isIncome = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _isIncome ? p.card : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(
                              'Thu nhập',
                              style: p.textStyle(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: _isIncome ? p.text : p.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Chọn màu sắc',
                style: p.textStyle(size: 12, color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: _colors.map((c) {
                  final on = _colorValue == c;
                  return GestureDetector(
                    onTap: () => setState(() => _colorValue = c),
                    child: Container(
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
              const SizedBox(height: 14),
              Text(
                'Chọn biểu tượng',
                style: p.textStyle(size: 12, color: p.muted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _icons.map((ic) {
                  final on = _iconKey == ic;
                  return GestureDetector(
                    onTap: () => setState(() => _iconKey = ic),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: on
                            ? Border.all(color: p.accent, width: 2)
                            : Border.all(color: Colors.transparent, width: 2),
                      ),
                      child: BrandSquircleBadge(
                        logoKey: ic,
                        colorValue: _colorValue,
                        size: 36,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () {
                  final name = _nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  HapticFeedback.mediumImpact();
                  widget.onCreate(name, _iconKey, _colorValue, _isIncome);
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
                      'Lưu danh mục',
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
        ),
      ),
    );
  }
}
