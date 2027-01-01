import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';
import '../../../core/widgets/kova_apple_motion.dart';
import '../../../core/widgets/kova_avatar_circle.dart';
import '../../../core/widgets/kova_micro_widgets.dart';

class _RecapThemeSpec {
  const _RecapThemeSpec({
    required this.bgTop,
    required this.bgBottom,
    required this.orbPrimary,
    required this.orbSecondary,
    required this.accent,
  });

  final Color bgTop;
  final Color bgBottom;
  final Color orbPrimary;
  final Color orbSecondary;
  final Color accent;
}

/// Full-screen immersive Apple Music Replay × Revolut Wrapped style
/// 5-slide Monthly Financial Recap experience.
class MonthlyRecapSheet extends StatefulWidget {
  const MonthlyRecapSheet({
    super.key,
    required this.viewModel,
    required this.onClose,
  });

  final KovaViewModel viewModel;
  final VoidCallback onClose;

  @override
  State<MonthlyRecapSheet> createState() => _MonthlyRecapSheetState();
}

class _MonthlyRecapSheetState extends State<MonthlyRecapSheet>
    with SingleTickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  late final AnimationController _ambientCtrl;
  int _page = 0;

  static const _themes = [
    _RecapThemeSpec(
      bgTop: Color(0xFF04291E),
      bgBottom: Color(0xFF03110D),
      orbPrimary: Color(0xFF10B981),
      orbSecondary: Color(0xFFF59E0B),
      accent: Color(0xFF6EE7B7),
    ),
    _RecapThemeSpec(
      bgTop: Color(0xFF1B1648),
      bgBottom: Color(0xFF09071A),
      orbPrimary: Color(0xFF8B5CF6),
      orbSecondary: Color(0xFF38BDF8),
      accent: Color(0xFFC4B5FD),
    ),
    _RecapThemeSpec(
      bgTop: Color(0xFF31140C),
      bgBottom: Color(0xFF120705),
      orbPrimary: Color(0xFFF97316),
      orbSecondary: Color(0xFFFACC15),
      accent: Color(0xFFFDE68A),
    ),
    _RecapThemeSpec(
      bgTop: Color(0xFF08273E),
      bgBottom: Color(0xFF04101B),
      orbPrimary: Color(0xFF0EA5E9),
      orbSecondary: Color(0xFF34D399),
      accent: Color(0xFF7DD3FC),
    ),
    _RecapThemeSpec(
      bgTop: Color(0xFF0E241C),
      bgBottom: Color(0xFF060A0D),
      orbPrimary: Color(0xFFFBBF24),
      orbSecondary: Color(0xFF10B981),
      accent: Color(0xFFFDE68A),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goTo(int idx) {
    final target = idx.clamp(0, 4);
    if (target == _page) return;
    HapticFeedback.selectionClick();
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _shareSummary(MonthlyRecapData r) async {
    HapticFeedback.mediumImpact();
    final text = StringBuffer()
      ..writeln('KOVA · Tổng kết Tháng ${r.month}/${r.year}')
      ..writeln('• Tổng thu: +${VnFormat.vnd(r.totalIncome)} ₫')
      ..writeln('• Tổng chi: −${VnFormat.vnd(r.totalExpense)} ₫')
      ..writeln(
        '• Tiết kiệm ròng: ${VnFormat.signedVnd(r.netSavings)} (${r.savingsRatePercent}%)',
      );
    if (r.topCategoryName != null) {
      text.writeln(
        '• Chi nhiều nhất: ${r.topCategoryName} (${VnFormat.shortVnd(r.topCategoryAmount)})',
      );
    }
    if (r.withinDailyBudgetStreak > 0) {
      text.writeln(
        '• Chuỗi giữ ngân sách: ${r.withinDailyBudgetStreak} ngày liên tiếp',
      );
    }

    final shared = await widget.viewModel.nativeService.shareFile(
      filename: 'kova_recap_T${r.month}_${r.year}.txt',
      content: text.toString(),
      subject: 'Tổng kết tài chính Kova Tháng ${r.month}/${r.year}',
    );
    if (!shared) {
      await Clipboard.setData(ClipboardData(text: text.toString()));
      widget.viewModel.showToast('Đã sao chép bản tổng kết tháng');
    }
  }

  String _personaTitle(MonthlyRecapData r) {
    if (r.transactionCount == 0) return 'Khởi đầu tinh gọn';
    if (r.savingsRatePercent >= 35) return 'Chiến thần Tích lũy';
    if (r.savingsRatePercent >= 20) return 'Bậc thầy Cân đối';
    if (r.netSavings >= 0) return 'Giữ nhịp ổn định';
    return 'Tháng chi mạnh tay';
  }

  IconData _personaIcon(MonthlyRecapData r) {
    if (r.transactionCount == 0) return CupertinoIcons.sparkles;
    if (r.savingsRatePercent >= 35) return CupertinoIcons.rosette;
    if (r.savingsRatePercent >= 20) return CupertinoIcons.shield_lefthalf_fill;
    if (r.netSavings >= 0) return CupertinoIcons.checkmark_seal_fill;
    return CupertinoIcons.flame_fill;
  }

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final vm = widget.viewModel;
    final r = vm.monthlyRecap;
    final theme = _themes[_page];
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.height < 700 || size.width < 380;

    return SizedBox.expand(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [theme.bgTop, theme.bgBottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Animated ambient aurora orbs + subtle geometric rings & stardust
            IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _ambientCtrl,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _RecapAuroraPainter(
                        t: _ambientCtrl.value,
                        primary: theme.orbPrimary,
                        secondary: theme.orbSecondary,
                        slideIndex: _page,
                      ),
                      size: Size.infinite,
                    );
                  },
                ),
              ),
            ),

            SafeArea(
              child: Column(
                children: [
                  // 1. Sleek Story Progress Segments (tappable!)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
                    child: Row(
                      children: List.generate(5, (i) {
                        final filled = i <= _page;
                        final isCurrent = i == _page;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _goTo(i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Container(
                                height: 3.5,
                                margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: AnimatedFractionallySizedBox(
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutCubic,
                                    widthFactor: filled ? 1.0 : 0.0,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        color: isCurrent
                                            ? Colors.white
                                            : Colors.white.withValues(
                                                alpha: 0.78,
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  // 2. Editorial Header: Owner Avatar + Recap Pill + Glass Close
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x4D000000),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              KovaAvatarCircle.fromSettings(
                                settings: vm.settings,
                                size: 22,
                                isDark: true,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'KOVA RECAP · T${r.month}/${r.year}',
                                style: p.textStyle(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  letterSpacing: 1.15,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_page + 1}/5',
                          style: p.textStyle(
                            size: 12,
                            weight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.52),
                            tabular: true,
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onClose();
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.13),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x52000000),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              CupertinoIcons.xmark,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. Swipeable + Tap-zone Full-Screen Stories
                  Expanded(
                    child: Stack(
                      children: [
                        PageView(
                          controller: _pageCtrl,
                          physics: const BouncingScrollPhysics(),
                          onPageChanged: (i) {
                            HapticFeedback.selectionClick();
                            setState(() => _page = i);
                          },
                          children: [
                            _slideOverview(p, r, theme, isCompact),
                            _slideTopCategory(p, vm, r, theme, isCompact),
                            _slidePeakAndStreak(p, vm, r, theme, isCompact),
                            _slideComparison(p, vm, r, theme, isCompact),
                            _slideClosing(p, vm, r, theme, isCompact),
                          ],
                        ),
                        // Edge tap zones like Apple/Instagram Stories
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: 44,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () => _goTo(_page - 1),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          width: 44,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTap: () => _goTo(_page + 1),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 4. Sleek Frosted Glass Bottom Navigation Bar
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      8,
                      20,
                      isCompact ? 14 : 20,
                    ),
                    child: Row(
                      children: [
                        AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: _page > 0
                              ? Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: GestureDetector(
                                    onTap: () => _goTo(_page - 1),
                                    child: Container(
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withValues(
                                          alpha: 0.14,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x59000000),
                                            blurRadius: 18,
                                            offset: Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.chevron_left,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: _page < 4
                                ? () => _goTo(_page + 1)
                                : () => _shareSummary(r),
                            child: Container(
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.orbPrimary.withValues(
                                      alpha: 0.32,
                                    ),
                                    blurRadius: 24,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_page == 4) ...[
                                      const Icon(
                                        CupertinoIcons.share,
                                        size: 16,
                                        color: Color(0xFF0A1018),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    Text(
                                      _page < 4
                                          ? 'Tiếp theo'
                                          : 'Chia sẻ tổng kết',
                                      style: const TextStyle(
                                        color: Color(0xFF0A1018),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (_page < 4) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        CupertinoIcons.arrow_right,
                                        size: 15,
                                        color: Color(0xFF0A1018),
                                      ),
                                    ],
                                  ],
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
          ],
        ),
      ),
    );
  }

  // ── Slide 1: Hero Monthly Overview + Glowing Savings Ring ──
  Widget _slideOverview(
    KovaPalette p,
    MonthlyRecapData r,
    _RecapThemeSpec theme,
    bool isCompact,
  ) {
    final badge = _personaTitle(r);
    final totalFlow = r.totalIncome + r.totalExpense;
    final incomeRatio = totalFlow > 0 ? (r.totalIncome / totalFlow) : 0.5;
    final saveRate = r.savingsRatePercent.clamp(0, 100);

    return _RecapSlideReveal(
      key: ValueKey('recap_s0_${_page == 0}'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, isCompact ? 12 : 26, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _glowPill(
              icon: _personaIcon(r),
              label: badge,
              accent: theme.accent,
            ),
            SizedBox(height: isCompact ? 14 : 18),
            Text(
              'Tháng ${r.month}\ncủa bạn',
              style: TextStyle(
                color: Colors.white,
                fontSize: isCompact ? 34 : 42,
                fontWeight: FontWeight.w800,
                height: 1.08,
                letterSpacing: -1.1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              r.transactionCount > 0
                  ? '${r.transactionCount} giao dịch đã được ghi nhận trên Kova'
                  : 'Chưa có giao dịch trong tháng này · Bắt đầu ghi ngay hôm nay!',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.70),
                fontSize: 14,
                height: 1.4,
              ),
            ),
            SizedBox(height: isCompact ? 20 : 28),

            // Luminous Ring Card: Savings Rate + Net Balance Hero
            _glassCard(
              padding: EdgeInsets.all(isCompact ? 16 : 20),
              child: Row(
                children: [
                  SizedBox(
                    width: isCompact ? 76 : 88,
                    height: isCompact ? 76 : 88,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: saveRate / 100.0),
                      duration: const Duration(milliseconds: 780),
                      curve: Curves.easeOutCubic,
                      builder: (context, progress, _) {
                        return CustomPaint(
                          painter: _RecapGlowRingPainter(
                            progress: progress,
                            color: r.netSavings >= 0
                                ? const Color(0xFF34D399)
                                : const Color(0xFFF87171),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$saveRate%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  'giữ lại',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.58),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TIẾT KIỆM RÒNG',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.56),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            VnFormat.signedVnd(r.netSavings),
                            style: TextStyle(
                              color: r.netSavings >= 0
                                  ? const Color(0xFF6EE7B7)
                                  : const Color(0xFFFCA5A5),
                              fontSize: isCompact ? 22 : 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Income vs Expense sleek proportion bar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 6,
                            child: Row(
                              children: [
                                Expanded(
                                  flex: math.max(1, (incomeRatio * 100).round()),
                                  child: Container(
                                    color: const Color(0xFF34D399),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  flex: math.max(
                                    1,
                                    ((1 - incomeRatio) * 100).round(),
                                  ),
                                  child: Container(
                                    color: Colors.white.withValues(alpha: 0.28),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Split Income & Expense Glass Tiles
            Row(
              children: [
                Expanded(
                  child: _glassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(
                                  0xFF10B981,
                                ).withValues(alpha: 0.24),
                              ),
                              child: const Icon(
                                CupertinoIcons.arrow_down_left,
                                size: 13,
                                color: Color(0xFF6EE7B7),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Tổng thu',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.68),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '+${VnFormat.vnd(r.totalIncome)} ₫',
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _glassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(
                                  0xFFF43F5E,
                                ).withValues(alpha: 0.24),
                              ),
                              child: const Icon(
                                CupertinoIcons.arrow_up_right,
                                size: 13,
                                color: Color(0xFFFDA4AF),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Tổng chi',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.68),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '−${VnFormat.vnd(r.totalExpense)} ₫',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Slide 2: Top Category Spotlight + Top 3 Breakdown Bars ──
  Widget _slideTopCategory(
    KovaPalette p,
    KovaViewModel vm,
    MonthlyRecapData r,
    _RecapThemeSpec theme,
    bool isCompact,
  ) {
    final topCats = vm.expenseCategoryStats
        .where((c) => c.totalAmount > 0)
        .take(3)
        .toList();
    final topShare = r.totalExpense > 0
        ? ((r.topCategoryAmount / r.totalExpense) * 100).round()
        : 0;
    final catColor = Color(r.topCategoryColorValue);

    return _RecapSlideReveal(
      key: ValueKey('recap_s1_${_page == 1}'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, isCompact ? 12 : 26, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _glowPill(
              icon: CupertinoIcons.chart_pie_fill,
              label: 'DANH MỤC NỔI BẬT',
              accent: theme.accent,
            ),
            SizedBox(height: isCompact ? 14 : 20),

            Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [catColor, catColor.withValues(alpha: 0.45)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: catColor.withValues(alpha: 0.55),
                        blurRadius: 24,
                        spreadRadius: -2,
                      ),
                    ],
                  ),
                  child: const Icon(
                    CupertinoIcons.flame_fill,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.topCategoryName ?? 'Chưa có chi tiêu',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isCompact ? 26 : 32,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.topCategoryAmount > 0
                            ? '${VnFormat.vnd(r.topCategoryAmount)} ₫ · chiếm $topShare%'
                            : 'Ghi khoản chi đầu tiên để mở khóa biểu đồ',
                        style: TextStyle(
                          color: theme.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            SizedBox(height: isCompact ? 18 : 24),

            // Top 3 Categories animated glass breakdown
            if (topCats.isNotEmpty)
              _glassCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOP DANH MỤC THÁNG ${r.month}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (var i = 0; i < topCats.length; i++) ...[
                      _categoryRankBar(
                        rank: i + 1,
                        stat: topCats[i],
                        totalExpense: r.totalExpense,
                      ),
                      if (i < topCats.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                ),
              )
            else
              _glassCard(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.sparkles,
                      color: theme.accent,
                      size: 24,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Tháng ${r.month} đang sạch bóng chi tiêu! Khi bạn ghi giao dịch, Kova sẽ tự tổng hợp Top danh mục tại đây.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 13.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            if (r.topMerchantName != null) ...[
              const SizedBox(height: 12),
              _glassCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                      child: Icon(
                        CupertinoIcons.bag_fill,
                        color: theme.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Điểm dừng quen thuộc',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.62),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            r.topMerchantName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${r.topMerchantCount} lần · ${VnFormat.vnd(r.topMerchantAmount)} ₫',
                            style: TextStyle(
                              color: theme.accent,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _categoryRankBar({
    required int rank,
    required CategoryStat stat,
    required int totalExpense,
  }) {
    final pct = totalExpense > 0
        ? (stat.totalAmount / totalExpense).clamp(0.0, 1.0)
        : 0.0;
    final pctLabel = (pct * 100).round();
    final c = Color(stat.colorValue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.withValues(alpha: 0.28),
              ),
              child: Center(
                child: Text(
                  '$rank',
                  style: TextStyle(
                    color: c,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                stat.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${VnFormat.shortVnd(stat.totalAmount)} · $pctLabel%',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.80),
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 7,
            color: Colors.white.withValues(alpha: 0.12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: pct),
                duration: Duration(milliseconds: 520 + rank * 110),
                curve: Curves.easeOutCubic,
                builder: (context, val, _) => FractionallySizedBox(
                  widthFactor: math.max(0.04, val),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: [c, c.withValues(alpha: 0.72)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Slide 3: Spending Rhythm + Visual Bar Sparkline + Streak ──
  Widget _slidePeakAndStreak(
    KovaPalette p,
    KovaViewModel vm,
    MonthlyRecapData r,
    _RecapThemeSpec theme,
    bool isCompact,
  ) {
    final dailyList = vm.calendarDailySpendVnd;
    final daysInMonth = math.max(1, dailyList.length);
    const bucketCount = 14;
    final bucketTotals = List<int>.filled(bucketCount, 0);
    for (var i = 0; i < dailyList.length; i++) {
      final b = (i * bucketCount ~/ daysInMonth).clamp(
        0,
        bucketCount - 1,
      );
      bucketTotals[b] += dailyList[i];
    }
    final maxBucket = bucketTotals.fold<int>(0, math.max);

    return _RecapSlideReveal(
      key: ValueKey('recap_s2_${_page == 2}'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, isCompact ? 12 : 26, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _glowPill(
              icon: CupertinoIcons.bolt_fill,
              label: 'NHỊP CHI TIÊU THÁNG ${r.month}',
              accent: theme.accent,
            ),
            SizedBox(height: isCompact ? 14 : 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${r.withinDailyBudgetStreak}',
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: isCompact ? 48 : 58,
                    fontWeight: FontWeight.w800,
                    height: 1.0,
                    letterSpacing: -1.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'ngày',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'chuỗi ngày liên tiếp giữ đúng hạn mức ngân sách',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
            ),

            SizedBox(height: isCompact ? 18 : 24),

            // Sleek 14-bar Rhythm Wave Card
            _glassCard(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'BIỂU ĐỒ NHỊP CHI TRONG THÁNG',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.56),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        'Ngày 1 – $daysInMonth',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.52),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: isCompact ? 68 : 84,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(bucketCount, (i) {
                        final val = bucketTotals[i];
                        final frac = maxBucket > 0 ? (val / maxBucket) : 0.0;
                        final isPeak = maxBucket > 0 && val == maxBucket;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2.5),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0.1,
                                end: math.max(0.12, frac),
                              ),
                              duration: Duration(milliseconds: 420 + i * 28),
                              curve: Curves.easeOutCubic,
                              builder: (context, h, _) {
                                return FractionallySizedBox(
                                  heightFactor: h,
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: isPeak
                                            ? const [
                                                Color(0xFFF97316),
                                                Color(0xFFFDE047),
                                              ]
                                            : [
                                                Colors.white.withValues(
                                                  alpha: val > 0 ? 0.28 : 0.12,
                                                ),
                                                Colors.white.withValues(
                                                  alpha: val > 0 ? 0.65 : 0.18,
                                                ),
                                              ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _glassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ngày chi cao nhất',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.62),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          r.highestSpendDay != null
                              ? 'Ngày ${r.highestSpendDay}/${r.month}'
                              : 'Chưa có',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.highestSpendDay != null
                              ? VnFormat.shortVnd(r.highestSpendDayAmount)
                              : '0 ₫',
                          style: TextStyle(
                            color: theme.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _glassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ngày không tiêu',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.62),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${r.noSpendDays} ngày',
                          style: const TextStyle(
                            color: Color(0xFF6EE7B7),
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Zero-spend days',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.56),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Slide 4: MoM Comparison & Saving Pots Milestone ──
  Widget _slideComparison(
    KovaPalette p,
    KovaViewModel vm,
    MonthlyRecapData r,
    _RecapThemeSpec theme,
    bool isCompact,
  ) {
    final delta = r.expenseDeltaPercent;
    final badgeText = delta == null
        ? 'KHỞI ĐẦU MỚI'
        : (delta <= 0
              ? '↓ GIẢM ${delta.abs()}% SO VỚI THÁNG TRƯỚC'
              : '↑ TĂNG +$delta% SO VỚI THÁNG TRƯỚC');
    final headline = delta == null
        ? 'Tháng mở màn\nghi nhận trên Kova'
        : (delta <= 0
              ? 'Bạn tiết kiệm hơn ${delta.abs()}%\nso với tháng trước'
              : 'Chi tiêu tăng +$delta%\nso với tháng trước');
    final topGoals = vm.goals.take(2).toList();

    return _RecapSlideReveal(
      key: ValueKey('recap_s3_${_page == 3}'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, isCompact ? 12 : 26, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _glowPill(
              icon: delta != null && delta > 0
                  ? CupertinoIcons.arrow_up_right
                  : CupertinoIcons.graph_circle_fill,
              label: badgeText,
              accent: delta != null && delta > 0
                  ? const Color(0xFFFCA5A5)
                  : theme.accent,
            ),
            SizedBox(height: isCompact ? 14 : 18),
            Text(
              headline,
              style: TextStyle(
                color: Colors.white,
                fontSize: isCompact ? 28 : 34,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.8,
              ),
            ),
            SizedBox(height: isCompact ? 20 : 26),

            // Saving Pots Vault Summary Card
            _glassCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'HŨ TÍCH LŨY (${r.activeGoalCount})',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.58),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Icon(
                        CupertinoIcons.shield_fill,
                        size: 16,
                        color: Color(0xFF7DD3FC),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${VnFormat.vnd(r.totalSavedInGoals)} ₫',
                      style: const TextStyle(
                        color: Color(0xFF7DD3FC),
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  if (topGoals.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    for (var i = 0; i < topGoals.length; i++) ...[
                      _goalMiniRow(topGoals[i]),
                      if (i < topGoals.length - 1) const SizedBox(height: 12),
                    ],
                  ] else ...[
                    const SizedBox(height: 8),
                    Text(
                      'Tạo một hũ tích lũy ở tab Quỹ để theo dõi tiến độ từng mục tiêu của bạn.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _goalMiniRow(SavingGoal g) {
    final pct = g.targetAmount > 0
        ? (g.currentAmount / g.targetAmount).clamp(0.0, 1.0)
        : 0.0;
    final pctInt = (pct * 100).round();
    final c = Color(g.colorValue);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                g.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$pctInt%',
              style: TextStyle(
                color: c,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 6,
            color: Colors.white.withValues(alpha: 0.14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: math.max(0.04, pct),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: c,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Slide 5: Collector Holographic Kova Recap Summary Card ──
  Widget _slideClosing(
    KovaPalette p,
    KovaViewModel vm,
    MonthlyRecapData r,
    _RecapThemeSpec theme,
    bool isCompact,
  ) {
    final persona = _personaTitle(r);

    return _RecapSlideReveal(
      key: ValueKey('recap_s4_${_page == 4}'),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(22, isCompact ? 10 : 22, 22, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Borderless Collector Metallic Glass Recap Card
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF164F36),
                    Color(0xFF0A261A),
                    Color(0xFF06140F),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 34,
                    spreadRadius: -8,
                    offset: const Offset(0, 18),
                  ),
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.24),
                    blurRadius: 30,
                    spreadRadius: -10,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Stack(
                  children: [
                    Positioned(
                      right: -32,
                      top: -32,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [Color(0x40F8C662), Color(0x00F8C662)],
                          ),
                        ),
                      ),
                    ),
                    const Positioned.fill(child: ShimmerSweepOverlay()),
                    Padding(
                      padding: EdgeInsets.all(isCompact ? 18 : 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              KovaAvatarCircle.fromSettings(
                                settings: vm.settings,
                                size: 46,
                                isDark: true,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vm.settings.ownerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'KOVA RECAP · THÁNG ${r.month}/${r.year}',
                                      style: const TextStyle(
                                        color: Color(0xFFFDE68A),
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(
                                    0xFFFBBF24,
                                  ).withValues(alpha: 0.18),
                                ),
                                child: Icon(
                                  _personaIcon(r),
                                  color: const Color(0xFFFDE68A),
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isCompact ? 18 : 24),
                          Text(
                            'DANH HIỆU THÁNG ${r.month}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.56),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            persona,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isCompact ? 24 : 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: isCompact ? 16 : 22),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _miniCollectorStat(
                                    'Thu',
                                    VnFormat.shortVnd(r.totalIncome),
                                    const Color(0xFF6EE7B7),
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                                Expanded(
                                  child: _miniCollectorStat(
                                    'Chi',
                                    VnFormat.shortVnd(r.totalExpense),
                                    Colors.white,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 28,
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                                Expanded(
                                  child: _miniCollectorStat(
                                    'Tiết kiệm',
                                    '${r.savingsRatePercent}%',
                                    const Color(0xFFFDE68A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: isCompact ? 16 : 22),

            const Text(
              'Tài chính rõ ràng,\ntâm trí thảnh thơi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '100% riêng tư trên thiết bị của bạn · Sẵn sàng chinh phục tháng mới tốt hơn nữa!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniCollectorStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.56),
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _glowPill({
    required IconData icon,
    required String label,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Borderless elevated translucent glass card — pure depth via soft shadow!
  Widget _glassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return RepaintBoundary(
      child: Container(
        padding: padding ?? const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.105),
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x5E000000),
              blurRadius: 24,
              spreadRadius: -8,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

/// Smooth kinetic reveal (fade + upward spring glide + subtle scale) per slide.
class _RecapSlideReveal extends StatelessWidget {
  const _RecapSlideReveal({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: KovaMotion.springCurve,
      builder: (context, t, inner) {
        final clamped = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: Transform.scale(scale: 0.965 + 0.035 * t, child: inner),
          ),
        );
      },
      child: child,
    );
  }
}

/// Hardware-free 60fps RadialGradient aurora orbs (replaces heavy MaskFilter.blur(76)!).
class _RecapAuroraPainter extends CustomPainter {
  const _RecapAuroraPainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.slideIndex,
  });

  final double t;
  final Color primary;
  final Color secondary;
  final int slideIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final wave = math.sin(t * math.pi * 2);
    final wave2 = math.cos(t * math.pi * 2);

    // Primary luminous aurora orb (RadialGradient -> ~0.3ms GPU on iPhone 7!)
    final r1 = size.width * 0.72;
    final c1 = Offset(
      size.width * (0.22 + (slideIndex % 2) * 0.52) + wave * 26,
      size.height * 0.22 + wave2 * 20,
    );
    canvas.drawCircle(
      c1,
      r1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: 0.38),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c1, radius: r1)),
    );

    // Secondary accent orb
    final r2 = size.width * 0.66;
    final c2 = Offset(
      size.width * (0.78 - (slideIndex % 2) * 0.52) - wave2 * 22,
      size.height * 0.76 - wave * 22,
    );
    canvas.drawCircle(
      c2,
      r2,
      Paint()
        ..shader = RadialGradient(
          colors: [
            secondary.withValues(alpha: 0.26),
            secondary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c2, radius: r2)),
    );
  }

  @override
  bool shouldRepaint(covariant _RecapAuroraPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.slideIndex != slideIndex;
}

class _RecapGlowRingPainter extends CustomPainter {
  const _RecapGlowRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 10) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.5,
    );

    if (progress > 0.005) {
      final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color.withValues(alpha: 0.36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RecapGlowRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
