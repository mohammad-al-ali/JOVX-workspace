class PartnerProfileDayHours {
  final bool configured;
  final bool closed;
  final String open;
  final String close;

  const PartnerProfileDayHours({
    required this.configured,
    required this.closed,
    required this.open,
    required this.close,
  });

  const PartnerProfileDayHours.unset()
      : configured = false,
        closed = false,
        open = '09:00',
        close = '22:00';

  factory PartnerProfileDayHours.fromJson(dynamic raw) {
    if (raw is! Map) {
      return const PartnerProfileDayHours.unset();
    }
    final map = Map<String, dynamic>.from(raw);
    if (map['closed'] == true) {
      return const PartnerProfileDayHours(
        configured: true,
        closed: true,
        open: '09:00',
        close: '22:00',
      );
    }
    final open = (map['open'] ?? '').toString();
    final close = (map['close'] ?? '').toString();
    if (open.isEmpty || close.isEmpty) {
      return const PartnerProfileDayHours.unset();
    }
    return PartnerProfileDayHours(
      configured: true,
      closed: false,
      open: open,
      close: close,
    );
  }

  Map<String, dynamic>? toJsonOrNull() {
    if (!configured) return null;
    if (closed) return const {'closed': true};
    return {
      'closed': false,
      'open': open,
      'close': close,
    };
  }

  PartnerProfileDayHours copyWith({
    bool? configured,
    bool? closed,
    String? open,
    String? close,
  }) {
    return PartnerProfileDayHours(
      configured: configured ?? this.configured,
      closed: closed ?? this.closed,
      open: open ?? this.open,
      close: close ?? this.close,
    );
  }
}

class PartnerProfileBranch {
  final String id;
  final String name;
  final String city;
  final String address;
  final double? latitude;
  final double? longitude;

  const PartnerProfileBranch({
    required this.id,
    required this.name,
    required this.city,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  factory PartnerProfileBranch.fromJson(dynamic raw) {
    final map = raw is Map
        ? Map<String, dynamic>.from(raw)
        : const <String, dynamic>{};
    return PartnerProfileBranch(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? 'الفرع الرئيسي').toString(),
      city: (map['city'] ?? '').toString(),
      address: (map['address'] ?? '').toString(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
    );
  }
}

class PartnerProfileData {
  static const dayKeys = <String>[
    'sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri',
  ];

  final String id;
  final String name;
  final String status;
  final String category;
  final String description;
  final String imageUrl;
  final String phone;
  final String whatsapp;
  final String instagramUrl;
  final String facebookUrl;
  final String websiteUrl;
  final int defaultDiscountBps;
  final String benefitType;
  final String benefitDescription;
  final Map<String, PartnerProfileDayHours> openingHours;
  final PartnerProfileBranch branch;
  final bool canEditPublicProfile;
  final bool canEditSensitive;

  const PartnerProfileData({
    required this.id,
    required this.name,
    required this.status,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.phone,
    required this.whatsapp,
    required this.instagramUrl,
    required this.facebookUrl,
    required this.websiteUrl,
    required this.defaultDiscountBps,
    required this.benefitType,
    required this.benefitDescription,
    required this.openingHours,
    required this.branch,
    required this.canEditPublicProfile,
    required this.canEditSensitive,
  });

  factory PartnerProfileData.fromJson(Map<String, dynamic> json) {
    final partner = Map<String, dynamic>.from(
      json['partner'] as Map? ?? const {},
    );
    final permissions = Map<String, dynamic>.from(
      json['permissions'] as Map? ?? const {},
    );
    final rawHours = Map<String, dynamic>.from(
      partner['opening_hours'] as Map? ?? const {},
    );
    return PartnerProfileData(
      id: (partner['id'] ?? '').toString(),
      name: (partner['name'] ?? 'شريك JOVX').toString(),
      status: (partner['status'] ?? '').toString(),
      category: (partner['category'] ?? '').toString(),
      description: (partner['description'] ?? '').toString(),
      imageUrl: (partner['image_url'] ?? '').toString(),
      phone: (partner['phone'] ?? '').toString(),
      whatsapp: (partner['whatsapp'] ?? '').toString(),
      instagramUrl: (partner['instagram_url'] ?? '').toString(),
      facebookUrl: (partner['facebook_url'] ?? '').toString(),
      websiteUrl: (partner['website_url'] ?? '').toString(),
      defaultDiscountBps:
          (partner['default_discount_bps'] as num?)?.toInt() ?? 0,
      benefitType: (partner['benefit_type'] ?? '').toString(),
      benefitDescription:
          (partner['benefit_description'] ?? '').toString(),
      openingHours: {
        for (final day in dayKeys)
          day: PartnerProfileDayHours.fromJson(rawHours[day]),
      },
      branch: PartnerProfileBranch.fromJson(json['branch']),
      canEditPublicProfile:
          permissions['can_edit_public_profile'] == true,
      canEditSensitive: permissions['can_edit_sensitive'] == true,
    );
  }

  Map<String, dynamic> openingHoursJson() {
    final out = <String, dynamic>{};
    for (final entry in openingHours.entries) {
      final value = entry.value.toJsonOrNull();
      if (value != null) out[entry.key] = value;
    }
    return out;
  }
}
