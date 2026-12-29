import '../../catalog/data/catalog_repository.dart';
import '../../savings/domain/savings_models.dart';
import '../../../core/localization/jovx_l10n.dart';

class HomeSavingsPartner {
  final String partnerId;
  final String name;
  final int savings;

  const HomeSavingsPartner({
    required this.partnerId,
    required this.name,
    required this.savings,
  });
}

class HomeSavingsCategory {
  final String category;
  final int savings;
  final int percentage;

  const HomeSavingsCategory({
    required this.category,
    required this.savings,
    required this.percentage,
  });
}

/// One coherent savings snapshot for every savings-related Home widget.
///
/// Home intentionally does not fall back to MemberSnapshot.savings. That value
/// can be cached independently from member-savings and was the cause of Home
/// showing a large total while operations and breakdown were empty.
class HomeSavingsSnapshot {
  /// Whole-household savings (the member included).
  final int totalSavings;

  /// Savings made by the signed-in member alone; never above [totalSavings].
  final int personalSavings;
  final int operationCount;
  final int monthSavings;
  final int householdSize;
  final List<HomeSavingsPartner> topPartners;
  final List<HomeSavingsCategory> topCategories;

  const HomeSavingsSnapshot({
    required this.totalSavings,
    required this.personalSavings,
    required this.operationCount,
    required this.monthSavings,
    required this.householdSize,
    required this.topPartners,
    required this.topCategories,
  });

  bool get hasActivity => operationCount > 0;
  bool get hasBreakdown => topCategories.isNotEmpty;

  factory HomeSavingsSnapshot.fromSavings(
    SavingsSnapshot source, {
    List<PartnerSummary> catalogPartners = const <PartnerSummary>[],
  }) {
    final validRows = source.rows
        .where((row) => !row.isReversed && row.discountSyp > 0)
        .toList(growable: false);

    final summaryCombinedCount =
        source.summary.partnerConfirmedCount +
        source.summary.storeCompletedCount;
    var operationCount = source.summary.confirmedCount;
    if (summaryCombinedCount > operationCount) {
      operationCount = summaryCombinedCount;
    }
    if (source.summary.monthTransactions > operationCount) {
      // Monthly confirmed activity is also proof that the member has used the
      // card, and older backend payloads may not populate the all-time count.
      operationCount = source.summary.monthTransactions;
    }
    if (validRows.length > operationCount) {
      operationCount = validRows.length;
    }

    // A balance without any confirmed activity is not allowed to paint Home.
    // This guards against independently cached/legacy balances. If rows prove
    // activity but the server balance is missing, their realized savings are a
    // safe same-response fallback.
    final rowSavings = validRows.fold<int>(
      0,
      (sum, row) => sum + row.discountSyp,
    );
    var sourceTotal = source.familyTotalSavings;
    if (sourceTotal <= 0) sourceTotal = source.totalSavings;
    if (sourceTotal <= 0) sourceTotal = rowSavings;
    if (operationCount > 0 && sourceTotal <= 0) {
      // A realized saving operation cannot coherently have a zero aggregate.
      // Treat the response as an empty activity snapshot rather than showing
      // another contradictory Home state.
      operationCount = 0;
    }
    final totalSavings = operationCount > 0 && sourceTotal > 0
        ? sourceTotal
        : 0;

    final partnerById = <String, PartnerSummary>{
      for (final partner in catalogPartners)
        if (partner.id.trim().isNotEmpty) partner.id.trim(): partner,
    };
    final partnerByName = <String, PartnerSummary>{
      for (final partner in catalogPartners)
        if (partner.name.trim().isNotEmpty)
          _normalizePartnerName(partner.name): partner,
    };

    final partnerTotals = <String, int>{};
    final partnerLabels = <String, String>{};
    final partnerIds = <String, String>{};
    final categoryTotals = <String, int>{};

    for (final row in validRows) {
      final partner =
          partnerById[row.partnerId.trim()] ??
          partnerByName[_normalizePartnerName(row.partnerName)];
      final displayName = (partner?.name.trim().isNotEmpty ?? false)
          ? partner!.name.trim()
          : row.partnerName.trim();
      final safeName = displayName.isEmpty ? jovxL10n.commonPartnerFallback : displayName;
      final partnerKey = _normalizePartnerName(safeName);
      partnerTotals[partnerKey] =
          (partnerTotals[partnerKey] ?? 0) + row.discountSyp;
      partnerLabels[partnerKey] = safeName;
      partnerIds[partnerKey] = partner?.id.trim().isNotEmpty == true
          ? partner!.id.trim()
          : row.partnerId.trim();

      final rawCategory = row.category.trim().isNotEmpty
          ? row.category
          : (partner?.category ?? '');
      final category = _canonicalSavingsCategory(rawCategory);
      categoryTotals[category] =
          (categoryTotals[category] ?? 0) + row.discountSyp;
    }

    final partnerEntries = partnerTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topPartners = partnerEntries
        .take(3)
        .map(
          (entry) => HomeSavingsPartner(
            partnerId: partnerIds[entry.key] ?? '',
            name: partnerLabels[entry.key] ?? jovxL10n.commonPartnerFallback,
            savings: entry.value,
          ),
        )
        .toList(growable: false);

    final categoryEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final visibleCategories = categoryEntries.take(3).toList(growable: false);
    final visibleTotal = visibleCategories.fold<int>(
      0,
      (sum, entry) => sum + entry.value,
    );

    final topCategories = <HomeSavingsCategory>[];
    if (visibleCategories.isNotEmpty && visibleTotal > 0) {
      final exactShares = <double>[
        for (final entry in visibleCategories)
          (entry.value / visibleTotal) * 100,
      ];
      final percentages = <int>[for (final share in exactShares) share.floor()];
      var remaining =
          100 - percentages.fold<int>(0, (sum, value) => sum + value);
      final remainderOrder =
          List<int>.generate(visibleCategories.length, (index) => index)
            ..sort((a, b) {
              final aRemainder = exactShares[a] - percentages[a];
              final bRemainder = exactShares[b] - percentages[b];
              return bRemainder.compareTo(aRemainder);
            });
      for (var i = 0; i < remaining; i++) {
        percentages[remainderOrder[i % remainderOrder.length]]++;
      }

      for (var i = 0; i < visibleCategories.length; i++) {
        topCategories.add(
          HomeSavingsCategory(
            category: visibleCategories[i].key,
            savings: visibleCategories[i].value,
            percentage: percentages[i],
          ),
        );
      }
    }

    return HomeSavingsSnapshot(
      totalSavings: totalSavings,
      personalSavings: source.personalSavings.clamp(0, totalSavings).toInt(),
      operationCount: operationCount,
      monthSavings: operationCount > 0
          ? source.summary.monthSavingsSyp.clamp(0, totalSavings).toInt()
          : 0,
      householdSize: source.householdSize < 1 ? 1 : source.householdSize,
      topPartners: topPartners,
      topCategories: List<HomeSavingsCategory>.unmodifiable(topCategories),
    );
  }
}

