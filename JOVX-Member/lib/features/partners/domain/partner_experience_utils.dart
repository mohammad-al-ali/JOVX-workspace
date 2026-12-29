
import 'package:geolocator/geolocator.dart';

import '../../catalog/data/catalog_repository.dart';
import '../../../core/localization/jovx_l10n.dart';

enum PartnerSmartFilter {
  all,
  nearby,
  discount,
}

class PartnerOpenStatus {
  final String label;
  final bool? open;

  const PartnerOpenStatus({
    required this.label,
    required this.open,
  });
}

bool partnerIsNew(
  PartnerSummary partner, {
  DateTime? now,
}) {
  final created = partner.createdAt;
  if (created == null) return false;

  final current = now ?? DateTime.now();
  final age = current.difference(created);

  return !age.isNegative &&
      age <= const Duration(days: 30);
}

PartnerOpenStatus partnerOpenStatus(
  PartnerSummary partner, {
  DateTime? now,
}) {
  final hours = partner.openingHours;

  if (hours.isEmpty) {
    return PartnerOpenStatus(
      label: jovxL10n.partnerHoursUnknown,
      open: null,
    );
  }

  // Branch hours are Syrian wall time, independent of the phone timezone.
  // Explicit `now` is wall time for deterministic tests.
  final current = now ?? DateTime.now().toUtc().add(const Duration(hours: 3));
  const keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  final today = hours[keys[current.weekday - 1]];
  final previous = hours[keys[(current.weekday + 5) % 7]];
  final minute = current.hour * 60 + current.minute;

  bool valid(Map row) => row['closed'] != true &&
      _minutes('${row['open'] ?? ''}') != null &&
      _minutes('${row['close'] ?? ''}') != null;
  // An overnight shift belongs to its starting day, including a holiday's dawn.
  if (previous is Map && valid(previous)) {
    final start = _minutes('${previous['open']}')!;
    final end = _minutes('${previous['close']}')!;
    if (end < start && minute < end) {
      return PartnerOpenStatus(label: jovxL10n.partnerOpenNow, open: true);
    }
  }
  if (today is! Map) return PartnerOpenStatus(label: jovxL10n.partnerHoursUnknown, open: null);
  if (today['closed'] == true) return PartnerOpenStatus(label: jovxL10n.partnerClosedToday, open: false);
  if (!valid(today)) return PartnerOpenStatus(label: jovxL10n.partnerHoursUnknown, open: null);
  final start = _minutes('${today['open']}')!;
  final end = _minutes('${today['close']}')!;
  final isOpen = (start == 0 && end == 1439) ||
      (end < start ? minute >= start : minute >= start && minute < end);
  return PartnerOpenStatus(label: isOpen ? jovxL10n.partnerOpenNow : jovxL10n.partnerClosedNow, open: isOpen);
}

String normalizePartnerCategory(String value) {
  final category = value.trim();
  return category == 'خدمات' ? 'الخدمات' : category;
}

String normalizePartnerSearch(String value) => value.toLowerCase()
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ').trim();

double? partnerDistanceKm(
  PartnerSummary partner, {
  required double? latitude,
  required double? longitude,
}) {
  if (latitude == null || longitude == null) {
    return null;
  }

  double? best;

  for (final branch in partner.branches) {
    final lat = branch.latitude;
    final lng = branch.longitude;

    if (lat == null || lng == null) continue;

    final meters = Geolocator.distanceBetween(
      latitude,
      longitude,
      lat,
      lng,
    );

    final km = meters / 1000;

    if (best == null || km < best) {
      best = km;
    }
  }

  return best;
}

List<PartnerSummary> partnerDiscoveryRows({
  required List<PartnerSummary> source,
  required PartnerSmartFilter filter,
  required String query,
  required String category,
  required double? latitude,
  required double? longitude,
}) {
  final q = normalizePartnerSearch(query);

  var rows = source.where((partner) {
    if (category != jovxL10n.commonAll &&
        normalizePartnerCategory(partner.category) != normalizePartnerCategory(category)) {
      return false;
    }

    if (q.isEmpty) return true;

    final haystack = normalizePartnerSearch([
      partner.name,
      partner.category,
      partner.location,
      partner.description,
    ].join(' '));

    return q.split(' ').every(haystack.contains);
  }).toList();

  switch (filter) {
    case PartnerSmartFilter.discount:
      rows.sort((a, b) {
        final order = b.discount.compareTo(a.discount);
        if (order != 0) return order;
        return a.name.compareTo(b.name);
      });
      break;

    case PartnerSmartFilter.nearby:
      if (latitude != null && longitude != null) {
        rows.sort((a, b) {
          final da = partnerDistanceKm(
                a,
                latitude: latitude,
                longitude: longitude,
              ) ??
              double.infinity;

          final db = partnerDistanceKm(
                b,
                latitude: latitude,
                longitude: longitude,
              ) ??
              double.infinity;

          final order = da.compareTo(db);

          if (order != 0) return order;
          return a.name.compareTo(b.name);
        });
      }
      break;

    case PartnerSmartFilter.all:
      rows.sort((a, b) {
        final featuredOrder =
            (b.featured ? 1 : 0).compareTo(
          a.featured ? 1 : 0,
        );

        if (featuredOrder != 0) return featuredOrder;

        final aDate = a.createdAt ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ??
            DateTime.fromMillisecondsSinceEpoch(0);

        final dateOrder = bDate.compareTo(aDate);

        if (dateOrder != 0) return dateOrder;
        return a.name.compareTo(b.name);
      });
      break;
  }

  return rows;
}

