import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/catalog/data/catalog_repository.dart';
import '../diagnostics/jovx_performance_telemetry.dart';
import '../../features/member/data/member_repository.dart';

class AppCache {
  static const _memberKey = 'jovx.cache.member.v1';
  static const _catalogKey = 'jovx.cache.catalog.v1';
  static const _memberSavedAtKey = 'jovx.cache.member.saved_at.v1';
  static const _catalogSavedAtKey = 'jovx.cache.catalog.saved_at.v1';
  static const _catalogFreshAge = Duration(hours: 24);
  static const _catalogRetention = Duration(days: 30);
  static const _secure = FlutterSecureStorage();

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String?> _loadMemberRaw() async {
    final secureRaw = await _secure.read(key: _memberKey);
    if (secureRaw != null && secureRaw.isNotEmpty) return secureRaw;

    // One-time migration from the pre-hardening SharedPreferences cache.
    final prefs = await _prefs;
    final legacyRaw = prefs.getString(_memberKey);
    if (legacyRaw == null || legacyRaw.isEmpty) return null;

    await _secure.write(key: _memberKey, value: legacyRaw);
    final legacySavedAt = prefs.getInt(_memberSavedAtKey);
    if (legacySavedAt != null) {
      await _secure.write(
        key: _memberSavedAtKey,
        value: legacySavedAt.toString(),
      );
    }
    await Future.wait([
      prefs.remove(_memberKey),
      prefs.remove(_memberSavedAtKey),
    ]);
    return legacyRaw;
  }

  Future<MemberSnapshot?> loadMember() async {
    final stopwatch = Stopwatch()..start();
    try {
      final raw = await _loadMemberRaw();
      if (raw == null || raw.isEmpty) {
        JovxPerformanceTelemetry.recordCacheMiss('app.member');
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: 'app.member',
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'miss',
        );
        return null;
      }
      final json = jsonDecode(raw);
      if (json is! Map) {
        JovxPerformanceTelemetry.recordCacheError('app.member');
        return null;
      }
      final map = Map<String, dynamic>.from(json);
      final member = MemberSnapshot(
        name: (map['name'] ?? '').toString(),
        phone: (map['phone'] ?? '').toString(),
        memberNumber: (map['member_number'] ?? '').toString(),
        status: (map['status'] ?? '').toString(),
        planNameAr: (map['plan_name_ar'] ?? '').toString(),
        expiresAt: DateTime.tryParse(
          (map['expires_at'] ?? '').toString(),
        ),
        familySlots: (map['family_slots'] as num?)?.toInt() ?? 0,
        daysRemaining: (map['days_remaining'] as num?)?.toInt() ?? 0,
        savings: (map['savings'] as num?)?.toInt() ?? 0,
        points: (map['points'] as num?)?.toInt() ?? 0,
        avatarUrl: (map['avatar_url'] ?? '').toString(),
        membershipKind: (map['membership_kind'] ?? 'primary').toString(),
        primaryMembershipId: (map['primary_membership_id'] ?? '').toString(),
        paidAmount: (map['paid_amount'] as num?)?.toInt(),
        recentTransactions: (map['recent_transactions'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
      JovxPerformanceTelemetry.recordCacheHit('app.member');
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: 'app.member',
        durationMs: stopwatch.elapsedMilliseconds,
      );
      return member;
    } catch (_) {
      JovxPerformanceTelemetry.recordCacheError('app.member');
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: 'app.member',
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: 'error',
      );
      return null;
    }
  }

  Future<void> saveMember(MemberSnapshot member) async {
    await _secure.write(
      key: _memberKey,
      value: jsonEncode({
        'name': member.name,
        'phone': member.phone,
        'member_number': member.memberNumber,
        'status': member.status,
        'plan_name_ar': member.planNameAr,
        'expires_at': member.expiresAt?.toIso8601String(),
        'family_slots': member.familySlots,
        'days_remaining': member.daysRemaining,
        'savings': member.savings,
        'points': member.points,
        'avatar_url': member.avatarUrl,
        'membership_kind': member.membershipKind,
        'primary_membership_id': member.primaryMembershipId,
        'paid_amount': member.paidAmount,
        'recent_transactions': member.recentTransactions,
      }),
    );
    await _secure.write(
      key: _memberSavedAtKey,
      value: DateTime.now().millisecondsSinceEpoch.toString(),
    );
    final prefs = await _prefs;
    await Future.wait([
      prefs.remove(_memberKey),
      prefs.remove(_memberSavedAtKey),
    ]);
    JovxPerformanceTelemetry.recordCacheWrite('app.member');
  }

  Future<void> clearMember() async {
    final prefs = await _prefs;
    await Future.wait([
      _secure.delete(key: _memberKey),
      _secure.delete(key: _memberSavedAtKey),
      prefs.remove(_memberKey),
      prefs.remove(_memberSavedAtKey),
    ]);
  }

  Future<DateTime?> loadCatalogSavedAt() async {
    try {
      final prefs = await _prefs;
      final savedAt = prefs.getInt(_catalogSavedAtKey);
      if (savedAt == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(savedAt);
    } catch (_) {
      return null;
    }
  }

  Future<PublicCatalog?> loadCatalog() async {
    final stopwatch = Stopwatch()..start();
    try {
      final prefs = await _prefs;
      final savedAt = prefs.getInt(_catalogSavedAtKey);
      if (savedAt == null) {
        JovxPerformanceTelemetry.recordCacheMiss('app.catalog');
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: 'app.catalog',
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'miss',
        );
        return null;
      }

      final age = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(savedAt),
      );
      if (!age.isNegative && age > _catalogRetention) {
        JovxPerformanceTelemetry.recordCacheMiss('app.catalog');
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: 'app.catalog',
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'expired',
        );
        return null;
      }

