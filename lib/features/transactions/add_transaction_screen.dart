import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/money_input_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.transactionId});

  final int? transactionId;

  bool get isEditMode => transactionId != null;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _otherReasonController = TextEditingController();

  String _type = 'expense';
  DateTime _selectedDate = DateTime.now();

  List<Wallet> _wallets = [];
  List<Category> _categories = [];

  Wallet? _selectedWallet;
  Category? _selectedCategory;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _otherReasonController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
    });

    final repository = ref.read(transactionRepositoryProvider);

    if (widget.isEditMode) {
      final detail = await repository.getTransactionDetail(
        widget.transactionId!,
      );
      final transaction = detail.transaction;

      _type = transaction.type;
      _selectedDate = transaction.transactionDate;
      _amountController.text = _formatInputAmount(transaction.amount);
      _parseNoteForEdit(transaction.note);

      final wallets = await repository.getActiveWallets();
      final categories = await repository.getCategoriesByType(_type);

      if (!mounted) return;

      setState(() {
        _wallets = wallets;
        _categories = categories;
        _selectedWallet = wallets
            .where((wallet) => wallet.id == transaction.walletId)
            .cast<Wallet?>()
            .firstOrNull;
        _selectedCategory = categories
            .where((category) => category.id == transaction.categoryId)
            .cast<Category?>()
            .firstOrNull;

        _selectedWallet ??= wallets.isNotEmpty ? wallets.first : null;
        _selectedCategory ??= categories.isNotEmpty ? categories.first : null;

        _isLoading = false;
      });

      return;
    }

    final wallets = await repository.getActiveWallets();
    final categories = await repository.getCategoriesByType(_type);

    if (!mounted) return;

    setState(() {
      _wallets = wallets;
      _categories = categories;
      _selectedWallet = wallets.isNotEmpty ? wallets.first : null;
      _selectedCategory = categories.isNotEmpty ? categories.first : null;
      _isLoading = false;
    });
  }

  void _parseNoteForEdit(String? note) {
    if (note == null || note.trim().isEmpty) return;

    final lines = note.split('\n');

    for (final line in lines) {
      final trimmed = line.trim();

      if (trimmed.toLowerCase().startsWith('lý do:')) {
        _otherReasonController.text = trimmed
            .replaceFirst(RegExp(r'Lý do:\s*'), '')
            .trim();
      } else if (trimmed.toLowerCase().startsWith('ghi chú:')) {
        _noteController.text = trimmed
            .replaceFirst(RegExp(r'Ghi chú:\s*'), '')
            .trim();
      } else {
        _noteController.text = trimmed;
      }
    }
  }

  Future<void> _changeType(String type) async {
    if (_type == type) return;

    setState(() {
      _type = type;
      _selectedCategory = null;
      _categories = [];
      _otherReasonController.clear();
      _isLoading = true;
    });

    final repository = ref.read(transactionRepositoryProvider);
    final categories = await repository.getCategoriesByType(type);

    if (!mounted) return;

    setState(() {
      _categories = categories;
      _selectedCategory = categories.isNotEmpty ? categories.first : null;
      _isLoading = false;
    });
  }

  Future<void> _saveTransaction() async {
    final amountText = _amountController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '');

    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      _showMessage('Vui lòng nhập số tiền hợp lệ.');
      return;
    }

    if (_selectedWallet == null) {
      _showMessage('Vui lòng chọn ví tiền.');
      return;
    }

    if (_selectedCategory == null) {
      _showMessage('Vui lòng chọn danh mục.');
      return;
    }

    final isOtherCategory = _selectedCategory?.name.toLowerCase() == 'khác';

    if (isOtherCategory && _otherReasonController.text.trim().isEmpty) {
      _showMessage('Vui lòng nhập lý do cho danh mục Khác.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final repository = ref.read(transactionRepositoryProvider);

      if (widget.isEditMode) {
        await repository.updateTransaction(
          transactionId: widget.transactionId!,
          type: _type,
          amount: amount,
          categoryId: _selectedCategory!.id,
          walletId: _selectedWallet!.id,
          transactionDate: _selectedDate,
          note: _buildTransactionNote(),
        );
      } else {
        await repository.addTransaction(
          type: _type,
          amount: amount,
          categoryId: _selectedCategory!.id,
          walletId: _selectedWallet!.id,
          transactionDate: _selectedDate,
          note: _buildTransactionNote(),
        );
      }

      if (!mounted) return;

      _showMessage(
        widget.isEditMode ? 'Đã cập nhật giao dịch.' : 'Đã lưu giao dịch.',
      );

      context.go('/dashboard');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Không thể lưu giao dịch. Vui lòng thử lại.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String? _buildTransactionNote() {
    final note = _noteController.text.trim();
    final otherReason = _otherReasonController.text.trim();

    final isOtherCategory = _selectedCategory?.name.toLowerCase() == 'khác';

    if (isOtherCategory && otherReason.isNotEmpty && note.isNotEmpty) {
      return 'Lý do: $otherReason\nGhi chú: $note';
    }

    if (isOtherCategory && otherReason.isNotEmpty) {
      return 'Lý do: $otherReason';
    }

    if (note.isNotEmpty) {
      return note;
    }

    return null;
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

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isExpense = _type == 'expense';
    final isOtherCategory = _selectedCategory?.name.toLowerCase() == 'khác';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Sửa giao dịch' : 'Thêm giao dịch'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TypeButton(
                          title: 'Chi',
                          isSelected: isExpense,
                          onTap: () => _changeType('expense'),
                        ),
                      ),
                      Expanded(
                        child: _TypeButton(
                          title: 'Thu',
                          isSelected: !isExpense,
                          onTap: () => _changeType('income'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [MoneyInputFormatter()],
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Số tiền',
                    hintText: '0',
                    suffixText: 'đ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Category>(
                  key: ValueKey(
                    'category_${_type}_${_selectedCategory?.id ?? 0}',
                  ),
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Danh mục',
                    border: OutlineInputBorder(),
                  ),
                  items: _categories.map((category) {
                    return DropdownMenuItem<Category>(
                      value: category,
                      child: Text(category.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value;

                      if (value?.name.toLowerCase() != 'khác') {
                        _otherReasonController.clear();
                      }
                    });
                  },
                ),
                if (isOtherCategory) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _otherReasonController,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.none,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Lý do tiêu tiền',
                      hintText:
                          'Ví dụ: mua sách, ăn sáng, chi ngoài kế hoạch...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                DropdownButtonFormField<Wallet>(
                  key: ValueKey('wallet_${_selectedWallet?.id ?? 0}'),
                  initialValue: _selectedWallet,
                  decoration: const InputDecoration(
                    labelText: 'Ví tiền',
                    border: OutlineInputBorder(),
                  ),
                  items: _wallets.map((wallet) {
                    return DropdownMenuItem<Wallet>(
                      value: wallet,
                      child: Text(wallet.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedWallet = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Ngày giao dịch',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _noteController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.none,
                  enableSuggestions: false,
                  autocorrect: false,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú',
                    hintText: 'Ví dụ: ăn trưa, lương tháng, mua sách...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveTransaction,
                    style: FilledButton.styleFrom(
                      backgroundColor: isExpense
                          ? AppColors.expenseRed
                          : AppColors.primaryGreen,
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
                            widget.isEditMode
                                ? 'Cập nhật giao dịch'
                                : 'Lưu giao dịch',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  const _TypeButton({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
