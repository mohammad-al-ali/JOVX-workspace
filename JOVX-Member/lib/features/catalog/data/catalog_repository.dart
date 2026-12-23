import '../../../core/location/jovx_location.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';

class PartnerBranch {
  final String id;
  final String name;
  final String city;
  final String address;
  final double? latitude;
  final double? longitude;

  const PartnerBranch({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  String get locationLabel => [city, address]
      .where((value) => value.trim().isNotEmpty)
      .join(' — ');

  factory PartnerBranch.fromJson(Map<String, dynamic> json) {
    final lat = _asDouble(json['latitude']);
    final lng = _asDouble(json['longitude']);
    final valid = validCoordinates(lat, lng);
    return PartnerBranch(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      latitude: valid ? lat : null,
      longitude: valid ? lng : null,
    );
  }
}

class PartnerOffer {
  final String id;
  final String branchId;
  final String name;
  final double discount;
  final int minBillSyp;
  final int maxDiscountSyp;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int? usageLimitPerMember;

  const PartnerOffer({
    required this.id,
    required this.branchId,
    required this.name,
    required this.discount,
    required this.minBillSyp,
    required this.maxDiscountSyp,
    required this.startsAt,
    required this.endsAt,
    required this.usageLimitPerMember,
  });

  factory PartnerOffer.fromJson(Map<String, dynamic> json) {
    final bps = (json['discount_bps'] as num?)?.toDouble() ?? 0;
    return PartnerOffer(
      id: (json['id'] ?? '').toString(),
      branchId: (json['branch_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      discount: bps / 100,
      minBillSyp: (json['min_bill_syp'] as num?)?.toInt() ?? 0,
      maxDiscountSyp:
          (json['max_discount_syp'] as num?)?.toInt() ?? 0,
      startsAt: _date(json['starts_at']),
      endsAt: _date(json['ends_at']),
      usageLimitPerMember:
          (json['usage_limit_per_member'] as num?)?.toInt(),
    );
  }
}

class PartnerSummary {
  final String id;
  final String slug;
  final String name;
  final String category;
  final String icon;
  final double discount;
  final double defaultDiscount;
  final String imageUrl;
  final String description;
  final String benefitDescription;
  final String location;
  final bool featured;
  final DateTime? createdAt;
  final String phone;
  final String whatsapp;
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;
  final Map<String, dynamic> openingHours;
  final List<PartnerBranch> branches;
  final List<PartnerOffer> offers;

  const PartnerSummary({
    required this.id,
    required this.slug,
    required this.name,
    required this.category,
    required this.discount,
    required this.imageUrl,
    required this.description,
    this.benefitDescription = '',
    required this.location,
    required this.featured,
    this.createdAt,
    this.icon = 'storefront',
    this.defaultDiscount = 0,
    this.phone = '',
    this.whatsapp = '',
    this.instagramUrl = '',
    this.facebookUrl = '',
    this.websiteUrl = '',
    this.openingHours = const <String, dynamic>{},
    this.branches = const <PartnerBranch>[],
    this.offers = const <PartnerOffer>[],
  });

  /// The same partner with another picture or links; a null argument keeps what is there.
  PartnerSummary copyWith({String? imageUrl, String? instagramUrl, String? facebookUrl, String? websiteUrl}) =>
      PartnerSummary(
        id: id,
        slug: slug,
        name: name,
        category: category,
        discount: discount,
        imageUrl: imageUrl ?? this.imageUrl,
        description: description,
        benefitDescription: benefitDescription,
        location: location,
        featured: featured,
        createdAt: createdAt,
        icon: icon,
        defaultDiscount: defaultDiscount,
        phone: phone,
        whatsapp: whatsapp,
        instagramUrl: instagramUrl ?? this.instagramUrl,
        facebookUrl: facebookUrl ?? this.facebookUrl,
        websiteUrl: websiteUrl ?? this.websiteUrl,
        openingHours: openingHours,
        branches: branches,
        offers: offers,
      );

  factory PartnerSummary.fromJson(Map<String, dynamic> p) {
    final branches = (p['branches'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) => PartnerBranch.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();

    final offers = (p['offers'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) => PartnerOffer.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();

    final bestBps =
        (p['best_discount_bps'] ?? p['default_discount_bps'] ?? 0)
            as num;
    final defaultBps = (p['default_discount_bps'] ?? 0) as num;
    final firstLocation =
        branches.isEmpty ? '' : branches.first.locationLabel;

    return PartnerSummary(
      id: (p['id'] ?? '').toString(),
      slug: (p['slug'] ?? '').toString(),
      name: (p['name'] ?? '').toString(),
      category: (p['category'] ?? 'خدمات').toString(),
      icon: (p['icon'] ?? 'storefront').toString(),
      discount: bestBps.toDouble() / 100,
      defaultDiscount: defaultBps.toDouble() / 100,
      imageUrl: _stablePartnerImageUrl(p['image_url']),
      description: (p['description'] ?? '').toString(),
      benefitDescription: (p['benefit_description'] ?? '').toString(),
      location: firstLocation,
      featured: p['featured'] == true,
      createdAt: _date(p['created_at']),
      phone: (p['phone'] ?? '').toString(),
      whatsapp: (p['whatsapp'] ?? '').toString(),
      instagramUrl: (p['instagram_url'] ?? '').toString(),
      facebookUrl: (p['facebook_url'] ?? '').toString(),
      websiteUrl: (p['website_url'] ?? '').toString(),
      openingHours: Map<String, dynamic>.from(
        p['opening_hours'] as Map? ?? const {},
      ),
      branches: branches,
      offers: offers,
    );
  }
}

class PublicCatalog {
  final List<PartnerSummary> partners;
  final int membershipPrice;

  const PublicCatalog({
    required this.partners,
    required this.membershipPrice,
  });

  PartnerSummary? get bestOffer {
    if (partners.isEmpty) return null;
    final copy = [...partners]
      ..sort((a, b) => b.discount.compareTo(a.discount));
    return copy.first;
  }
}

class CatalogRepository {
  final JovxApi api;

  CatalogRepository({JovxApi? api}) : api = api ?? JovxApi();

  Future<PublicCatalog> load() async {
    final data = await api.function(
      JovxEndpoints.publicAppCatalog,
      method: 'GET',
    );

    final partners = dedupePartnerSummaries(
      (data['partners'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => PartnerSummary.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .where((p) => p.id.trim().isNotEmpty)
          .toList(),
    );

    final plans =
        (data['plans'] as List? ?? const []).whereType<Map>().toList();

    final price = plans.isEmpty
        ? 190000
        : ((plans.first['price_syp'] as num?)?.toInt() ?? 190000);

    return PublicCatalog(
      partners: partners,
      membershipPrice: price,
    );
  }
}

List<PartnerSummary> dedupePartnerSummaries(List<PartnerSummary> rows) {
  final seen = <String>{};
  final out = <PartnerSummary>[];
  for (final partner in rows) {
    final id = partner.id.trim();
    if (id.isEmpty || !seen.add(id)) continue;
    out.add(partner);
  }
  return out;
}

String _stablePartnerImageUrl(dynamic value) {
  final url = (value ?? '').toString().trim();
  if (url.isEmpty) return '';

  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return '';

  final isSupabase = uri.host.endsWith('.supabase.co');
  final isPartnerBucket =
      uri.path.contains('/storage/v1/object/public/partner-images/');

  // Release policy: partner covers must be controlled files in our
  // Supabase partner-images bucket. Reject temporary proxies and
  // third-party random image providers so cards fall back cleanly.
  return isSupabase && isPartnerBucket ? url : '';
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