String _normalizePartnerName(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
}

String _canonicalSavingsCategory(String value) {
  final visible = value
      .replaceAll(RegExp(r'[\u200B-\u200F\u202A-\u202E\u2060\uFEFF]'), '')
      .replaceAll('ـ', '')
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
  if (visible.isEmpty) return 'أخرى';

  final key = visible
      .toLowerCase()
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا');

  if (key.contains('طعام') ||
      key.contains('مطاعم') ||
      key.contains('مطعم') ||
      key.contains('غذ') ||
      key.contains('ماكول') ||
      key.contains('كاف') ||
      key.contains('قهو')) {
    return 'الطعام';
  }
  if (key.contains('صح') ||
      key.contains('طب') ||
      key.contains('صيد') ||
      key.contains('عياد') ||
      key.contains('اسنان')) {
    return 'الصحة';
  }
  if (key.contains('تسوق') ||
      key.contains('متجر') ||
      key.contains('ازياء') ||
      key.contains('ملابس') ||
      key.contains('اتصال') ||
      key.contains('اكسسوار') ||
      key.contains('ورود')) {
    return 'التسوق';
  }
  if (key.contains('تجم') || key.contains('صالون') || key.contains('جمال')) {
    return 'الجمال';
  }
  if (key.contains('تعليم') || key.contains('لغ')) {
    return 'التعليم';
  }
  if (key.contains('رياض') || key.contains('نادي') || key.contains('فروسي')) {
    return 'الرياضة';
  }
  if (key.contains('خدم') || key.contains('مغسل') || key.contains('سيار')) {
    return 'الخدمات';
  }
  return visible;
}
