import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../data/daily_delivery_repository.dart';
import '../../../core/design/jovx_spacing.dart';

class DailyPrizesScreen extends StatefulWidget {
  final DailyDeliveryRepository? repository;
  const DailyPrizesScreen({super.key, this.repository});
  @override
  State<DailyPrizesScreen> createState() => _DailyPrizesScreenState();
}

class _DailyPrizesScreenState extends State<DailyPrizesScreen> {
  late final repo = widget.repository ?? DailyDeliveryRepository();
  final items = <Map<String, dynamic>>[];
  bool busy = false, more = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool next = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = await repo.call('member_list', {
        'offset': next ? items.length : 0,
      });
      if (!mounted) return;
      setState(() {
        if (!next) items.clear();
        items.addAll(
          (data['items'] as List? ?? []).map(
            (e) => Map<String, dynamic>.from(e as Map),
          ),
        );
        more = data['has_more'] == true;
      });
    } catch (e) {
      if (mounted) setState(() => error = dailyDeliveryError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('جوائزي اليومية'),
      actions: [
        IconButton(
          onPressed: busy ? null : () => load(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(JovxSpacing.md),
      children: [
        const Text(
          'جوائز المنتجات والقسائم التي ربحتها. افتح الجائزة لمعرفة عنوان استلامها من إدارة جوفاكس وعرض رمزها.',
        ),
        const SizedBox(height: 12),
        if (error.isNotEmpty) Text(error),
        if (!busy && error.isEmpty && items.isEmpty)
          const Text('لا توجد جوائز منتجات أو قسائم مسجلة بعد.'),
        for (final item in items)
          Card(
            child: ListTile(
              leading: Icon(
                item['state'] == 'delivered' ? Icons.verified : Icons.redeem,
              ),
              title: Text('${item['reward_name']}'),
              subtitle: Text(
                '${dailyDeliveryState(item)}\nإدارة جوفاكس',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        DailyPrizeDetails(item: item, repository: repo),
                  ),
                );
                if (mounted) load();
              },
            ),
          ),
        if (busy) const Center(child: CircularProgressIndicator()),
        if (more && !busy)
          TextButton(
            onPressed: () => load(next: true),
            child: const Text('عرض المزيد'),
          ),
      ],
    ),
  );
}

class DailyPrizeDetails extends StatefulWidget {
  final Map<String, dynamic> item;
  final DailyDeliveryRepository repository;
  const DailyPrizeDetails({
    super.key,
    required this.item,
    required this.repository,
  });
  @override
  State<DailyPrizeDetails> createState() => _DailyPrizeDetailsState();
}

class _DailyPrizeDetailsState extends State<DailyPrizeDetails> {
  bool busy = false;
  String token = '', error = '', tokenExpiry = '';
  Future<void> issue() async {
    setState(() {
      busy = true;
      error = '';
      token = '';
    });
    try {
      final data = await widget.repository.call('issue_token', {
        'claim_id': widget.item['claim_id'],
      });
      if (mounted)
        setState(() {
          token = '${data['token']}';
          tokenExpiry = dailyDeliveryDate(data['token_expires_at']);
        });
    } catch (e) {
      if (mounted) setState(() => error = dailyDeliveryError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.item;
    return Scaffold(
      appBar: AppBar(title: const Text('استلام جائزتي')),
      body: ListView(
        padding: const EdgeInsets.all(JovxSpacing.ml),
        children: [
          const Icon(Icons.redeem_rounded, size: 64, color: Color(0xFFA56F34)),
          Text(
            '${i['reward_name']}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Text(dailyDeliveryState(i)),
          Text(
            'جهة الاستلام: إدارة جوفاكس حصراً',
          ),
          Text('العنوان: ${i['pickup_address'] ?? 'بانتظار تحديده'}'),
          Text('آخر موعد للاستلام: ${dailyDeliveryDate(i['expires_at'])}'),
          if (i['delivered_at'] != null)
            Text('تاريخ الاستلام: ${dailyDeliveryDate(i['delivered_at'])}'),
          const SizedBox(height: 12),
          const Text(
            'هذه جائزة مجانية. لا تحتاج طلب شراء ولا تُخصم نقاط من رصيدك. اعرض رمز الجائزة لموظف إدارة جوفاكس عند حضورك لاستلامها.',
          ),
          if (i['state'] == 'unassigned')
            const Text(
              'الجائزة محفوظة. راجع إدارة جوفاكس لتحديد عنوان الاستلام؛ تبدأ مهلة الاستلام بعد تحديدها.',
            ),
          if (error.isNotEmpty)
            Padding(padding: const EdgeInsets.all(JovxSpacing.sm), child: Text(error)),
          if (i['state'] == 'ready')
            FilledButton.icon(
              onPressed: busy ? null : issue,
              icon: const Icon(Icons.qr_code),
              label: Text(
                busy
                    ? 'جار تجهيز الرمز…'
                    : token.isEmpty
                    ? 'استلام جائزتي'
                    : 'تحديث رمز الاستلام',
              ),
            ),
          if (token.isNotEmpty) ...[
            Center(
              child: QrImageView(
                data: token,
                size: 230,
                backgroundColor: Colors.white,
              ),
            ),
            Text('صلاحية الرمز حتى $tokenExpiry', textAlign: TextAlign.center),
            const Text(
              'تحديث الرمز يُلغي الرمز السابق. لا تشاركه قبل حضورك للاستلام.',
              textAlign: TextAlign.center,
            ),
            SelectableText(
              token,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
            ),
          ],
        ],
      ),
    );
  }
}
