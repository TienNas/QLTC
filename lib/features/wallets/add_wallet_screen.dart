import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/money_input_formatter.dart';
import '../../providers/repository_providers.dart';
import 'wallet_provider.dart';

class AddWalletScreen extends ConsumerStatefulWidget {
  const AddWalletScreen({super.key, this.walletId});

  final int? walletId;

  bool get isEditMode => walletId != null;

  @override
  ConsumerState<AddWalletScreen> createState() => _AddWalletScreenState();
}

class _AddWalletScreenState extends ConsumerState<AddWalletScreen> {
  final _nameController = TextEditingController();
  final _initialBalanceController = TextEditingController();

  String _selectedType = 'cash';

  bool _isLoading = false;
  bool _isSaving = false;

  final List<_WalletTypeOption> _walletTypes = const [
    _WalletTypeOption(
      value: 'cash',
      label: 'Tiền mặt',
      icon: Icons.payments_rounded,
    ),
    _WalletTypeOption(
      value: 'bank',
      label: 'Tài khoản ngân hàng',
      icon: Icons.account_balance_rounded,
    ),
    _WalletTypeOption(
      value: 'e_wallet',
      label: 'Ví điện tử',
      icon: Icons.phone_android_rounded,
    ),
    _WalletTypeOption(
      value: 'saving',
      label: 'Tiết kiệm',
      icon: Icons.savings_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();

    if (widget.isEditMode) {
      _loadWallet();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  Future<void> _loadWallet() async {
    setState(() {
      _isLoading = true;
    });

    final wallet = await ref
        .read(walletRepositoryProvider)
        .getWalletById(widget.walletId!);

    if (!mounted) return;

    setState(() {
      _nameController.text = wallet.name;
      _selectedType = wallet.type;
      _initialBalanceController.text = _formatInputAmount(
        wallet.initialBalance,
      );
      _isLoading = false;
    });
  }

  Future<void> _saveWallet() async {
    final name = _nameController.text.trim();

    final initialBalanceText = _initialBalanceController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '');

    final initialBalance = double.tryParse(initialBalanceText) ?? 0;

    if (name.isEmpty) {
      _showMessage('Vui lòng nhập tên ví.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final repository = ref.read(walletRepositoryProvider);

      if (widget.isEditMode) {
        await repository.updateWallet(
          walletId: widget.walletId!,
          name: name,
          type: _selectedType,
        );
      } else {
        await repository.createWallet(
          name: name,
          type: _selectedType,
          initialBalance: initialBalance,
        );
      }

      ref.invalidate(walletListProvider);

      if (!mounted) return;

      _showMessage(widget.isEditMode ? 'Đã cập nhật ví.' : 'Đã tạo ví mới.');

      context.go('/wallets');
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _formatInputAmount(num value) {
    final digits = value.round().toString();

    return digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final selectedType = _walletTypes.firstWhere(
      (item) => item.value == _selectedType,
      orElse: () => _walletTypes.first,
    );

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditMode ? 'Sửa ví' : 'Thêm ví')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selectedType.icon,
                        color: AppColors.primaryGreen,
                        size: 34,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          widget.isEditMode
                              ? 'Bạn có thể sửa tên và loại ví. Số dư ví được cập nhật tự động theo giao dịch.'
                              : 'Tạo ví để tách riêng tiền mặt, tài khoản ngân hàng, ví điện tử hoặc tiền tiết kiệm.',
                          style: const TextStyle(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Tên ví',
                    hintText: 'Ví dụ: Tiền mặt, Vietcombank, MoMo...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Loại ví',
                    border: OutlineInputBorder(),
                  ),
                  items: _walletTypes.map((item) {
                    return DropdownMenuItem<String>(
                      value: item.value,
                      child: Row(
                        children: [
                          Icon(
                            item.icon,
                            size: 20,
                            color: AppColors.primaryGreen,
                          ),
                          const SizedBox(width: 10),
                          Text(item.label),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedType = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _initialBalanceController,
                  enabled: !widget.isEditMode,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [MoneyInputFormatter()],
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.isEditMode
                        ? 'Số dư ban đầu'
                        : 'Số dư ban đầu',
                    hintText: '0',
                    suffixText: 'đ',
                    border: const OutlineInputBorder(),
                    helperText: widget.isEditMode
                        ? 'Không sửa trực tiếp số dư để tránh lệch lịch sử giao dịch.'
                        : 'Có thể để trống nếu ví bắt đầu từ 0đ.',
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveWallet,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.isEditMode ? 'Cập nhật ví' : 'Tạo ví',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _WalletTypeOption {
  const _WalletTypeOption({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;
}
