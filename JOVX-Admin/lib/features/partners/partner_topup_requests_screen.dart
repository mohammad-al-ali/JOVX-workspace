import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../../core/utils/admin_utils.dart';
import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_widgets.dart';

class PartnerTopupRequestsScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool returnsMode;
  const PartnerTopupRequestsScreen({
    super.key,
    required this.repository,
    this.returnsMode = false,
  });
  @override
  State<PartnerTopupRequestsScreen> createState() =>
      _PartnerTopupRequestsScreenState();
}

class _PartnerTopupRequestsScreenState
    extends State<PartnerTopupRequestsScreen> {
  List<Map<String, dynamic>> requests = [];
  bool busy = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final result = await widget.repository.api.function(
        'admin-store',
        query: {'sales': '1', widget.returnsMode ? 'returns' : 'requests': '1'},
      );
      if (mounted) requests = mapList(result['requests']);
    } catch (e) {
      if (mounted) {
        error = e is AdminApiException && e.status == 403
            ? 'مراجعة الشحن متاحة للإدارة والمالية فقط.'
            : adminLoadFailure(e, 'تعذر تحميل الطلبات.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> review(Map<String, dynamic> request, bool approve) async {
    if (busy) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.returnsMode
              ? (approve ? 'اعتماد استرجاع النقاط' : 'رفض الاسترجاع')
              : (approve ? 'تأكيد شحن المحفظة' : 'رفض طلب الشحن'),
        ),
        content: Text(
          widget.returnsMode
              ? (approve
                    ? 'سيُخصم ${request['points']} نقطة من رصيد الشريك غير المستخدم. لن يتغير رصيد أي زبون. هذه العملية لا تسجّل ردًا نقديًا.'
                    : 'لن يتغير رصيد الشريك.')
              : approve
              ? 'هل استلمت قيمة ${request['points']} نقطة (${request['points']} ليرة سورية جديدة)؟ سيُضاف الرصيد مرة واحدة عند التأكيد.'
              : 'لن تُضاف أي نقاط لهذا الطلب.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              approve
                  ? (widget.returnsMode
                        ? 'اعتماد الاسترجاع'
                        : 'تم الاستلام، اشحن')
                  : 'رفض الطلب',
            ),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await widget.repository.api.function(
        'admin-store',
        query: const {'sales': '1'},
        method: 'POST',
        body: {
          'action': widget.returnsMode ? 'review_return' : 'review_topup',
          'request_id': request['id'],
          'approve': approve,
        },
      );
      if (mounted) requests.removeWhere((r) => r['id'] == request['id']);
    } catch (_) {
      if (mounted) {
        error =
            'تعذر تأكيد النتيجة. حدّث القائمة أو أعد الإجراء؛ لا تتكرر العملية للطلب نفسه.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.returnsMode
            ? 'طلبات استرجاع نقاط الشركاء'
            : 'طلبات شحن محافظ الشركاء',
      ),
      actions: [
        IconButton(
          onPressed: busy ? null : load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error.isNotEmpty && requests.isEmpty)
          AdminLoadProblem(message: error, onRetry: busy ? null : load)
        else if (error.isNotEmpty)
          Text(error, style: const TextStyle(color: AdminPalette.danger)),
        if (!busy && requests.isEmpty && error.isEmpty)
          const EmptyState('لا توجد طلبات بانتظار المراجعة.'),
        for (final request in requests)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${mapOf(request['partners'])['name'] ?? 'شريك'} • ${request['points']} نقطة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(dateTimeText(request['created_at'])),
                  if (widget.returnsMode) Text('${request['reason']}'),
                  Wrap(
                    spacing: 12,
                    children: [
                      FilledButton(
                        onPressed: busy ? null : () => review(request, true),
                        child: Text(
                          widget.returnsMode
                              ? 'اعتماد الاسترجاع'
                              : 'تأكيد الدفع والشحن',
                        ),
                      ),
                      TextButton(
                        onPressed: busy ? null : () => review(request, false),
                        child: const Text('رفض'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
