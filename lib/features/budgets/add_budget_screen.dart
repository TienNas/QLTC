import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/money_input_formatter.dart';
import '../../data/local/app_database.dart';
import '../../providers/repository_providers.dart';
import 'budget_provider.dart';

class AddBudgetScreen extends ConsumerStatefulWidget {
  const AddBudgetScreen({super.key});

  @override
  ConsumerState<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends ConsumerState<AddBudgetScreen> {
  final _amountController = TextEditingController();

  List<Category> _categories = [];
  Category? _selectedCategory;

  DateTime _selectedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final repository = ref.read(budgetRepositoryProvider);
    final categories = await repository.getExpenseCategories();

    if (!mounted) return;

    setState(() {
      _categories = categories;
      _selectedCategory = categories.isNotEmpty ? categories.first : null;
      _isLoading = false;
    });
  }

  Future<void> _pickMonth() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Chọn tháng ngân sách',
    );

    if (pickedDate == null) return;

    setState(() {
      _selectedMonth = DateTime(pickedDate.year, pickedDate.month, 1);
    });
  }

  Future<void> _saveBudget() async {
    final amountText = _amountController.text
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '');

    final amount = double.tryParse(amountText);

    if (_selectedCategory == null) {
      _showMessage('Vui lòng chọn danh mục.');
      return;
    }

    if (amount == null || amount <= 0) {
      _showMessage('Vui lòng nhập hạn mức hợp lệ.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(budgetRepositoryProvider)
          .createBudget(
            categoryId: _selectedCategory!.id,
            month: _selectedMonth,
            amountLimit: amount,
          );

      ref.read(selectedBudgetMonthProvider.notifier).state = _selectedMonth;
      ref.invalidate(budgetOverviewProvider);

      if (!mounted) return;

      _showMessage('Đã tạo ngân sách.');
      context.go('/budgets');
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
      appBar: AppBar(title: const Text('Thêm ngân sách')),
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
                      Icon(Icons.info_rounded, color: AppColors.primaryGreen),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Ngân sách chỉ áp dụng cho danh mục chi tiêu. Khi bạn thêm giao dịch chi, app sẽ tự tính đã dùng bao nhiêu ngân sách.',
                          style: TextStyle(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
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
                InkWell(
                  onTap: _pickMonth,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Tháng áp dụng',
                      border: OutlineInputBorder(),
                    ),
                    child: Text(
                      'Tháng ${_selectedMonth.month}/${_selectedMonth.year}',
                    ),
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
                    labelText: 'Hạn mức ngân sách',
                    hintText: '0',
                    suffixText: 'đ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveBudget,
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
                            'Tạo ngân sách',
                            style: TextStyle(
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
