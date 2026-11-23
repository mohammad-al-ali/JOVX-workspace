import 'package:flutter/material.dart';

import '../../core/theme/admin_tokens.dart';

import '../../core/utils/admin_utils.dart';

class PartnerMemberPreviewScreen extends StatelessWidget {
  final Map<String, dynamic> partner;

  const PartnerMemberPreviewScreen({
    super.key,
    required this.partner,
  });

  @override
  Widget build(BuildContext context) {
    final offers = mapList(partner['offers']).where((row) => b(row['active'])).toList();
    final branches = mapList(partner['branches']).where((row) => s(row['status']) == 'active').toList();
    final description = s(partner['description']);
    final imageUrl = s(partner['image_url']);
    final opening = mapOf(partner['opening_hours']);
    final seller = mapOf(partner['store_seller']);

    return Scaffold(
      backgroundColor: AdminPalette.canvas,
      appBar: AppBar(title: const Text('معاينة كما يراها العضو')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(Icons.visibility_outlined),
                SizedBox(width: 8),
                Expanded(
                  child: Text('هذه معاينة داخل تطبيق الإدارة. لا تنفذ أي عملية عضو فعلية.'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 144,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl.startsWith('https://'))
                        Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (_, _, _) => _fallback(context),
                        )
                      else
                        _fallback(context),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [AdminPalette.mediaFadeStart, Colors.transparent, AdminPalette.mediaFadeEnd],
                          ),
                        ),
                      ),
                      if (_discountPercent(partner) > 0)
                        PositionedDirectional(
                          start: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: AdminPalette.gold,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_discountPercent(partner).toStringAsFixed(0)}%',
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontWeight: FontWeight.w900, color: AdminPalette.forest),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s(partner['name']),
                              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AdminPalette.forest),
                            ),
                          ),
                          const Icon(Icons.verified_rounded, color: AdminPalette.success, size: 19),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          s(partner['category']),
                          if (branches.isNotEmpty) _branchLabel(branches.first),
                        ].where((e) => e.isNotEmpty).join(' · '),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AdminPalette.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (seller.isNotEmpty && s(seller['status']) == 'active') ...[
            const SizedBox(height: 12),
            _tabLikeStore(context, seller),
          ],
          if (offers.isNotEmpty || _discountPercent(partner) > 0) ...[
            const SizedBox(height: 16),
            _sectionTitle('خصمك هنا', Icons.local_offer_outlined),
            const SizedBox(height: 8),
            if (offers.isEmpty)
              _offerCard(
                title: '${_discountPercent(partner).toStringAsFixed(0)}%',
                body: s(partner['benefit_description'], 'على الفاتورة'),
              )
            else
              ...offers.map(
                (offer) => _offerCard(
                  title: '${(d(offer['discount_bps']) / 100).toStringAsFixed(0)}%',
                  body: _offerSummary(offer, branches),
                ),
              ),
          ],
          if (description.length >= 12) ...[
            const SizedBox(height: 16),
            _sectionTitle('لمحة سريعة', Icons.storefront_outlined),
            const SizedBox(height: 8),
            Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(description))),
          ],
          if (branches.isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionTitle(branches.length == 1 ? 'الموقع' : 'الموقع والفروع', Icons.location_on_outlined),
            const SizedBox(height: 8),
            ...branches.map(
              (branch) => Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(s(branch['name'], 'فرع')),
                  subtitle: Text(_branchLabel(branch)),
                  trailing: branch['latitude'] != null && branch['longitude'] != null
                      ? const Icon(Icons.near_me_outlined)
                      : null,
                ),
              ),
            ),
          ],
          if (opening.isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionTitle('ساعات العمل', Icons.schedule_outlined),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(children: _openingRows(opening)),
              ),
            ),
          ],
          if (_links(partner).isNotEmpty) ...[
            const SizedBox(height: 16),
            _sectionTitle('روابط الشريك', Icons.link_rounded),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(spacing: 8, runSpacing: 8, children: _links(partner)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _fallback(BuildContext context) => Container(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(child: Icon(Icons.storefront_outlined, size: 52)),
      );

  double _discountPercent(Map<String, dynamic> row) {
    if (s(row['benefit_type']) == 'perk') return 0;
    return d(row['default_discount_bps']) / 100;
  }

  String _branchLabel(Map<String, dynamic> branch) {
    return [s(branch['city']), s(branch['address'])].where((e) => e.isNotEmpty).join(' · ');
  }

  String _offerSummary(Map<String, dynamic> offer, List<Map<String, dynamic>> branches) {
    final parts = <String>[s(offer['name'], 'عرض خاص')];
    final branchId = s(offer['branch_id']);
    if (branchId.isNotEmpty) {
      final found = branches.where((b) => s(b['id']) == branchId).toList();
      if (found.isNotEmpty) parts.add(s(found.first['name']));
    } else {
      parts.add('كل الفروع');
    }
    if (i(offer['min_bill_syp']) > 0) parts.add('حد أدنى ${money(offer['min_bill_syp'])}');
    if (offer['max_discount_syp'] != null) parts.add('أقصى خصم ${money(offer['max_discount_syp'])}');
    if (offer['usage_limit_per_member'] != null) parts.add('${i(offer['usage_limit_per_member'])} مرة/عضو');
    if (offer['ends_at'] != null) parts.add('حتى ${dateText(offer['ends_at'])}');
    return parts.join(' · ');
  }

  Widget _offerCard({required String title, required String body}) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: AdminPalette.goldSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(title, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(body, style: const TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        ),
      );

  Widget _sectionTitle(String text, IconData icon) => Row(
        children: [
          Icon(icon, size: 20, color: AdminPalette.forest),
          const SizedBox(width: 7),
          Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AdminPalette.forest)),
        ],
      );

  Widget _tabLikeStore(BuildContext context, Map<String, dynamic> seller) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AdminPalette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AdminPalette.line),
        ),
        child: Row(
          children: [
            const Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.info_outline_rounded, size: 18), SizedBox(width: 6), Text('نظرة عامة')],
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(color: AdminPalette.forest, borderRadius: BorderRadius.circular(14)),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.shopping_bag_outlined, size: 18, color: AdminPalette.surface), SizedBox(width: 6), Text('المتجر', style: TextStyle(color: AdminPalette.surface))],
                ),
              ),
            ),
          ],
        ),
      );

  List<Widget> _openingRows(Map<String, dynamic> opening) {
    const names = {
      'sat': 'السبت', 'sun': 'الأحد', 'mon': 'الاثنين', 'tue': 'الثلاثاء',
      'wed': 'الأربعاء', 'thu': 'الخميس', 'fri': 'الجمعة',
    };
    final rows = <Widget>[];
    for (final entry in names.entries) {
      final day = mapOf(opening[entry.key]);
      if (day.isEmpty) continue;
      final text = b(day['closed']) ? 'مغلق' : '${s(day['open'])} – ${s(day['close'])}';
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [Expanded(child: Text(entry.value)), Text(text, textDirection: TextDirection.ltr)]),
      ));
    }
    return rows;
  }

  List<Widget> _links(Map<String, dynamic> row) {
    final result = <Widget>[];
    void add(IconData icon, String label, dynamic value) {
      if (s(value).isEmpty) return;
      result.add(Chip(avatar: Icon(icon, size: 17), label: Text(label)));
    }
    add(Icons.phone_outlined, 'اتصال', row['phone']);
    add(Icons.chat_outlined, 'واتساب', row['whatsapp']);
    add(Icons.camera_alt_outlined, 'Instagram', row['instagram_url']);
    add(Icons.facebook_outlined, 'Facebook', row['facebook_url']);
    add(Icons.language_outlined, 'الموقع', row['website_url']);
    return result;
  }
}
