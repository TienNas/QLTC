import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/repository_providers.dart';

enum ExportRange { all, thisMonth, last3Months }

class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  ExportRange _selectedRange = ExportRange.all;
  bool _isExporting = false;
  File? _lastExportedFile;

  Future<void> _exportAndShare() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final now = DateTime.now();

      DateTime? startDate;
      DateTime? endDate;

      if (_selectedRange == ExportRange.thisMonth) {
        startDate = DateTime(now.year, now.month, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
      }

      if (_selectedRange == ExportRange.last3Months) {
        startDate = DateTime(now.year, now.month - 2, 1);
        endDate = DateTime(now.year, now.month + 1, 1);
      }

      final file = await ref
          .read(exportRepositoryProvider)
          .exportTransactionsToCsv(startDate: startDate, endDate: endDate);

      if (!mounted) return;

      setState(() {
        _lastExportedFile = file;
      });

      final renderObject = context.findRenderObject();
      final box = renderObject is RenderBox ? renderObject : null;

      await SharePlus.instance.share(
        ShareParams(
          title: 'Xuất dữ liệu Ví Xanh',
          subject: 'Dữ liệu giao dịch Ví Xanh',
          text: 'File CSV giao dịch được xuất từ ứng dụng Ví Xanh.',
          files: [
            XFile(
              file.path,
              name: file.uri.pathSegments.last,
              mimeType: 'text/csv',
            ),
          ],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );

      if (!mounted) return;

      _showMessage('Đã tạo file CSV.');
    } catch (e) {
      if (!mounted) return;

      _showMessage('Không thể xuất dữ liệu. $e');
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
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
      appBar: AppBar(title: const Text('Xuất dữ liệu')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.file_download_rounded,
                  color: Colors.white,
                  size: 42,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Xuất toàn bộ giao dịch ra file CSV để mở bằng Excel, Google Sheets hoặc gửi cho khách hàng.',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Phạm vi dữ liệu',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          _ExportRangeTile(
            title: 'Tất cả giao dịch',
            subtitle: 'Xuất toàn bộ dữ liệu giao dịch đã lưu',
            value: ExportRange.all,
            groupValue: _selectedRange,
            onChanged: (value) {
              setState(() {
                _selectedRange = value;
              });
            },
          ),
          _ExportRangeTile(
            title: 'Tháng này',
            subtitle: 'Chỉ xuất giao dịch trong tháng hiện tại',
            value: ExportRange.thisMonth,
            groupValue: _selectedRange,
            onChanged: (value) {
              setState(() {
                _selectedRange = value;
              });
            },
          ),
          _ExportRangeTile(
            title: '3 tháng gần nhất',
            subtitle: 'Xuất giao dịch từ 3 tháng gần nhất đến hiện tại',
            value: ExportRange.last3Months,
            groupValue: _selectedRange,
            onChanged: (value) {
              setState(() {
                _selectedRange = value;
              });
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _isExporting ? null : _exportAndShare,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _isExporting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.ios_share_rounded),
              label: Text(
                _isExporting ? 'Đang xuất dữ liệu...' : 'Xuất và chia sẻ CSV',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (_lastExportedFile != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'File gần nhất:\n${_lastExportedFile!.path}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          const _ExportNoteCard(),
        ],
      ),
    );
  }
}

class _ExportRangeTile extends StatelessWidget {
  const _ExportRangeTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final ExportRange value;
  final ExportRange groupValue;
  final ValueChanged<ExportRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;

    return InkWell(
      onTap: () {
        onChanged(value);
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : Colors.transparent,
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryGreen
                      : AppColors.textMuted,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportNoteCard extends StatelessWidget {
  const _ExportNoteCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_rounded, color: AppColors.primaryGreen),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'File CSV bao gồm: ID, loại giao dịch, số tiền, danh mục, ví tiền, ngày giao dịch, ghi chú và ngày tạo. Dữ liệu tiếng Việt được xuất kèm UTF-8 BOM để Excel đọc dấu tốt hơn.',
              style: TextStyle(
                color: AppColors.darkGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
