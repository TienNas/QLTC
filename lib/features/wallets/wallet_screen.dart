import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';
import 'wallet_provider.dart';

class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ví tiền'),
        actions: [
          IconButton(
            onPressed: () {
              ref.invalidate(walletListProvider);
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(walletListProvider);
        },
        child: walletsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Không thể tải danh sách ví.\n$error',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (wallets) {
            final totalBalance = wallets.fold<double>(
              0,
              (total, wallet) => total + wallet.currentBalance,
            );

            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _WalletSummaryCard(
                  totalBalance: totalBalance,
                  walletCount: wallets.length,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Danh sách ví',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (wallets.isEmpty)
                  const _EmptyWalletState()
                else
                  ...wallets.map((wallet) => _WalletCard(wallet: wallet)),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.go('/wallets/add');
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm ví'),
      ),
    );
  }
}

class _WalletSummaryCard extends StatelessWidget {
  const _WalletSummaryCard({
    required this.totalBalance,
    required this.walletCount,
  });

  final double totalBalance;
  final int walletCount;

  @override
  Widget build(BuildContext context) {
    final isNegative = totalBalance < 0;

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
            'Tổng số dư tất cả ví',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            formatVnd(totalBalance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$walletCount ví đang hoạt động',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _WalletCard extends ConsumerWidget {
  const _WalletCard({required this.wallet});

  final Wallet wallet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(walletRepositoryProvider);
    final typeName = repository.getWalletTypeName(wallet.type);
    final isNegative = wallet.currentBalance < 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _getWalletIcon(wallet.type),
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  typeName,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  formatVnd(wallet.currentBalance),
                  style: TextStyle(
                    color: isNegative
                        ? AppColors.expenseRed
                        : AppColors.primaryGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'edit') {
                context.go('/wallets/${wallet.id}/edit');
                return;
              }

              if (value == 'archive') {
                final shouldArchive = await showDialog<bool>(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: const Text('Ẩn ví này?'),
                      content: const Text(
                        'Ví sẽ không còn hiện trong danh sách chọn khi thêm giao dịch. Các giao dịch cũ vẫn được giữ lại.',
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
                          child: const Text('Ẩn ví'),
                        ),
                      ],
                    );
                  },
                );

                if (shouldArchive != true) return;

                try {
                  await ref
                      .read(walletRepositoryProvider)
                      .archiveWallet(wallet.id);

                  ref.invalidate(walletListProvider);

                  if (!context.mounted) return;

                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Đã ẩn ví.')));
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
              }
            },
            itemBuilder: (context) {
              return const [
                PopupMenuItem(value: 'edit', child: Text('Sửa ví')),
                PopupMenuItem(value: 'archive', child: Text('Ẩn ví')),
              ];
            },
          ),
        ],
      ),
    );
  }

  IconData _getWalletIcon(String type) {
    switch (type) {
      case 'cash':
        return Icons.payments_rounded;
      case 'bank':
        return Icons.account_balance_rounded;
      case 'e_wallet':
        return Icons.phone_android_rounded;
      case 'saving':
        return Icons.savings_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }
}

class _EmptyWalletState extends StatelessWidget {
  const _EmptyWalletState();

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
            Icons.account_balance_wallet_rounded,
            size: 48,
            color: AppColors.primaryGreen,
          ),
          SizedBox(height: 16),
          Text(
            'Chưa có ví tiền',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Tạo ví đầu tiên để bắt đầu quản lý dòng tiền.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
