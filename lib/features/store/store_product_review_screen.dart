import 'package:flutter/material.dart';

import '../../core/utils/admin_utils.dart';
import 'store_syp.dart';
import 'store_product_summary.dart';

class StoreProductReviewScreen extends StatelessWidget {
  final Map<String, dynamic> product;

  const StoreProductReviewScreen({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    final memberPrice = product['member_price_syp'];
    final saving = storeSaving(product['list_price_syp'], memberPrice);
    final partnerOwned = s(product['seller_type']) == 'partner';

    return Scaffold(
      appBar: AppBar(title: const Text('مراجعة المنتج')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          AspectRatio(
            aspectRatio: 1.35,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: StoreProductThumbnail(product: product),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s(product['name'], 'منتج'),
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text('${s(product['seller_name'], '—')} • ${s(product['category'], '—')}'),
          const SizedBox(height: 14),
          _priceRow('السعر العام', storeMoney(product['list_price_syp'])),
          _priceRow(
            'سعر العضو',
            memberPrice == null ? '—' : storeMoney(memberPrice),
          ),
          _priceRow('التوفير', saving == null ? '—' : storeMoney(saving)),
          const Divider(height: 28),
          _row('المخزون', number(product['stock_qty'])),
          _row('طريقة الطلب', _fulfillment(s(product['fulfillment']))),
          _row('الحالة', statusArabic(s(product['status']))),
          _row('المراجعة', statusArabic(s(product['review_state']))),
          if (s(product['description']).isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(s(product['description'])),
          ],
          if (s(product['review_note']).isNotEmpty) ...[
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.comment_outlined),
                title: const Text('ملاحظة المراجعة'),
                subtitle: Text(s(product['review_note'])),
              ),
            ),
          ],
          if (partnerOwned) ...[
            const SizedBox(height: 14),
            const Card(
              child: ListTile(
                leading: Icon(Icons.lock_outline),
                title: Text('عرض مراجعة فقط'),
                subtitle: Text(
                  'تعديل بيانات وصور هذا المنتج يتم من حساب الشريك. الإدارة تعتمد أو ترفض من شاشة المراجعة.',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _priceRow(String label, String value) => Card(
        child: ListTile(
          title: Text(label),
          trailing: Text(
            value,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      );

  static Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      );

  static String _fulfillment(String value) => switch (value) {
        'pickup' => 'استلام',
        'delivery' => 'طريقة تسليم سابقة',
        'both' => 'طريقة تسليم سابقة',
        'digital' => 'رقمي',
        _ => value.isEmpty ? '—' : value,
      };
}
