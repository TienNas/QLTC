import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/budget_repository.dart';
import 'budget_provider.dart';

class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedBudgetMonthProvider);
    final budgetAsync = ref.watch(budgetOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân sách'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(budgetOverviewProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(budgetOverviewProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _MonthSelector(
              selectedMonth: selectedMonth,
              onPrevious: () {
                ref.read(selectedBudgetMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month - 1,
                  1,
                );
              },
              onNext: () {
                ref.read(selectedBudgetMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month + 1,
                  1,
                );
              },
            ),
            const SizedBox(height: 20),
            budgetAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Text(
                    'Không thể tải ngân sách.\n$error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const _EmptyBudgetState();
                }

                final totalLimit = items.fold<double>(
                  0,
                  (total, item) => total + item.budget.amountLimit,
                );

                final totalSpent = items.fold<double>(
                  0,
                  (total, item) => total + item.spentAmount,
                );

                final totalRemaining = totalLimit - totalSpent;

                return Column(
                  children: [
                    _BudgetSummaryCard(
                      totalLimit: totalLimit,
                      totalSpent: totalSpent,
                      totalRemaining: totalRemaining,
                    ),
                    const SizedBox(height: 20),
                    ...items.map((item) => _BudgetItemCard(item: item)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.go('/budgets/add');
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm'),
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

class _BudgetSummaryCard extends StatelessWidget {
  const _BudgetSummaryCard({
    required this.totalLimit,
    required this.totalSpent,
    required this.totalRemaining,
  });

  final double totalLimit;
  final double totalSpent;
  final double totalRemaining;

  @override
  Widget build(BuildContext context) {
    final isExceeded = totalRemaining < 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isExceeded ? AppColors.expenseRed : AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tổng ngân sách tháng',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            formatVnd(totalLimit),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _SummaryMiniText(
                  label: 'Đã chi',
                  value: formatVnd(totalSpent),
                ),
              ),
              Expanded(
                child: _SummaryMiniText(
                  label: isExceeded ? 'Vượt mức' : 'Còn lại',
                  value: formatVnd(totalRemaining.abs()),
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

class _BudgetItemCard extends ConsumerWidget {
  const _BudgetItemCard({required this.item});

  final BudgetOverviewItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = item.progress.clamp(0.0, 1.0);
    final isExceeded = item.isExceeded;
    final isNearLimit = item.isNearLimit;

    final statusColor = isExceeded
        ? AppColors.expenseRed
        : isNearLimit
        ? AppColors.warningOrange
        : AppColors.primaryGreen;

    final statusText = isExceeded
        ? 'Đã vượt ngân sách'
        : isNearLimit
        ? 'Sắp chạm giới hạn'
        : 'Đang trong kiểm soát';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withValues(alpha: 0.12),
                child: Icon(Icons.pie_chart_rounded, color: statusColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.categoryName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value != 'delete') return;

                  final shouldDelete = await showDialog<bool>(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: const Text('Xóa ngân sách?'),
                        content: const Text(
                          'Ngân sách sẽ bị xóa khỏi tháng này. Giao dịch đã nhập sẽ không bị ảnh hưởng.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).pop(false);
                            },
                            child: const Text('Hủy'),
                          ),
                          FilledButton(
                            onPressed: () {
                              Navigator.of(context).pop(true);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.expenseRed,
                            ),
                            child: const Text('Xóa'),
                          ),
                        ],
                      );
                    },
                  );

                  if (shouldDelete != true) return;

                  await ref
                      .read(budgetRepositoryProvider)
                      .deleteBudget(item.budget.id);

                  ref.invalidate(budgetOverviewProvider);

                  if (!context.mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã xóa ngân sách.')),
                  );
                },
                itemBuilder: (context) {
                  return const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Text('Xóa ngân sách'),
                    ),
                  ];
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: progress,
            minHeight: 9,
            borderRadius: BorderRadius.circular(99),
            color: statusColor,
            backgroundColor: AppColors.lightGreen,
          ),
          const SizedBox(height: 12),
          Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Đã chi: ${formatVnd(item.spentAmount)}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                'Hạn mức: ${formatVnd(item.budget.amountLimit)}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyBudgetState extends StatelessWidget {
  const _EmptyBudgetState();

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
              Icons.savings_rounded,
              size: 34,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Chưa có ngân sách',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tạo ngân sách cho từng danh mục để kiểm soát chi tiêu tốt hơn.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
