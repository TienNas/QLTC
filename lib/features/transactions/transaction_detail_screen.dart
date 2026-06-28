import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/repository_providers.dart';

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({super.key, required this.transactionId});

  final int transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(transactionRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
        actions: [
          IconButton(
            onPressed: () {
              context.go('/transactions/$transactionId/edit');
            },
            icon: const Icon(Icons.edit_rounded),
          ),
        ],
      ),
      body: FutureBuilder(
        future: repository.getTransactionDetail(transactionId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Không thể tải giao dịch.'));
          }

          final item = snapshot.data!;
          final transaction = item.transaction;
          final isIncome = transaction.type == 'income';
          final amountColor = isIncome
              ? AppColors.primaryGreen
              : AppColors.expenseRed;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: amountColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isIncome ? 'Khoản thu' : 'Khoản chi',
                      style: TextStyle(
                        color: amountColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${isIncome ? '+' : '-'}${formatVnd(transaction.amount)}',
                      style: TextStyle(
                        color: amountColor,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _InfoTile(
                title: 'Danh mục',
                value: item.categoryName,
                icon: Icons.category_rounded,
              ),
              _InfoTile(
                title: 'Ví tiền',
                value: item.walletName,
                icon: Icons.account_balance_wallet_rounded,
              ),
              _InfoTile(
                title: 'Ngày giao dịch',
                value:
                    '${transaction.transactionDate.day}/${transaction.transactionDate.month}/${transaction.transactionDate.year}',
                icon: Icons.calendar_today_rounded,
              ),
              if (transaction.note != null &&
                  transaction.note!.trim().isNotEmpty)
                _InfoTile(
                  title: 'Ghi chú',
                  value: transaction.note!,
                  icon: Icons.notes_rounded,
                ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () {
                    context.go('/transactions/$transactionId/edit');
                  },
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Sửa giao dịch'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: () async {
                    final shouldDelete = await showDialog<bool>(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: const Text('Xóa giao dịch?'),
                          content: const Text(
                            'Giao dịch sẽ bị xóa và số dư ví sẽ được cập nhật lại. Bạn có chắc chắn muốn xóa không?',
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

                    await repository.deleteTransaction(transactionId);

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã xóa giao dịch.')),
                    );

                    context.go('/transactions');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.expenseRed,
                  ),
                  icon: const Icon(Icons.delete_rounded),
                  label: const Text('Xóa giao dịch'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primaryGreen),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
