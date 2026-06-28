import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../repositories/transaction_repository.dart';
import 'transaction_provider.dart';

class TransactionListScreen extends ConsumerWidget {
  const TransactionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionListProvider);
    final typeFilter = ref.watch(transactionTypeFilterProvider);
    final dateFilter = ref.watch(transactionDateFilterProvider);
    final searchQuery = ref.watch(transactionSearchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Giao dịch'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(transactionListProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(transactionListProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _SearchBox(
              searchQuery: searchQuery,
              onChanged: (value) {
                ref.read(transactionSearchQueryProvider.notifier).state = value
                    .trim();
              },
              onClear: () {
                ref.read(transactionSearchQueryProvider.notifier).state = '';
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Loại giao dịch',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TypeFilterChip(
                  label: 'Tất cả',
                  selected: typeFilter == TransactionTypeFilter.all,
                  onSelected: () {
                    ref.read(transactionTypeFilterProvider.notifier).state =
                        TransactionTypeFilter.all;
                  },
                ),
                _TypeFilterChip(
                  label: 'Thu',
                  selected: typeFilter == TransactionTypeFilter.income,
                  onSelected: () {
                    ref.read(transactionTypeFilterProvider.notifier).state =
                        TransactionTypeFilter.income;
                  },
                ),
                _TypeFilterChip(
                  label: 'Chi',
                  selected: typeFilter == TransactionTypeFilter.expense,
                  onSelected: () {
                    ref.read(transactionTypeFilterProvider.notifier).state =
                        TransactionTypeFilter.expense;
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Thời gian',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _DateFilterChip(
                  label: 'Tất cả',
                  selected: dateFilter == TransactionDateFilter.all,
                  onSelected: () {
                    ref.read(transactionDateFilterProvider.notifier).state =
                        TransactionDateFilter.all;
                  },
                ),
                _DateFilterChip(
                  label: 'Hôm nay',
                  selected: dateFilter == TransactionDateFilter.today,
                  onSelected: () {
                    ref.read(transactionDateFilterProvider.notifier).state =
                        TransactionDateFilter.today;
                  },
                ),
                _DateFilterChip(
                  label: 'Tháng này',
                  selected: dateFilter == TransactionDateFilter.thisMonth,
                  onSelected: () {
                    ref.read(transactionDateFilterProvider.notifier).state =
                        TransactionDateFilter.thisMonth;
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            transactionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: Text(
                    'Không thể tải danh sách giao dịch.\n$error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return _EmptyTransactionState(
                    hasSearchQuery: searchQuery.trim().isNotEmpty,
                  );
                }

                final groupedItems = _groupTransactionsByDate(items);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: groupedItems.entries.map((entry) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 10),
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        ...entry.value.map(
                          (item) => _TransactionCard(item: item),
                        ),
                      ],
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/transactions/add');
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Map<String, List<TransactionListItem>> _groupTransactionsByDate(
    List<TransactionListItem> items,
  ) {
    final grouped = <String, List<TransactionListItem>>{};

    for (final item in items) {
      final date = item.transaction.transactionDate;
      final key = _formatDateHeader(date);

      grouped.putIfAbsent(key, () => []);
      grouped[key]!.add(item);
    }

    return grouped;
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final transactionDay = DateTime(date.year, date.month, date.day);

    if (transactionDay == today) {
      return 'Hôm nay';
    }

    final yesterday = today.subtract(const Duration(days: 1));

    if (transactionDay == yesterday) {
      return 'Hôm qua';
    }

    return '${date.day}/${date.month}/${date.year}';
  }
}

class _SearchBox extends StatelessWidget {
  const _SearchBox({
    required this.searchQuery,
    required this.onChanged,
    required this.onClear,
  });

  final String searchQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: TextEditingController(text: searchQuery)
        ..selection = TextSelection.collapsed(offset: searchQuery.length),
      onChanged: onChanged,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Tìm theo ghi chú, danh mục, ví tiền...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: searchQuery.isEmpty
            ? null
            : IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: AppColors.cardWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primaryGreen,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primaryGreen : Colors.transparent,
        ),
      ),
    );
  }
}

class _DateFilterChip extends StatelessWidget {
  const _DateFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.darkGreen,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.darkGreen : Colors.transparent,
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.item});

  final TransactionListItem item;

  @override
  Widget build(BuildContext context) {
    final transaction = item.transaction;
    final isIncome = transaction.type == 'income';
    final amountColor = isIncome
        ? AppColors.primaryGreen
        : AppColors.expenseRed;

    final title = _getTransactionTitle(item);

    return InkWell(
      onTap: () {
        context.push('/transactions/${item.transaction.id}');
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: amountColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isIncome
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: amountColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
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
            const SizedBox(width: 8),
            Text(
              '${isIncome ? '+' : '-'}${formatVnd(transaction.amount)}',
              style: TextStyle(
                color: amountColor,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTransactionTitle(TransactionListItem item) {
    final note = item.transaction.note?.trim();

    if (note == null || note.isEmpty) {
      return item.categoryName;
    }

    final firstLine = note.split('\n').first.trim();

    if (firstLine.toLowerCase().startsWith('lý do:')) {
      return firstLine.replaceFirst(RegExp(r'Lý do:\s*'), '').trim();
    }

    if (firstLine.toLowerCase().startsWith('ghi chú:')) {
      return firstLine.replaceFirst(RegExp(r'Ghi chú:\s*'), '').trim();
    }

    return firstLine;
  }
}

class _EmptyTransactionState extends StatelessWidget {
  const _EmptyTransactionState({required this.hasSearchQuery});

  final bool hasSearchQuery;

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
            child: Icon(
              hasSearchQuery
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_rounded,
              size: 34,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasSearchQuery ? 'Không tìm thấy giao dịch' : 'Chưa có giao dịch',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasSearchQuery
                ? 'Thử đổi từ khóa hoặc bộ lọc thời gian/loại giao dịch.'
                : 'Thêm giao dịch đầu tiên để bắt đầu theo dõi thu chi.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