      final raw = prefs.getString(_catalogKey);
      if (raw == null || raw.isEmpty) {
        JovxPerformanceTelemetry.recordCacheMiss('app.catalog');
        JovxPerformanceTelemetry.recordDuration(
          category: 'cache_read',
          name: 'app.catalog',
          durationMs: stopwatch.elapsedMilliseconds,
          outcome: 'miss',
        );
        return null;
      }
      final json = jsonDecode(raw);
      if (json is! Map) {
        JovxPerformanceTelemetry.recordCacheError('app.catalog');
        return null;
      }
      final map = Map<String, dynamic>.from(json);

      final partners = dedupePartnerSummaries(
        (map['partners'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (row) => PartnerSummary.fromJson(
                Map<String, dynamic>.from(row),
              ),
            )
            .where((p) => p.id.trim().isNotEmpty)
            .toList(),
      );

      final catalog = PublicCatalog(
        partners: partners,
        membershipPrice:
            (map['membership_price'] as num?)?.toInt() ?? 190000,
      );
      JovxPerformanceTelemetry.recordCacheHit('app.catalog');
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: 'app.catalog',
        durationMs: stopwatch.elapsedMilliseconds,
        detail: 'partners=${partners.length}',
      );
      return catalog;
    } catch (_) {
      JovxPerformanceTelemetry.recordCacheError('app.catalog');
      JovxPerformanceTelemetry.recordDuration(
        category: 'cache_read',
        name: 'app.catalog',
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: 'error',
      );
      return null;
    }
  }

  Future<void> saveCatalog(PublicCatalog catalog) async {
    final prefs = await _prefs;
    await prefs.setString(
      _catalogKey,
      jsonEncode({
        'membership_price': catalog.membershipPrice,
        'partners': catalog.partners
            .map(
              (p) => {
                'id': p.id,
                'slug': p.slug,
                'name': p.name,
                'category': p.category,
                'icon': p.icon,
                'default_discount_bps':
                    (p.defaultDiscount * 100).round(),
                'best_discount_bps': (p.discount * 100).round(),
                'image_url': p.imageUrl,
                'description': p.description,
                'featured': p.featured,
                'created_at': p.createdAt?.toUtc().toIso8601String(),
                'phone': p.phone,
                'whatsapp': p.whatsapp,
                'instagram_url': p.instagramUrl,
                'facebook_url': p.facebookUrl,
                'website_url': p.websiteUrl,
                'opening_hours': p.openingHours,
                'branches': p.branches
                    .map(
                      (b) => {
                        'id': b.id,
                        'name': b.name,
                        'city': b.city,
                        'address': b.address,
                        'latitude': b.latitude,
                        'longitude': b.longitude,
                      },
                    )
                    .toList(),
                'offers': p.offers
                    .map(
                      (o) => {
                        'id': o.id,
                        'branch_id':
                            o.branchId.isEmpty ? null : o.branchId,
                        'name': o.name,
                        'discount_bps': (o.discount * 100).round(),
                        'min_bill_syp': o.minBillSyp,
                        'max_discount_syp': o.maxDiscountSyp,
                        'starts_at': o.startsAt?.toUtc().toIso8601String(),
                        'ends_at': o.endsAt?.toUtc().toIso8601String(),
                        'usage_limit_per_member': o.usageLimitPerMember,
                      },
                    )
                    .toList(),
              },
            )
            .toList(),
      }),
    );
    await prefs.setInt(
      _catalogSavedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    JovxPerformanceTelemetry.recordCacheWrite('app.catalog');
  }

  Future<AppCacheDiagnostics> diagnostics() async {
    final prefs = await _prefs;

    final memberRaw = await _secure.read(key: _memberKey) ?? '';
    final catalogRaw = prefs.getString(_catalogKey) ?? '';
    final memberSavedAtMs = int.tryParse(
      await _secure.read(key: _memberSavedAtKey) ?? '',
    );
    final catalogSavedAtMs = prefs.getInt(_catalogSavedAtKey);

    DateTime? fromMs(int? value) {
      if (value == null) return null;
      return DateTime.fromMillisecondsSinceEpoch(value);
    }

    final memberSavedAt = fromMs(memberSavedAtMs);
    final catalogSavedAt = fromMs(catalogSavedAtMs);

    return AppCacheDiagnostics(
      memberPresent: memberRaw.isNotEmpty,
      memberBytes: memberRaw.length,
      memberSavedAt: memberSavedAt,
      catalogPresent: catalogRaw.isNotEmpty,
      catalogBytes: catalogRaw.length,
      catalogSavedAt: catalogSavedAt,
      catalogFresh: catalogSavedAt != null &&
          DateTime.now().difference(catalogSavedAt) <=
              _catalogFreshAge,
    );
  }

}


class AppCacheDiagnostics {
  final bool memberPresent;
  final int memberBytes;
  final DateTime? memberSavedAt;
  final bool catalogPresent;
  final int catalogBytes;
  final DateTime? catalogSavedAt;
  final bool catalogFresh;

  const AppCacheDiagnostics({
    required this.memberPresent,
    required this.memberBytes,
    required this.memberSavedAt,
    required this.catalogPresent,
    required this.catalogBytes,
    required this.catalogSavedAt,
    required this.catalogFresh,
  });
}
