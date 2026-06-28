import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/repository_providers.dart';
import 'category_provider.dart';

class AddCategoryScreen extends ConsumerStatefulWidget {
  const AddCategoryScreen({super.key, this.categoryId});

  final int? categoryId;

  bool get isEditMode => categoryId != null;

  @override
  ConsumerState<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends ConsumerState<AddCategoryScreen> {
  final _nameController = TextEditingController();

  String _selectedType = 'expense';

  bool _isLoading = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    if (widget.isEditMode) {
      _loadCategory();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadCategory() async {
    setState(() {
      _isLoading = true;
    });

    final category = await ref
        .read(categoryRepositoryProvider)
        .getCategoryById(widget.categoryId!);

    if (!mounted) return;

    setState(() {
      _nameController.text = category.name;
      _selectedType = category.type;
      _isLoading = false;
    });
  }

  Future<void> _saveCategory() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage('Vui lòng nhập tên danh mục.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final repository = ref.read(categoryRepositoryProvider);

      if (widget.isEditMode) {
        await repository.updateCategory(
          categoryId: widget.categoryId!,
          name: name,
          type: _selectedType,
        );
      } else {
        await repository.createCategory(name: name, type: _selectedType);
      }

      ref.read(selectedCategoryTypeProvider.notifier).state = _selectedType;
      ref.invalidate(categoryListProvider);

      if (!mounted) return;

      _showMessage(
        widget.isEditMode ? 'Đã cập nhật danh mục.' : 'Đã tạo danh mục.',
      );

      context.go('/categories');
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
    final isExpense = _selectedType == 'expense';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Sửa danh mục' : 'Thêm danh mục'),
      ),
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
                        isExpense
                            ? Icons.remove_circle_rounded
                            : Icons.add_circle_rounded,
                        color: isExpense
                            ? AppColors.expenseRed
                            : AppColors.primaryGreen,
                        size: 34,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          widget.isEditMode
                              ? 'Cập nhật tên hoặc loại danh mục. Giao dịch cũ vẫn được giữ lại.'
                              : 'Tạo danh mục riêng để theo dõi dòng tiền đúng thói quen cá nhân.',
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
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Tên danh mục',
                    hintText: 'Ví dụ: Cà phê, Du lịch, Con cái...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Loại danh mục',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem<String>(
                      value: 'expense',
                      child: Text('Chi tiêu'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'income',
                      child: Text('Thu nhập'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedType = value;
                    });
                  },
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _isSaving ? null : _saveCategory,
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
                            widget.isEditMode
                                ? 'Cập nhật danh mục'
                                : 'Tạo danh mục',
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
