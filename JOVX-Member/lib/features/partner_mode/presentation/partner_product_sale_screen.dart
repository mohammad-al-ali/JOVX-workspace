import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/utils/jovx_currency.dart';
import '../data/partner_repository.dart';
import '../data/partner_draft_store.dart';
import '../domain/partner_models.dart';
import '../domain/partner_product_pricing.dart';
import 'partner_scanner_screen.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerProductSaleScreen extends StatefulWidget {
  final PartnerRepository repository;
  const PartnerProductSaleScreen({super.key, required this.repository});
  @override
  State<PartnerProductSaleScreen> createState() =>
      _PartnerProductSaleScreenState();
}

class _PartnerProductSaleScreenState extends State<PartnerProductSaleScreen> {
  bool unlisted = false;
  bool get canManage => snapshot['can_manage'] == true;
  final itemName = TextEditingController();
  final unitPrice = TextEditingController();
  final itemPoints = TextEditingController(text: '0');
  int get manualPrice => JovxCurrency.parseInput(unitPrice.text) ?? 0;
  final quantity = TextEditingController(text: '1');
  final drafts = const PartnerDraftStore();
  Map<String, dynamic> snapshot = {};
  Map<String, dynamic>? selected;
  Map<String, dynamic>? pending;
  PartnerScanSession? scan;
  bool busy = true;
  String error = '';
  String receipt = '';
  late final int generation;
  bool get current =>
      mounted && generation == widget.repository.sessions.partnerGeneration;
  int get qty => PartnerProductPricing.integer(quantity.text) ?? 0;
  int get reward => unlisted
      ? (PartnerProductPricing.integer(itemPoints.text) ?? -1)
      : ((selected?['specs'] as Map?)?['partner_reward_points'] as num?)
                ?.toInt() ??
            0;
  int get balance {
    if (unlisted)
      return (snapshot['wallets'] as List? ?? []).whereType<Map>().fold<int>(
        0,
        (n, w) => n + ((w['balance_points'] as num?)?.toInt() ?? 0),
      );
    final sellers = (snapshot['sellers'] as List? ?? []).whereType<Map>();
    final sid = selected?['seller_id'];
    final partner = sellers
        .where((s) => s['id'] == sid)
        .firstOrNull?['partner_id'];
    final wallets = (snapshot['wallets'] as List? ?? []).whereType<Map>();
    return (wallets
                    .where((w) => w['partner_id'] == partner)
                    .firstOrNull?['balance_points']
                as num?)
            ?.toInt() ??
        0;
  }

  @override
  void initState() {
    super.initState();
    generation = widget.repository.sessions.partnerGeneration;
    load();
  }

