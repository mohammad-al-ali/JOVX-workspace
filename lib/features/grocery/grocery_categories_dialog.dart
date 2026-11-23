import 'package:flutter/material.dart';

import '../../core/network/admin_api.dart';
import '../../data/admin_repository.dart';

class GroceryCategoriesDialog extends StatefulWidget {
  const GroceryCategoriesDialog({
    super.key,
    required this.repository,
    required this.categories,
  });

  final AdminRepository repository;
  final List<Map<String, dynamic>> categories;

  @override
  State<GroceryCategoriesDialog> createState() =>
      _GroceryCategoriesDialogState();
}

class _GroceryCategoriesDialogState extends State<GroceryCategoriesDialog> {
  late final rows = widget.categories
      .map((row) => Map<String, dynamic>.of(row))
      .toList();
  bool busy = false;
  String? message;

  Future<void> remove(Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التصنيف'),
        content: Text(
          'حذف «${row['name_ar']}»؟\nالتصنيف الفارغ يُحذف نهائيًا. إذا كانت ارتباطاته بمنتجات محذوفة فقط فسيُؤرشف مع حفظ السجلات.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final result = await widget.repository.groceryAction('delete_category', {
        'category_id': row['id'],
      });
      if (!mounted) return;
      setState(() {
        rows.removeWhere((item) => item['id'] == row['id']);
        message = result['mode'] == 'archived'
            ? 'تمت أرشفة التصنيف وحفظ سجلاته القديمة.'
            : 'تم حذف التصنيف «${row['name_ar']}».';
      });
    } on AdminApiException catch (error) {
      if (!mounted) return;
      setState(() {
        message = switch (error.code) {
          'CATEGORY_NOT_EMPTY' =>
            'التصنيف مرتبط بمنتجات قابلة للإدارة. انقلها إلى تصنيف آخر قبل الحذف.',
          'CATEGORY_NOT_FOUND' =>
            'التصنيف لم يعد موجودًا. أغلق النافذة وحدّث القائمة.',
          'ADMIN_ROLE_FORBIDDEN' => 'الحساب لا يملك صلاحية إدارة التصنيفات.',
          _ =>
            'تعذر تأكيد الحذف. أغلق النافذة وحدّث القائمة قبل إعادة المحاولة.',
        };
      });
    } catch (_) {
      if (mounted)
        setState(
          () => message =
              'تعذر تأكيد الحذف. أغلق النافذة وحدّث القائمة قبل إعادة المحاولة.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: const Text('إدارة التصنيفات'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'التصنيف الفارغ يُحذف، والمرتبط بمنتجات محذوفة فقط يُؤرشف. لا تُحذف السجلات.',
              ),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('لا توجد تصنيفات.'),
                ),
              for (final row in rows)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${row['name_ar'] ?? ''}'),
                  trailing: IconButton(
                    tooltip: 'حذف التصنيف',
                    onPressed: busy ? null : () => remove(row),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              if (busy) const LinearProgressIndicator(),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(message!),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('إغلاق'),
        ),
      ],
    ),
  );
}
