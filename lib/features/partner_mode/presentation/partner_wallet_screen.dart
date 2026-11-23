import '../services/partner_auto_refresh.dart';
import 'points_return_request_screen.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../data/partner_repository.dart';
import '../data/partner_draft_store.dart';
import '../domain/partner_product_pricing.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerWalletScreen extends StatefulWidget {
  final PartnerRepository repository;
  const PartnerWalletScreen({super.key, required this.repository});
  @override
  State<PartnerWalletScreen> createState() => _PartnerWalletScreenState();
}

class _PartnerWalletScreenState extends State<PartnerWalletScreen> {
  final amount = TextEditingController();
  final drafts = const PartnerDraftStore();
  Map<String, dynamic>? snapshot;
  Map<String, dynamic>? pending;
  String partnerId = '';
  bool busy = false;
  String error = '';
  String notice = '';
  late final int generation;
  late final PartnerAutoRefresh autoRefresh;
  bool get current =>
      mounted && generation == widget.repository.sessions.partnerGeneration;
  List<Map> rows(String key) =>
      (snapshot?[key] as List? ?? const []).whereType<Map>().toList();
  @override
  void initState() {
    super.initState();
    generation = widget.repository.sessions.partnerGeneration;
    autoRefresh = PartnerAutoRefresh(refresh: load, active: () => current && (ModalRoute.of(context)?.isCurrent ?? false));
    load();
  }

  @override
  void dispose() {
    autoRefresh.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final attempt = await drafts.read(
        widget.repository.sessions,
        'pending-wallet-topup',
      );
      final next = await widget.repository.productSalesSnapshot();
      if (!current) return;
      snapshot = next;
      pending = attempt;
      final partners = rows('partners');
      partnerId = (pending?['partner_id'] ?? partnerId).toString();
      if (!partners.any((p) => p['id'] == partnerId))
        partnerId = partners.isEmpty ? '' : partners.first['id'].toString();
    } catch (_) {
      if (current) error = 'تعذر تحميل المحفظة. أعد المحاولة.';
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  Future<void> requestTopup() async {
    if (busy || partnerId.isEmpty) return;
    if (pending == null) {
      final points = PartnerProductPricing.integer(amount.text);
      if (points == null || points < 1 || points > 10000000) {
        setState(() => error = 'أدخل عدد نقاط صحيحًا بين 1 و10000000.');
        return;
      }
      final random = Random.secure();
      pending = {
        'action': 'request_topup',
        'partner_id': partnerId,
        'points': points,
        'request_key':
            'wallet-${List.generate(24, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}',
      };
    }
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      await drafts.write(
        widget.repository.sessions,
        'pending-wallet-topup',
        pending,
      );
      final result = await widget.repository.requestWalletTopup(pending!);
      if (!current) return;
      await drafts.write(
        widget.repository.sessions,
        'pending-wallet-topup',
        null,
      );
      if (!current) return;
      pending = null;
      amount.clear();
      final request = result['request'] as Map? ?? const {};
      notice = result['existing_request'] == true
          ? 'لديك طلب سابق بقيمة ${request['points']} نقطة بانتظار الإدارة.'
          : 'تم استلام طلب الشحن. تظهر النقاط بعد تأكيد الإدارة.';
      final next = await widget.repository.productSalesSnapshot();
      if (!current) return;
      snapshot = next;
    } catch (_) {
      if (current)
        error =
            'لم نتأكد من نتيجة الطلب. أعد المحاولة للتحقق دون إرسال طلب مكرر.';
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final partners = rows('partners');
    final balance = rows('wallets')
        .where((w) => w['partner_id'] == partnerId)
        .fold<int>(
          0,
          (sum, w) => sum + ((w['balance_points'] as num?)?.toInt() ?? 0),
        );
    final requests = rows(
      'topup_requests',
    ).where((r) => r['partner_id'] == partnerId);
    final waiting = requests.any((r) => r['status'] == 'pending');
    return Scaffold(
      appBar: AppBar(
        title: const Text('محفظة نقاطي'),
        actions: [
          IconButton(
            onPressed: busy ? null : load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(JovxSpacing.md),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (partners.length > 1)
            DropdownButtonFormField<String>(
              key: ValueKey(partnerId),
              initialValue: partnerId,
              decoration: const InputDecoration(labelText: 'الشريك'),
              items: partners
                  .map(
                    (p) => DropdownMenuItem(
                      value: p['id'].toString(),
                      child: Text(p['name'].toString()),
                    ),
                  )
                  .toList(),
              onChanged: busy || pending != null
                  ? null
                  : (value) => setState(() => partnerId = value ?? partnerId),
            ),
          Text(
            snapshot == null
                ? 'الرصيد غير متاح بعد'
                : 'رصيد نقاطي: $balance نقطة',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'كل نقطة شحن تقابل ليرة سورية جديدة واحدة. يُرسل الطلب إلى الإدارة لتأكيد الدفع وإضافة النقاط.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amount,
            enabled: !busy && pending == null && !waiting,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'عدد النقاط المطلوب شحنها',
            ),
          ),
          FilledButton.icon(
            onPressed: busy || partnerId.isEmpty || (waiting && pending == null)
                ? null
                : requestTopup,
            icon: const Icon(Icons.add_circle_outline),
            label: Text(
              pending == null
                  ? 'إرسال طلب شحن المحفظة بالنقاط'
                  : 'التحقق من طلب الشحن السابق',
            ),
          ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.red)),
          if (notice.isNotEmpty) Text(notice),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.assignment_return_outlined),
            label: const Text('طلب استرجاع نقاط المحفظة'),
            onPressed: busy || partnerId.isEmpty
                ? null
                : () async {
                    final sent = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PointsReturnRequestScreen(
                          partnerId: partnerId,
                          onSubmit: widget.repository.confirmProductSale,
                        ),
                      ),
                    );
                    if (current && sent == true) {
                      await load();
                      if (current)
                        setState(
                          () =>
                              notice = 'طلب الاسترجاع بانتظار مراجعة الإدارة.',
                        );
                    }
                  },
          ),
          if (balance < 200 && snapshot != null)
            const Text(
              'رصيدك أقل من 200 نقطة. اشحن المحفظة لمواصلة منح النقاط.',
            ),
          for (final request in rows(
            'return_requests',
          ).where((r) => r['partner_id'] == partnerId))
            ListTile(
              leading: const Icon(Icons.assignment_return_outlined),
              title: Text('استرجاع ${request['points']} نقطة'),
              subtitle: Text(
                '${request['reason']} • ${request['status'] == 'approved'
                    ? 'تم الاسترجاع'
                    : request['status'] == 'rejected'
                    ? 'مرفوض'
                    : 'بانتظار الإدارة'}',
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'طلبات شحن المحفظة',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (requests.isEmpty) const Text('لا توجد طلبات شحن.'),
          for (final request in requests)
            ListTile(
              leading: const Icon(Icons.stars_outlined),
              title: Text('${request['points']} نقطة'),
              subtitle: Text(
                '${switch (request['status']) {
                  'approved' => 'تم الشحن',
                  'rejected' => 'لم يُعتمد الطلب',
                  _ => 'بانتظار تأكيد الإدارة',
                }} • ${request['created_at']}',
              ),
            ),
        ],
      ),
    );
  }
}
