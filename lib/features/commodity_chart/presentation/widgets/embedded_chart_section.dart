import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import 'tradingview_widget.dart';

/// Widget Chart TradingView yang disematkan di dalam fitur Konsep Transaksi
/// (Pivot Point & Konsep Nest), ditempatkan di bawah input field dan di atas
/// hasil perhitungan.
class EmbeddedChartSection extends StatefulWidget {
  const EmbeddedChartSection({super.key});

  @override
  State<EmbeddedChartSection> createState() => _EmbeddedChartSectionState();
}

class _EmbeddedChartSectionState extends State<EmbeddedChartSection> {
  bool _isExpanded = true;
  int _selectedIndex = 0;

  static const List<_ChartInstrument> _instruments = [
    _ChartInstrument(label: 'Gold (XAU)', tvSymbol: AppConstants.symbolGold),
    _ChartInstrument(label: 'Hang Seng (HKK)', tvSymbol: AppConstants.symbolHangSeng),
    _ChartInstrument(label: 'Nikkei (JPK)', tvSymbol: AppConstants.symbolNikkei),
    _ChartInstrument(label: 'Silver (XAG)', tvSymbol: AppConstants.symbolSilver),
    _ChartInstrument(label: 'Oil', tvSymbol: AppConstants.symbolOil),
  ];

  @override
  Widget build(BuildContext context) {
    final selected = _instruments[_selectedIndex];

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          if (!context.isDarkMode)
            BoxShadow(
              color: Colors.black.withAlpha(8),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER COLLAPSIBLE ────────────────────────────────────────
          InkWell(
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(18),
              bottom: Radius.circular(_isExpanded ? 0 : 18),
            ),
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.candlestick_chart_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Chart Pergerakan Harga',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          selected.label,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isExpanded)
                    GestureDetector(
                      onTap: () async {
                        final url = Uri.parse(
                          'https://www.tradingview.com/chart/?symbol=${selected.tvSymbol}',
                        );
                        await launchUrl(url, mode: LaunchMode.externalApplication);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: context.chipBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 12,
                              color: context.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Full',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (_isExpanded) ...[
            Divider(height: 1, color: context.dividerColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _instruments.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, index) {
                    final item = _instruments[index];
                    final isSelected = index == _selectedIndex;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedIndex = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : context.chipBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : context.borderColor,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : context.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: TradingViewWidget(
                  symbol: selected.tvSymbol,
                  height: 300,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChartInstrument {
  const _ChartInstrument({required this.label, required this.tvSymbol});
  final String label;
  final String tvSymbol;
}
