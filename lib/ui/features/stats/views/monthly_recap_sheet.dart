import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/models/finance_models.dart';
import '../../../../domain/utils/vn_format.dart';
import '../../../core/state/kova_view_model.dart';
import '../../../core/theme/kova_theme.dart';

/// Spotify-Wrapped style interactive 5-card Monthly Financial Recap modal.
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

class _MonthlyRecapSheetState extends State<MonthlyRecapSheet> {
  final PageController _pageCtrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _goTo(int idx) {
    final target = idx.clamp(0, 4);
    if (target == _page) return;
    HapticFeedback.selectionClick();
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutQuart,
    );
  }

  Future<void> _shareSummary(MonthlyRecapData r) async {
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

  @override
  Widget build(BuildContext context) {
    final p = KovaThemeScope.of(context);
    final r = widget.viewModel.monthlyRecap;

    final gradients = [
      const [Color(0xFF064E3B), Color(0xFF022C22)],
      const [Color(0xFF312E81), Color(0xFF1E1B4B)],
      const [Color(0xFF7C2D12), Color(0xFF431407)],
      const [Color(0xFF0C4A6E), Color(0xFF082F49)],
      const [Color(0xFF14532D), Color(0xFF052E16)],
    ];

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.86,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradients[_page],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 48,
            offset: Offset(0, -12),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Progress segments
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: List.generate(5, (i) {
                  return Expanded(
                    child: Container(
                      height: 3.5,
                      margin: EdgeInsets.only(right: i == 4 ? 0 : 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: i <= _page
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'KOVA RECAP · THÁNG ${r.month}/${r.year}',
                    style: p.textStyle(
                      size: 11.5,
                      weight: FontWeight.w700,
                      letterSpacing: 1.2,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.14),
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

            // Swipeable Stories
            Expanded(
              child: PageView(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _slideOverview(p, r),
                  _slideTopCategory(p, r),
                  _slidePeakAndStreak(p, r),
                  _slideComparison(p, r),
                  _slideClosing(p, r),
                ],
              ),
            ),

            // Bottom Navigation Controls
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Row(
                children: [
                  if (_page > 0)
                    GestureDetector(
                      onTap: () => _goTo(_page - 1),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Center(
                          child: Icon(
                            CupertinoIcons.chevron_left,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: _page < 4
                          ? () => _goTo(_page + 1)
                          : () => _shareSummary(r),
                      child: Container(
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Center(
                          child: Text(
                            _page < 4 ? 'Tiếp theo' : 'Chia sẻ tổng kết',
                            style: const TextStyle(
                              color: Color(0xFF0B111C),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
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
    );
  }

  Widget _slideOverview(KovaPalette p, MonthlyRecapData r) {
    final badge = r.savingsRatePercent >= 30
        ? 'Bậc thầy tiết kiệm'
        : (r.savingsRatePercent >= 15
              ? 'Cân đối vững vàng'
              : (r.netSavings >= 0 ? 'Giữ nhịp ổn định' : 'Tháng chi mạnh tay'));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                color: Color(0xFF6EE7B7),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Tháng ${r.month} của bạn\ntrong ${r.transactionCount} giao dịch',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 26),
          _metricRow('Tổng thu nhập', '+${VnFormat.vnd(r.totalIncome)} ₫', const Color(0xFF6EE7B7)),
          const SizedBox(height: 14),
          _metricRow('Tổng chi tiêu', '−${VnFormat.vnd(r.totalExpense)} ₫', Colors.white),
          const SizedBox(height: 14),
          _metricRow(
            'Tiết kiệm ròng',
            '${VnFormat.signedVnd(r.netSavings)} (${r.savingsRatePercent}%)',
            r.netSavings >= 0 ? const Color(0xFF34D399) : const Color(0xFFFCA5A5),
          ),
        ],
      ),
    );
  }

  Widget _slideTopCategory(KovaPalette p, MonthlyRecapData r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'DANH MỤC CHI NHIỀU NHẤT',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            r.topCategoryName ?? 'Chưa có chi tiêu',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${VnFormat.vnd(r.topCategoryAmount)} ₫',
            style: const TextStyle(
              color: Color(0xFFA5B4FC),
              fontSize: 24,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (r.topMerchantName != null) ...[
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nơi bạn ghé chi nhiều nhất',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r.topMerchantName!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${r.topMerchantCount} lần · Tổng ${VnFormat.vnd(r.topMerchantAmount)} ₫',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _slidePeakAndStreak(KovaPalette p, MonthlyRecapData r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NHỊP CHI TIÊU TRONG THÁNG',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${r.withinDailyBudgetStreak} ngày',
            style: const TextStyle(
              color: Color(0xFFFDE68A),
              fontSize: 44,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'chuỗi ngày liên tiếp giữ đúng hạn mức',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                _metricRow(
                  'Ngày chi mạnh tay nhất',
                  r.highestSpendDay != null
                      ? 'Ngày ${r.highestSpendDay}/${r.month} · ${VnFormat.shortVnd(r.highestSpendDayAmount)}'
                      : 'Chưa có',
                  Colors.white,
                ),
                const SizedBox(height: 12),
                _metricRow(
                  'Ngày không tiêu đồng nào',
                  '${r.noSpendDays} ngày',
                  const Color(0xFF6EE7B7),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _slideComparison(KovaPalette p, MonthlyRecapData r) {
    final delta = r.expenseDeltaPercent;
    final headline = delta == null
        ? 'Tháng đầu tiên\nghi nhận trên Kova'
        : (delta <= 0
              ? 'Tiết kiệm hơn ${delta.abs()}%\nso với tháng trước'
              : 'Chi tăng +$delta%\nso với tháng trước');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SO VỚI THÁNG TRƯỚC & HŨ TÍCH LŨY',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            headline,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tổng tiền trong ${r.activeGoalCount} hũ tích lũy',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${VnFormat.vnd(r.totalSavedInGoals)} ₫',
                  style: const TextStyle(
                    color: Color(0xFF7DD3FC),
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _slideClosing(KovaPalette p, MonthlyRecapData r) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            CupertinoIcons.sparkles,
            color: Color(0xFF6EE7B7),
            size: 36,
          ),
          const SizedBox(height: 16),
          Text(
            'Tài chính rõ ràng,\ntâm trí thảnh thơi.',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Toàn bộ dữ liệu Tháng ${r.month}/${r.year} của bạn được lưu giữ 100% riêng tư trên thiết bị này. Sẵn sàng cho tháng tiếp theo tốt hơn nữa nhé!',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 14.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 13.5,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
