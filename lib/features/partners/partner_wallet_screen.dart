import 'points_return_request_screen.dart';
import 'dart:convert';
import 'partner_topup_requests_screen.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../../core/utils/admin_utils.dart';
import '../../core/utils/admin_numbers.dart';

class PartnerWalletScreen extends StatefulWidget {
  final AdminRepository repository;
  final String partnerId;
  const PartnerWalletScreen({
    super.key,
    required this.repository,
    required this.partnerId,
  });
  @override
  State<PartnerWalletScreen> createState() => _PartnerWalletScreenState();
}

class _PartnerWalletScreenState extends State<PartnerWalletScreen> {
  final amount = TextEditingController();
  Map<String, dynamic> snapshot = {};
  Map<String, dynamic>? pending;
  String? storageKey;
  bool busy = true;
  String error = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final session = await widget.repository.sessions.read();
      if (session == null) throw StateError('AUTH_REQUIRED');
      final claims =
          jsonDecode(
                utf8.decode(
                  base64Url.decode(
                    base64Url.normalize(session.accessToken.split('.')[1]),
                  ),
                ),
              )
              as Map;
      storageKey = 'partner-wallet-topup:${claims['sub']}:${widget.partnerId}';
      final raw = await widget.repository.sessions.storage.read(
        key: storageKey!,
      );
      pending = raw == null
          ? null
          : Map<String, dynamic>.from(jsonDecode(raw) as Map);
      snapshot = await widget.repository.api.function(
        'admin-store',
        query: {'sales': '1', 'partner_id': widget.partnerId},
      );
    } catch (_) {
      error = 'تعذر تحميل المحفظة. أعد المحاولة.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> topup() async {
    if (busy || storageKey == null) return;
    if (pending == null) {
      final points = parseAdminWholeNumber(amount.text);
      if (points == null || points < 1 || points > 10000000) {
        setState(() => error = 'أدخل عدد نقاط صحيحاً.');
        return;
      }
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تأكيد شحن محفظة الشريك'),
          content: Text(
            'شحن $points نقطة مقابل $points ليرة سورية جديدة. هل تم استلام قيمتها؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تم الاستلام، اشحن'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      final random = Random.secure();
      pending = {
        'action': 'topup',
        'partner_id': widget.partnerId,
        'points': points,
        'request_key':
            'topup-${List.generate(24, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}',
      };
    }
    setState(() => busy = true);
    try {
      final active = await widget.repository.sessions.read();
      if (active == null) throw StateError('AUTH_REQUIRED');
      final claims =
          jsonDecode(
                utf8.decode(
                  base64Url.decode(
                    base64Url.normalize(active.accessToken.split('.')[1]),
                  ),
                ),
              )
              as Map;
      if (storageKey !=
          'partner-wallet-topup:${claims['sub']}:${widget.partnerId}')
        throw StateError('SESSION_CHANGED');
      await widget.repository.sessions.storage.write(
        key: storageKey!,
        value: jsonEncode(pending),
      );
      await widget.repository.api.function(
        'admin-store',
        query: const {'sales': '1'},
        method: 'POST',
        body: pending,
      );
      await widget.repository.sessions.storage.delete(key: storageKey!);
      pending = null;
      amount.clear();
      await load();
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'تعذر تأكيد الشحن. أعد المحاولة بنفس العملية لمنع التكرار.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = mapList(snapshot['wallets']);
    final balance = wallets.isEmpty ? 0 : wallets.first['balance_points'];
    return Scaffold(
      appBar: AppBar(title: const Text('محفظة الشريك وسجل المبيعات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          Text(
            'الرصيد: $balance نقطة',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.red)),
          TextField(
            controller: amount,
            enabled: !busy && pending == null,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'عدد النقاط للشحن',
              helperText: 'كل نقطة = ليرة سورية جديدة واحدة',
            ),
          ),
          FilledButton(
            onPressed: busy ? null : topup,
            child: Text(
              pending == null ? 'شحن المحفظة' : 'التحقق من عملية الشحن السابقة',
            ),
          ),
          TextButton(onPressed: busy ? null : load, child: const Text('تحديث')),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartnerTopupRequestsScreen(
                          repository: widget.repository,
                        ),
                      ),
                    );
                    if (mounted) await load();
                  },
            icon: const Icon(Icons.pending_actions),
            label: const Text('مراجعة طلبات شحن الشركاء'),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.assignment_return_outlined),
            label: const Text('طلب استرجاع رصيد الشريك'),
            onPressed: busy
                ? null
                : () async {
                    await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PointsReturnRequestScreen(
                          partnerId: widget.partnerId,
                          onSubmit: (body) => widget.repository.api.function(
                            'admin-store',
                            query: const {'sales': '1'},
                            method: 'POST',
                            body: body,
                          ),
                        ),
                      ),
                    );
                    if (mounted) await load();
                  },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.rule),
            label: const Text('مراجعة طلبات استرجاع النقاط'),
            onPressed: busy
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartnerTopupRequestsScreen(
                          repository: widget.repository,
                          returnsMode: true,
                        ),
                      ),
                    );
                    if (mounted) await load();
                  },
          ),
          if (mapList(snapshot['partners']).any((p) => p['status'] != 'active'))
            const Text(
              'حساب الشريك متوقف: الرصيد محفوظ ولا يُستخدم للمبيعات. يمكن للإدارة استرجاع الرصيد أو إعادة تفعيل الحساب.',
            ),
          const Text(
            'الاسترجاع يخص رصيد الشريك فقط. لا تُسحب النقاط التي اكتسبها الزبائن.',
          ),
          const Text('حركات المحفظة'),
          ...mapList(snapshot['entries']).map(
            (e) => ListTile(
              title: Text('${e['delta_points']} نقطة'),
              subtitle: Text('${e['created_at']}'),
            ),
          ),
          const Text('المبيعات المؤكدة'),
          ...mapList(snapshot['sales']).map(
            (e) => ListTile(
              title: Text('شراء ${money(e['net_syp'])}'),
              subtitle: Text(
                '${e['confirmed_at']} • ${mapOf(e['offer_snapshot'])['quantity']} قطعة • ${mapOf(e['offer_snapshot'])['points_per_unit']} نقطة للقطعة',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
