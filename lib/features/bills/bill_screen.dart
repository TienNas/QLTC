import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/bill_repository.dart';
import 'bill_provider.dart';

class BillScreen extends ConsumerWidget {
  const BillScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedBillMonthProvider);
    final billsAsync = ref.watch(billListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hóa đơn'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(billListProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(billListProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _MonthSelector(
              selectedMonth: selectedMonth,
              onPrevious: () {
                ref.read(selectedBillMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month - 1,
                  1,
                );
              },
              onNext: () {
                ref.read(selectedBillMonthProvider.notifier).state = DateTime(
                  selectedMonth.year,
                  selectedMonth.month + 1,
                  1,
                );
              },
            ),
            const SizedBox(height: 20),
            billsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Text(
                    'Không thể tải hóa đơn.\n$error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return const _EmptyBillState();
                }

                final unpaidTotal = items
                    .where((item) => !item.bill.isPaid)
                    .fold<double>(0, (total, item) => total + item.bill.amount);

                final overdueCount = items
                    .where((item) => item.isOverdue)
                    .length;
                final paidCount = items
                    .where((item) => item.bill.isPaid)
                    .length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BillSummaryCard(
                      unpaidTotal: unpaidTotal,
                      overdueCount: overdueCount,
                      paidCount: paidCount,
                      totalCount: items.length,
                    ),
                    const SizedBox(height: 20),
                    ...items.map((item) => _BillCard(item: item)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.go('/bills/add');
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

class _BillSummaryCard extends StatelessWidget {
  const _BillSummaryCard({
    required this.unpaidTotal,
    required this.overdueCount,
    required this.paidCount,
    required this.totalCount,
  });

  final double unpaidTotal;
  final int overdueCount;
  final int paidCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final hasOverdue = overdueCount > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: hasOverdue ? AppColors.expenseRed : AppColors.primaryGreen,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cần thanh toán',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            formatVnd(unpaidTotal),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasOverdue
                ? '$overdueCount hóa đơn đã quá hạn.'
                : '$paidCount/$totalCount hóa đơn đã thanh toán.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _BillCard extends ConsumerWidget {
  const _BillCard({required this.item});

  final BillListItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bill = item.bill;
    final statusColor = bill.isPaid
        ? AppColors.primaryGreen
        : item.isOverdue
        ? AppColors.expenseRed
        : item.isDueSoon
        ? AppColors.warningOrange
        : AppColors.savingBlue;

    final statusText = bill.isPaid
        ? 'Đã thanh toán'
        : item.isOverdue
        ? 'Quá hạn'
        : item.isDueSoon
        ? 'Sắp đến hạn'
        : 'Chưa thanh toán';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withValues(alpha: 0.12),
                child: Icon(
                  bill.isPaid ? Icons.check_rounded : Icons.event_note_rounded,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.categoryName} · ${item.walletName}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatVnd(bill.amount),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hạn: ${bill.dueDate.day}/${bill.dueDate.month}/${bill.dueDate.year}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                statusText,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (!bill.isPaid) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final shouldDelete = await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Xóa hóa đơn?'),
                            content: const Text(
                              'Hóa đơn sẽ bị xóa khỏi danh sách. Giao dịch đã nhập sẽ không bị ảnh hưởng.',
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
                          .read(billRepositoryProvider)
                          .deleteBill(bill.id);
                      ref.invalidate(billListProvider);

                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã xóa hóa đơn.')),
                      );
                    },
                    child: const Text('Xóa'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final shouldPay = await showDialog<bool>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            title: const Text('Thanh toán hóa đơn?'),
                            content: Text(
                              'App sẽ tạo giao dịch chi ${formatVnd(bill.amount)} và trừ tiền từ ví ${item.walletName}.',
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
                                child: const Text('Thanh toán'),
                              ),
                            ],
                          );
                        },
                      );

                      if (shouldPay != true) return;

                      try {
                        await ref
                            .read(billRepositoryProvider)
                            .markBillAsPaid(bill.id);

                        ref.invalidate(billListProvider);

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Đã thanh toán hóa đơn.'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().replaceFirst('Exception: ', ''),
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Thanh toán'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyBillState extends StatelessWidget {
  const _EmptyBillState();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.event_note_rounded,
            size: 48,
            color: AppColors.primaryGreen,
          ),
          SizedBox(height: 16),
          Text(
            'Chưa có hóa đơn',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Thêm hóa đơn tiền điện, tiền nước, tiền mạng hoặc các khoản cần thanh toán.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