/// The Google Maps link of the partner's [branch]: its coordinates when it has
/// them (all the link carries, never the member's position), else the partner's
/// name with the branch's city and address as a text search.
Uri partnerDirectionsUri(String partnerName, PartnerBranch branch) {
  final hasCoordinates = branch.latitude != null && branch.longitude != null;
  final query = hasCoordinates
      ? '${branch.latitude},${branch.longitude}'
      : [
          partnerName,
          branch.city,
          branch.address,
        ].where((e) => e.trim().isNotEmpty).join(' ');
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': query,
  });
}

String partnerDistanceText(double km) {
  if (km < 1) {
    final meters = (km * 1000).round();
    return jovxL10n.distanceMeters(meters);
  }

  return jovxL10n.distanceKilometers(km.toStringAsFixed(km < 10 ? 1 : 0));
}

String partnerProfileSubtitle(PartnerSummary partner) {
  final description = _cleanText(partner.description);
  final name = _cleanText(partner.name);

  if (description.isNotEmpty &&
      description.length <= 48 &&
      !_sameMeaning(description, name)) {
    return description;
  }

  return switch (partner.category.trim()) {
    'الطعام' => jovxL10n.partnerSubtitleFood,
    'الهواتف' => jovxL10n.partnerSubtitlePhones,
    'الصحة' => jovxL10n.partnerSubtitleHealth,
    'الجمال' => jovxL10n.partnerSubtitleBeauty,
    'التعليم' => jovxL10n.partnerSubtitleEducation,
    'الترفيه' => jovxL10n.partnerSubtitleEntertainment,
    'التسوق' => jovxL10n.partnerSubtitleShopping,
    'الخدمات' => jovxL10n.partnerSubtitleServices,
    final value when value.isNotEmpty => value,
    _ => jovxL10n.commonPartnerFallback,
  };
}

bool partnerHasMeaningfulAbout(PartnerSummary partner) {
  final description = _cleanText(partner.description);
  if (description.length < 50) return false;
  if (_sameMeaning(description, _cleanText(partner.name))) return false;
  return true;
}

String partnerOfferValueLabel(PartnerOffer offer) {
  if (offer.discount > 0) {
    return '${_formatDiscount(offer.discount)}%';
  }

  final cash = RegExp(r'(\d+(?:[\.,]\d+)?)\s*\$')
      .firstMatch(offer.name);
  if (cash != null) {
    return '${cash.group(1)}\$';
  }

  return jovxL10n.partnerOfferFallbackValue;
}

String partnerOfferDisplayTitle(
  PartnerOffer offer, {
  String? fallback,
}) {
  return partnerCleanBenefitTitle(
    offer.name,
    discount: offer.discount,
    fallback: fallback,
  );
}

String partnerCleanBenefitTitle(
  String raw, {
  required double discount,
  String? fallback,
}) {
  var text = _cleanText(raw);
  final onEmpty = fallback ?? jovxL10n.partnerOfferOnInvoice;
  if (text.isEmpty) return onEmpty;

  text = text.replaceFirst(
    RegExp(r'^خصم\s*', caseSensitive: false),
    '',
  );

  if (discount > 0) {
    final percent = RegExp.escape(_formatDiscount(discount));
    text = text.replaceFirst(
      RegExp('^$percent\\s*%\\s*'),
      '',
    );
  } else {
    text = text.replaceFirst(
      RegExp(r'^\d+(?:[\.,]\d+)?\s*\$\s*'),
      '',
    );
  }

  text = text
      .replaceFirst(RegExp(r'^[\-–—:،,.]+\s*'), '')
      .trim();

  return text.isEmpty ? onEmpty : text;
}

String _formatDiscount(double value) {
  return value.toStringAsFixed(value % 1 == 0 ? 0 : 1);
}

String _cleanText(String value) {
  return value.replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool _sameMeaning(String a, String b) {
  String normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\s\-_—–،,.!?:؛/\\]+'), '');

  final left = normalize(a);
  final right = normalize(b);
  if (left.isEmpty || right.isEmpty) return false;
  return left == right || left.contains(right) || right.contains(left);
}

int? _minutes(String value) {
  final parts = value.split(':');

  if (parts.length != 2) return null;

  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);

  if (hour == null ||
      minute == null ||
      hour < 0 ||
      hour > 23 ||
      minute < 0 ||
      minute > 59) {
    return null;
  }

  return hour * 60 + minute;
}
