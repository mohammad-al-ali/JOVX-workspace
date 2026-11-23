import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../data/admin_repository.dart';
import 'daily_delivery_format.dart';

class AdminPrizeReceiptScreen extends StatefulWidget {
  final AdminRepository repository;
  const AdminPrizeReceiptScreen({super.key, required this.repository});
  @override
  State<AdminPrizeReceiptScreen> createState() =>
      _AdminPrizeReceiptScreenState();
}

class _AdminPrizeReceiptScreenState extends State<AdminPrizeReceiptScreen> {
  late final repo = widget.repository;
  final manual = TextEditingController();
  final items = <Map<String, dynamic>>[];
  Map<String, dynamic>? preview;
  String verifiedToken = '', error = '';
  bool busy = false, more = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    manual.dispose();
    super.dispose();
  }

  Future<void> load({bool next = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = await repo.dailyDelivery('admin_list', {
        'offset': next ? items.length : 0,
      });
      if (mounted)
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

  Future<void> inspect(String value) async {
    if (busy || value.trim().isEmpty) return;
    setState(() {
      busy = true;
      error = '';
      preview = null;
      verifiedToken = '';
    });
    try {
      final data = await repo.dailyDelivery('inspect', {'token': value.trim()});
      if (mounted)
        setState(() {
          preview = Map<String, dynamic>.from(data['item'] as Map);
          verifiedToken = value.trim();
        });
    } catch (e) {
      if (mounted) setState(() => error = dailyDeliveryError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> confirm() async {
    if (busy || preview == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد تسليم الجائزة'),
        content: Text(
          'هل سلّمت «${preview!['reward_name']}» إلى ${preview!['member_name'] ?? 'صاحب الجائزة'}؟ لن يمكن استلامها مرة ثانية.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تم التسليم'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final data = await repo.dailyDelivery('confirm', {
        'token': verifiedToken,
        'claim_id': preview!['claim_id'],
      });
      if (mounted)
        setState(
          () => preview = Map<String, dynamic>.from(data['item'] as Map),
        );
    } catch (e) {
      if (mounted)
        setState(
          () => error =
              '${dailyDeliveryError(e)} لا تسلّم الجائزة مرة ثانية؛ أعد التحقق من الرمز أو راجع السجل.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && preview?['state'] == 'delivered') await load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('تسليم الجوائز اليومية'),
      actions: [
        IconButton(
          onPressed: busy ? null : () => load(),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'امسح رمز الجائزة من شاشة الزبون. هذه عملية تسليم مجانية مستقلة عن المبيعات والنقاط.',
        ),
        FilledButton.icon(
          onPressed: busy
              ? null
              : () async {
                  final value = await Navigator.push<String>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DailyPrizeScanner(),
                    ),
                  );
                  if (value != null && mounted) inspect(value);
                },
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('مسح رمز استلام الجائزة'),
        ),
        TextField(
          controller: manual,
          enabled: !busy,
          decoration: const InputDecoration(
            labelText: 'رمز الاستلام (بديل عن الكاميرا)',
          ),
          textDirection: TextDirection.ltr,
        ),
        OutlinedButton(
          onPressed: busy ? null : () => inspect(manual.text),
          child: const Text('التحقق من الرمز'),
        ),
        if (error.isNotEmpty)
          Text(error, style: const TextStyle(color: Colors.red)),
        if (busy) const LinearProgressIndicator(),
        if (preview != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${preview!['reward_name']}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text('صاحب الجائزة: ${preview!['member_name'] ?? ''}'),
                  Text(dailyDeliveryState(preview!)),
                  if (preview!['state'] == 'delivered')
                    Text(
                      'تاريخ التسليم: ${dailyDeliveryDate(preview!['delivered_at'])}',
                    ),
                  if (preview!['state'] == 'ready')
                    FilledButton(
                      onPressed: busy ? null : confirm,
                      child: const Text('تأكيد تسليم الجائزة'),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 18),
        Text(
          'سجل تسليم إدارة جوفاكس',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (!busy && items.isEmpty)
          const Text('لا توجد جوائز مسجلة بعد.'),
        for (final i in items)
          Card(
            child: ListTile(
              title: Text('${i['reward_name']}'),
              subtitle: Text(
                '${i['member_name'] ?? ''}\n${dailyDeliveryState(i)}${i['delivered_at'] == null ? '' : ' · ${dailyDeliveryDate(i['delivered_at'])}'}',
              ),
              isThreeLine: true,
            ),
          ),
        if (more && !busy)
          TextButton(
            onPressed: () => load(next: true),
            child: const Text('عرض المزيد'),
          ),
      ],
    ),
  );
}

class DailyPrizeScanner extends StatefulWidget {
  const DailyPrizeScanner({super.key});
  @override
  State<DailyPrizeScanner> createState() => _DailyPrizeScannerState();
}

class _DailyPrizeScannerState extends State<DailyPrizeScanner> {
  final camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionTimeoutMs: 120,
    autoZoom: true,
    cameraResolution: const Size(1280, 720),
  );
  bool done = false;
  @override
  void dispose() {
    camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('مسح رمز الجائزة'),
      actions: [
        IconButton(
          onPressed: camera.toggleTorch,
          icon: const Icon(Icons.flashlight_on),
        ),
      ],
    ),
    body: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'امسح QR من «استلام جائزتي»؛ باركود البطاقة وحده لا يحدد الجائزة.',
          ),
        ),
        Expanded(
          child: MobileScanner(
            controller: camera,
            onDetect: (capture) {
              if (done) return;
              for (final code in capture.barcodes) {
                final value = code.rawValue ?? '';
                if (RegExp(r'^JDR1:[a-f0-9]{48}$').hasMatch(value)) {
                  done = true;
                  Navigator.pop(context, value);
                  return;
                }
              }
            },
          ),
        ),
      ],
    ),
  );
}
