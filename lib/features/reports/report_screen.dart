import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../repositories/report_repository.dart';
import 'report_provider.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedReportMonthProvider);
    final reportAsync = ref.watch(monthlyReportProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Báo cáo'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(monthlyReportProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(monthlyReportProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _MonthSelector(
              selectedMonth: selectedMonth,
              onPrevious: () {
                ref.read(selectedReportMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month - 1,
                  1,
                );
              },
              onNext: () {
                ref.read(selectedReportMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month + 1,
                  1,
                );
              },
            ),
            const SizedBox(height: 20),
            reportAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Text(
                    'Không thể tải báo cáo.\n$error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (report) {
                if (report.isEmpty) {
                  return const _EmptyReportState();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReportSummaryCard(report: report),
                    const SizedBox(height: 20),
                    const Text(
                      'Chi tiêu theo danh mục',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (report.categorySpendings.isEmpty)
                      const _SimpleEmptyCard(
                        text: 'Chưa có khoản chi nào trong tháng này.',
                      )
                    else
                      _CategoryPieChart(items: report.categorySpendings),
                    const SizedBox(height: 20),
                    if (report.categorySpendings.isNotEmpty)
                      ...report.categorySpendings
                          .take(6)
                          .map((item) => _CategorySpendingCard(item: item)),
                    const SizedBox(height: 20),
                    const Text(
                      'Chi tiêu theo ngày',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DailyExpenseChart(items: report.dailyExpenses),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              'Tháng ${selectedMonth.month}/${selectedMonth.year}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _ReportSummaryCard extends StatelessWidget {
  const _ReportSummaryCard({required this.report});

  final MonthlyReportData report;

  @override
  Widget build(BuildContext context) {
    final isNegative = report.netAmount < 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isNegative ? AppColors.expenseRed : AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kết quả tài chính tháng',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            formatVnd(report.netAmount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isNegative
                ? 'Tháng này chi tiêu đang cao hơn thu nhập.'
                : 'Tháng này thu nhập đang cao hơn chi tiêu.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _SummaryMiniText(
                  label: 'Thu nhập',
                  value: formatVnd(report.totalIncome),
                ),
              ),
              Expanded(
                child: _SummaryMiniText(
                  label: 'Chi tiêu',
                  value: formatVnd(report.totalExpense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniText extends StatelessWidget {
  const _SummaryMiniText({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _CategoryPieChart extends StatelessWidget {
  const _CategoryPieChart({required this.items});

  final List<CategorySpendingItem> items;

  static const List<Color> _chartColors = [
    AppColors.primaryGreen,
    AppColors.expenseRed,
    AppColors.warningOrange,
    AppColors.savingBlue,
    AppColors.darkGreen,
    Color(0xFF9B5DE5),
  ];

  @override
  Widget build(BuildContext context) {
    final displayItems = items.take(6).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 220,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 48,
                sections: displayItems.asMap().entries.map((entry) {
                  final index = entry.key;
                  final item = entry.value;
                  final color = _chartColors[index % _chartColors.length];

                  return PieChartSectionData(
                    color: color,
                    value: item.amount,
                    radius: 58,
                    title:
                        '${(item.percentage * 100).clamp(0, 100).toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Column(
            children: displayItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final color = _chartColors[index % _chartColors.length];

              return _ChartLegendItem(
                color: color,
                name: item.categoryName,
                amount: formatVnd(item.amount),
                percentage:
                    '${(item.percentage * 100).clamp(0, 100).toStringAsFixed(1)}%',
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _ChartLegendItem extends StatelessWidget {
  const _ChartLegendItem({
    required this.color,
    required this.name,
    required this.amount,
    required this.percentage,
  });

  final Color color;
  final String name;
  final String amount;
  final String percentage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '$percentage · $amount',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySpendingCard extends StatelessWidget {
  const _CategorySpendingCard({required this.item});

  final CategorySpendingItem item;

  @override
  Widget build(BuildContext context) {
    final percentageText =
        '${(item.percentage * 100).clamp(0, 100).toStringAsFixed(1)}%';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.expenseRed.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.pie_chart_rounded,
              color: AppColors.expenseRed,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoryName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  percentageText,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatVnd(item.amount),
            style: const TextStyle(
              color: AppColors.expenseRed,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyExpenseChart extends StatelessWidget {
  const _DailyExpenseChart({required this.items});

  final List<DailyExpenseItem> items;

  @override
  Widget build(BuildContext context) {
    final maxAmount = items.fold<double>(
      0,
      (max, item) => item.amount > max ? item.amount : max,
    );

    if (maxAmount <= 0) {
      return const _SimpleEmptyCard(
        text: 'Chưa có dữ liệu chi tiêu theo ngày.',
      );
    }

    return Container(
      height: 240,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(22),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxAmount * 1.2,
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(show: false),
          barTouchData: BarTouchData(enabled: true),
          barGroups: items.map((item) {
            return BarChartGroupData(
              x: item.day,
              barRods: [
                BarChartRodData(
                  toY: item.amount,
                  width: 7,
                  borderRadius: BorderRadius.circular(8),
                  color: AppColors.primaryGreen,
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _SimpleEmptyCard extends StatelessWidget {
  const _SimpleEmptyCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: const TextStyle(color: AppColors.textSecondary)),
    );
  }
}

class _EmptyReportState extends StatelessWidget {
  const _EmptyReportState();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              size: 34,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Chưa có dữ liệu báo cáo',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Thêm giao dịch thu hoặc chi để xem thống kê tài chính theo tháng.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
