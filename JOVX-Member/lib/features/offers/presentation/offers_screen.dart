import 'package:flutter/material.dart';
import '../../../core/design/jovx_colors.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_image_headers.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../../ads/data/ads_repository.dart';
import '../../ads/presentation/ad_widgets.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class OffersScreen extends StatefulWidget {
  final JovxController controller;

  const OffersScreen({
    super.key,
    required this.controller,
  });

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final TextEditingController search = TextEditingController();
  late final AdsRepository adsRepository;

  String category = 'الكل';

  @override
  void initState() {
    super.initState();
    adsRepository = AdsRepository(sessions: widget.controller.sessions);
    search.addListener(_changed);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.loadCatalog();
    });
  }

  @override
  void dispose() {
    search.removeListener(_changed);
    search.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _refresh() async {
    await widget.controller.loadCatalog(force: true);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final catalog = controller.catalog;

        final allItems = catalog == null
            ? const <OfferDisplayItem>[]
            : buildOfferDisplayItems(catalog);

        final categories = <String>{
          'الكل',
          ...allItems.map((e) => e.partner.category),
        }.toList();

        if (!categories.contains(category)) {
          category = 'الكل';
        }

        final query = search.text.trim().toLowerCase();

        final items = allItems.where((item) {
          if (category != 'الكل' &&
              item.partner.category != category) {
            return false;
          }

          if (query.isEmpty) return true;

          return item.partner.name.toLowerCase().contains(query) ||
              item.partner.category.toLowerCase().contains(query) ||
              item.title.toLowerCase().contains(query);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('عروض JOVX'),
            actions: [
              IconButton(
                tooltip: 'تحديث',
                onPressed: controller.catalogLoading
                    ? null
                    : () => controller.loadCatalog(force: true),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                _introCard(context, allItems),
                const SizedBox(height: 14),
                TextField(
                  controller: search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'ابحث عن شريك أو عرض',
                    border: const OutlineInputBorder(),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'مسح البحث',
                            onPressed: search.clear,
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final value = categories[index];
                      return ChoiceChip(
                        selected: category == value,
                        label: Text(value),
                        onSelected: (_) {
                          setState(() => category = value);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                if (controller.loggedIn && catalog != null)
                  JovxAdSlot(
                    repository: adsRepository,
                    placement: 'offers_featured',
                    category: category == 'الكل' ? '' : category,
                    partners: catalog.partners,
                    compact: true,
                    onPartnerTap: (partner) => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PartnerDetailsScreen(
                          controller: controller,
                          partner: partner,
                          userLatitude: controller.userLatitude,
                          userLongitude: controller.userLongitude,
                        ),
                      ),
                    ),
                  ),
                if (catalog == null &&
                    (controller.catalogLoading ||
                        controller.catalogError.isEmpty))
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(JovxSpacing.lg),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 12),
                          Text('جاري تحميل عروض JOVX...'),
                        ],
                      ),
                    ),
                  )
                else if (catalog == null)
                  _errorCard(context)
                else if (items.isEmpty)
                  _emptyCard(query.isNotEmpty || category != 'الكل')
                else
                  ...items.map(
                    (item) => _offerCard(context, item),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _introCard(
    BuildContext context,
    List<OfferDisplayItem> items,
  ) {
    final highest = items.isEmpty ? 0.0 : items.first.discount;
    final specialCount = items.where((e) => !e.standardDiscount).length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(JovxRadii.xl),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            child: Icon(Icons.local_offer_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'كل فرص التوفير في مكان واحد',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  items.isEmpty
                      ? 'ستظهر هنا الخصومات والعروض المنشورة.'
                      : '${items.length} فرصة · $specialCount عرض خاص',
                ),
              ],
            ),
          ),
          if (highest > 0)
            Column(
              children: [
                const Text(
                  'حتى',
                  style: TextStyle(fontSize: 11),
                ),
                Text(
                  '${_discount(highest)}%',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _offerCard(
    BuildContext context,
    OfferDisplayItem item,
  ) {
    final partner = item.partner;
    final offer = item.offer;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PartnerDetailsScreen(
              controller: widget.controller,
              partner: partner,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: partner.imageUrl.isNotEmpty
                      ? JovxCachedNetworkImage(
                          url: partner.imageUrl,
                          headers: jovxImageHeaders(partner.imageUrl),
                          fit: BoxFit.cover,
                          cacheWidth: 128,
                          networkWidth: 180,
                          placeholderBuilder: () => const ColoredBox(
                            color: JovxColors.softWhite,
                            child: Icon(Icons.storefront_outlined),
                          ),
                          errorBuilder: () => const ColoredBox(
                            color: JovxColors.softWhite,
                            child: Icon(Icons.storefront_outlined),
                          ),
                        )
                      : const ColoredBox(
                          color: JovxColors.softWhite,
                          child: Icon(Icons.storefront_outlined),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            partner.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primaryContainer,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${_discount(item.discount)}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      partner.category,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (offer != null &&
                        offer.minBillSyp > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        'الحد الأدنى للفاتورة: ${_money(offer.minBillSyp)} SYP',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    if (offer != null &&
                        offer.maxDiscountSyp > 0)
                      Text(
                        'أقصى خصم: ${_money(offer.maxDiscountSyp)} SYP',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (offer?.endsAt != null)
                      Text(
                        'ينتهي ${_date(offer!.endsAt!)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (partner.location.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              partner.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_left),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 38),
            const SizedBox(height: 10),
            const Text(
              'تعذر تحميل العروض',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            Text(
              widget.controller.catalogError,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: widget.controller.catalogLoading
                  ? null
                  : () => widget.controller.loadCatalog(force: true),
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(bool filtered) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.lg),
        child: Column(
          children: [
            const Icon(Icons.local_offer_outlined, size: 44),
            const SizedBox(height: 10),
            Text(
              filtered
                  ? 'لا توجد نتائج مطابقة'
                  : 'لا توجد عروض أو خصومات منشورة حالياً',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (filtered) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  search.clear();
                  setState(() => category = 'الكل');
                },
                child: const Text('إظهار كل العروض'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OfferDisplayItem {
  final PartnerSummary partner;
  final PartnerOffer? offer;
  final double discount;
  final String title;
  final bool standardDiscount;

  const OfferDisplayItem({
    required this.partner,
    required this.offer,
    required this.discount,
    required this.title,
    required this.standardDiscount,
  });
}

List<OfferDisplayItem> buildOfferDisplayItems(
  PublicCatalog catalog,
) {
  final result = <OfferDisplayItem>[];

  for (final partner in catalog.partners) {
    if (partner.offers.isNotEmpty) {
      for (final offer in partner.offers) {
        if (offer.discount <= 0) continue;

        result.add(
          OfferDisplayItem(
            partner: partner,
            offer: offer,
            discount: offer.discount,
            title: offer.name.trim().isEmpty
                ? 'عرض JOVX'
                : offer.name.trim(),
            standardDiscount: false,
          ),
        );
      }
    } else {
      final discount = partner.defaultDiscount > 0
          ? partner.defaultDiscount
          : partner.discount;

      if (discount <= 0) continue;

      result.add(
        OfferDisplayItem(
          partner: partner,
          offer: null,
          discount: discount,
          title: 'خصم أعضاء JOVX',
          standardDiscount: true,
        ),
      );
    }
  }

  result.sort((a, b) {
    final byDiscount = b.discount.compareTo(a.discount);
    if (byDiscount != 0) return byDiscount;
    return a.partner.name.compareTo(b.partner.name);
  });

  return result;
}

String _discount(double value) {
  return value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
}

String _money(int value) => JovxCurrency.format(value);

String _date(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  return '$day/$month/${value.year}';
}
