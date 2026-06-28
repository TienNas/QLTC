import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/money_input_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';
import 'bill_provider.dart';

class AddBillScreen extends ConsumerStatefulWidget {
  const AddBillScreen({super.key});

  @override
  ConsumerState<AddBillScreen> createState() => _AddBillScreenState();
}

class _AddBillScreenState extends ConsumerState<AddBillScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  List<Category> _categories = [];
  List<Wallet> _wallets = [];

  Category? _selectedCategory;
  Wallet? _selectedWallet;

  DateTime _dueDate = DateTime.now();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final repository = ref.read(billRepositoryProvider);

    final categories = await repository.getExpenseCategories();
    final wallets = await repository.getActiveWallets();

    if (!mounted) return;

    setState(() {
      _categories = categories;
      _wallets = wallets;
      _selectedCategory = categories.isNotEmpty ? categories.first : null;
      _selectedWallet = wallets.isNotEmpty ? wallets.first : null;
      _isLoading = false;
    });
  }

  Future<void> _pickDueDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    setState(() {
      _dueDate = pickedDate;
    });
  }

  Future<void> _saveBill() async {
    final title = _titleController.text.trim();

    final amountText = _amountController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '');

    final amount = double.tryParse(amountText);

    if (title.isEmpty) {
      _showMessage('Vui lòng nhập tên hóa đơn.');
      return;
    }

    if (amount == null || amount <= 0) {
      _showMessage('Vui lòng nhập số tiền hợp lệ.');
      return;
    }

    if (_selectedCategory == null) {
      _showMessage('Vui lòng chọn danh mục.');
      return;
    }

    if (_selectedWallet == null) {
      _showMessage('Vui lòng chọn ví thanh toán.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(billRepositoryProvider)
          .createBill(
            title: title,
            amount: amount,
            dueDate: _dueDate,
            categoryId: _selectedCategory!.id,
            walletId: _selectedWallet!.id,
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
          );

      ref.read(selectedBillMonthProvider.notifier).state = DateTime(
        _dueDate.year,
        _dueDate.month,
        1,
      );

      ref.invalidate(billListProvider);

      if (!mounted) return;

      _showMessage('Đã tạo hóa đơn.');
      context.go('/bills');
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thêm hóa đơn')),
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
                  child: const Row(
                    children: [
                      Icon(
                        Icons.event_note_rounded,
                        color: AppColors.primaryGreen,
                        size: 34,
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Khi thanh toán hóa đơn, app sẽ tự tạo một giao dịch chi và trừ số dư ví tương ứng.',
                          style: TextStyle(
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
                  controller: _titleController,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tên hóa đơn',
                    hintText: 'Ví dụ: Tiền điện, tiền nước, internet...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [MoneyInputFormatter()],
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Số tiền',
                    hintText: '0',
                    suffixText: 'đ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _pickDueDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Ngày đến hạn',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      '${_dueDate.day}/${_dueDate.month}/${_dueDate.year}',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Category>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Danh mục chi tiêu',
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
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Wallet>(
                  initialValue: _selectedWallet,
                  decoration: const InputDecoration(
                    labelText: 'Ví thanh toán',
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
                TextField(
                  controller: _noteController,
                  keyboardType: TextInputType.text,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú',
                    hintText: 'Ví dụ: mã khách hàng, kỳ thanh toán...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveBill,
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
                        : const Text(
                            'Tạo hóa đơn',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