  @override
  void dispose() {
    itemName.dispose();
    unitPrice.dispose();
    itemPoints.dispose();
    quantity.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      error = '';
    });
    try {
      pending = await drafts.read(
        widget.repository.sessions,
        'pending-product-sale',
      );
      snapshot = await widget.repository.productSalesSnapshot();
    } catch (e) {
      error = partnerErrorText(e);
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  Future<void> readCard() async {
    if (unlisted &&
        (itemName.text.trim().length < 2 ||
            itemName.text.trim().length > 120 ||
            manualPrice < 1 ||
            manualPrice * qty > 1000000000000 ||
            reward < 0 ||
            reward > 10000000 ||
            reward * qty > 214748364)) {
      setState(
        () => error =
            'أدخل اسم المنتج وسعر القطعة الصحيح ونقاطًا من صفر فما فوق.',
      );
      return;
    }
    if ((!unlisted && selected == null) || qty < 1 || qty > 100000) {
      setState(() => error = 'حدد المنتج وعدد القطع الصحيح.');
      return;
    }
    if (canManage && reward * qty > balance) {
      setState(
        () => error =
            'رصيد المحفظة غير كافٍ. اشحن ${reward * qty - balance} نقطة إضافية.',
      );
      return;
    }
    final result = await Navigator.push<PartnerScanSession>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerScannerScreen(
          repository: widget.repository,
          verifyOnly: true,
        ),
      ),
    );
    if (current && result != null)
      setState(() {
        scan = result;
        error = '';
      });
  }

  Future<void> confirm() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
      receipt = '';
    });
    try {
      if (pending == null) {
        if ((!unlisted && selected == null) || scan == null || scan!.isExpired)
          throw JovxApiException('JOVX_SCAN_SESSION_EXPIRED');
        final random = Random.secure();
        pending = {
          'action': unlisted ? 'confirm_unlisted' : 'confirm',
          if (unlisted) ...{
            'product_name': itemName.text.trim(),
            'unit_price_syp': manualPrice,
            'points_per_unit': reward,
          } else ...{
            'product_id': selected!['id'],
            'expected_updated_at': selected!['updated_at'],
          },
          'quantity': qty,
          'scan_session_id': scan!.scanSessionId,
          'request_key':
              'product-${List.generate(24, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}',
        };
      }
      // Retain the exact attempt until the server acknowledges it; network retries
      // reuse this key even after an app restart.
      await drafts.write(
        widget.repository.sessions,
        'pending-product-sale',
        pending,
      );
      final result = await widget.repository.confirmProductSale(pending!);
      if (!current) return;
      await drafts.write(
        widget.repository.sessions,
        'pending-product-sale',
        null,
      );
      pending = null;
      scan = null;
      selected = null;
      unlisted = false;
      itemName.clear();
      unitPrice.clear();
      itemPoints.text = '0';
      quantity.text = '1';
      receipt =
          'تم تأكيد الشراء • ${JovxCurrency.formatSypWithUnit((result['net_syp'] as num).toInt())} • ${result['points_earned']} نقطة';
      snapshot = await widget.repository.productSalesSnapshot();
    } on JovxApiException catch (e) {
      if (!current) return;
      error = e.code == 'PARTNER_WALLET_INSUFFICIENT'
          ? 'رصيد الشريك غير كافٍ. اشحن المحفظة ثم أعد المحاولة.'
          : partnerErrorText(e);
      // These server rejections are definitive and commit no sale.
      if (const {
        'PRODUCT_CHANGED_RELOAD',
        'PRODUCT_NOT_APPROVED',
        'JOVX_SCAN_SESSION_EXPIRED',
        'JOVX_SCAN_SESSION_INVALID',
        'SALE_INPUT_INVALID',
      }.contains(e.code)) {
        await drafts.write(
          widget.repository.sessions,
          'pending-product-sale',
          null,
        );
        pending = null;
        scan = null;
        selected = null;
      }
    } catch (_) {
      error =
          'لم نتأكد من نتيجة العملية. اضغط إعادة المحاولة للتحقق دون تكرار الخصم.';
    } finally {
      if (current) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = (snapshot['products'] as List? ?? [])
        .whereType<Map>()
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('تأكيد شراء منتج')),
      body: ListView(
        padding: const EdgeInsets.all(JovxSpacing.md),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (receipt.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(JovxSpacing.md),
                child: Text(receipt),
              ),
            ),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.red)),
          if (pending != null) ...[
            const Text(
              'هناك عملية تحتاج تأكيد نتيجتها. إعادة المحاولة لا تسجّل شراءً مكررًا.',
            ),
            FilledButton(
              onPressed: busy ? null : confirm,
              child: const Text('إعادة المحاولة والتحقق'),
            ),
          ] else ...[
            if (products.isEmpty && !busy)
              const Text('لا توجد منتجات معتمدة في القائمة حاليًا.'),
            const Text(
              'منتجات المتجر',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            ...products.map(
              (p) => RadioListTile<String>(
                value: p['id'].toString(),
                groupValue: selected?['id']?.toString(),
                onChanged: busy || scan != null
                    ? null
                    : (_) => setState(() {
                        selected = Map<String, dynamic>.from(p);
                        unlisted = false;
                        error = '';
                      }),
                title: Text(p['name'].toString()),
                subtitle: Text(
                  '${(p['specs'] as Map?)?['partner_reward_points'] ?? 0} نقطة لكل قطعة',
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (snapshot['can_unlisted'] == true) Card(
              color: const Color(0xFFEAF1FB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: unlisted
                      ? const Color(0xFF315A96)
                      : const Color(0xFFCEDCF0),
                  width: unlisted ? 2 : 1,
                ),
              ),
              child: ListTile(
                key: const Key('unlisted-sale-option'),
                leading: const Icon(
                  Icons.playlist_add_check_circle_outlined,
                  color: Color(0xFF315A96),
                ),
                title: const Text(
                  'تأكيد شراء منتج غير مُدرج',
                  style: TextStyle(
                    color: Color(0xFF244576),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'تسجيل شراء خارج القائمة، مع نقاط اختيارية.',
                ),
                trailing: unlisted
                    ? const Icon(Icons.check_circle, color: Color(0xFF315A96))
                    : null,
                onTap: busy || scan != null
                    ? null
                    : () => setState(() {
                        unlisted = true;
                        selected = null;
                        error = '';
                      }),
              ),
            ),
            if (unlisted) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'يُحفظ هذا المنتج ضمن سجل الشراء فقط، ولا يُضاف إلى منتجات المتجر.',
                ),
              ),
              TextField(
                key: const Key('unlisted-name'),
                controller: itemName,
                enabled: !busy && scan == null,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'اسم المنتج'),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                key: const Key('unlisted-price'),
                controller: unitPrice,
                enabled: !busy && scan == null,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'سعر القطعة للزبون — ليرة سورية جديدة',
                ),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                key: const Key('unlisted-points'),
                controller: itemPoints,
                enabled: !busy && scan == null,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'نقاط لكل قطعة',
                  helperText: 'اتركها صفرًا لتسجيل شراء دون نقاط.',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (selected != null || unlisted) ...[
              if (canManage) Text('رصيد محفظتك: $balance نقطة'),
              TextField(
                controller: quantity,
                enabled: !busy && scan == null,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'عدد القطع'),
                onChanged: (_) => setState(() {}),
              ),
              Text('إجمالي النقاط: ${qty * reward}'),
              Text(
                'إجمالي السعر: ${JovxCurrency.formatSypWithUnit((unlisted ? manualPrice : ((selected!['member_price_syp'] ?? selected!['list_price_syp']) as num).toInt()) * qty)}',
              ),
              if (scan == null)
                FilledButton.icon(
                  onPressed: busy ? null : readCard,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('مسح بطاقة الزبون'),
                ),
              if (scan != null) ...[
                Text(
                  'الزبون: ${scan!.member.fullName} • ${scan!.member.memberNumber}',
                ),
                FilledButton(
                  onPressed: busy ? null : confirm,
                  child: Text(
                    reward == 0
                        ? 'تأكيد الشراء دون نقاط'
                        : 'تأكيد الشراء ونقل النقاط',
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : () => setState(() => scan = null),
                  child: const Text('إعادة مسح البطاقة'),
                ),
              ],
            ],
            TextButton(
              onPressed: busy ? null : load,
              child: const Text('تحديث المنتجات والمحفظة'),
            ),
            const Divider(),
            const Text('المبيعات المؤكدة'),
            ...(snapshot['sales'] as List? ?? []).whereType<Map>().map((sale) {
              final details = sale['partner_product_sales'];
              final item = details is Map
                  ? details
                  : (details is List && details.isNotEmpty
                        ? details.first as Map
                        : <String, dynamic>{});
              final product = item['product_snapshot'] as Map? ?? {};
              return ListTile(
                leading: product['sale_type'] == 'unlisted'
                    ? const Icon(
                        Icons.playlist_add_check_circle_outlined,
                        color: Color(0xFF315A96),
                      )
                    : null,
                title: Text(
                  '${product['name'] ?? 'منتج'} • ${item['quantity'] ?? 0} قطعة',
                ),
                subtitle: Text(
                  '${sale['cashier_name'] ?? 'الكاشير'} • ${sale['confirmed_at']} • ${((item['points_per_unit'] as num?)?.toInt() ?? 0) * ((item['quantity'] as num?)?.toInt() ?? 0)} نقطة',
                ),
                trailing: Text(
                  JovxCurrency.formatSypWithUnit(
                    (sale['net_syp'] as num?)?.toInt() ?? 0,
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
