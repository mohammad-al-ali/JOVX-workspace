import 'package:flutter/foundation.dart';

import '../domain/sponsored_ads_admin.dart';

/// The list filter of the ads screen.
enum AdFilter {
  all('الكل'),
  running('تعمل الآن'),
  scheduled('مجدولة'),
  paused('موقوفة'),
  ended('منتهية');

  final String label;
  const AdFilter(this.label);

  bool matches(AdPhase phase) => switch (this) {
    all => phase != AdPhase.archived,
    running => phase == AdPhase.running,
    scheduled => phase == AdPhase.scheduled || phase == AdPhase.noImage,
    paused => phase == AdPhase.paused,
    ended => phase == AdPhase.ended || phase == AdPhase.archived,
  };
}

/// The ads screen: the place switches and the campaigns, searched by title
/// and filtered by phase.
class SponsoredAdsAdminController extends ChangeNotifier {
  final SponsoredAdsAdminRepository repository;
  final DateTime Function() clock;
  SponsoredAdsAdminController(this.repository, {DateTime Function()? clock})
    : clock = clock ?? DateTime.now;

  /// Stats are read for this many campaigns of the list at most.
  static const statsLimit = 20;

  List<AdPlaceSwitch> places = const [];
  List<AdCampaign> _campaigns = const [];
  final Map<String, AdStats> stats = {};
  final Set<AdPlace> switching = {};
  AdFilter filter = AdFilter.all;

  /// Part of a campaign title; every campaign is already loaded.
  String search = '';
  bool loading = false;
  bool failed = false;
  bool _disposed = false;

  bool get isEmpty => _campaigns.isEmpty && places.isEmpty;

  List<AdCampaign> get campaigns {
    final now = clock();
    return [
      for (final campaign in _campaigns)
        if (filter.matches(campaign.phaseAt(now)) &&
            campaign.title.toLowerCase().contains(search.trim().toLowerCase()))
          campaign,
    ];
  }

  int count(AdFilter value) {
    final now = clock();
    return _campaigns.where((c) => value.matches(c.phaseAt(now))).length;
  }

  Future<void> load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      final answers = await Future.wait([
        repository.places(),
        repository.campaigns(),
      ]);
      places = answers[0] as List<AdPlaceSwitch>;
      _campaigns = answers[1] as List<AdCampaign>;
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      _notify();
    }
    if (!failed) await _loadStats();
  }

  Future<void> _loadStats() async {
    final now = clock();
    final wanted = _campaigns
        .where((c) {
          final phase = c.phaseAt(now);
          return phase != AdPhase.archived && phase != AdPhase.scheduled;
        })
        .take(statsLimit)
        .toList();
    await Future.wait(
      wanted.map((campaign) async {
        try {
          stats[campaign.id] = await repository.stats(campaign.id);
        } catch (_) {
          // The counts are a hint; the list works without them.
        }
      }),
    );
    _notify();
  }

  void setSearch(String value) {
    search = value;
    _notify();
  }

  void show(AdFilter value) {
    filter = value;
    _notify();
  }

  /// Turns a place on or off. Returns the failure, or null when it worked.
  Future<AdAdminFailure?> togglePlace(
    AdPlace place,
    bool enabled, {
    AdAudience? audience,
  }) async {
    if (!switching.add(place)) return null;
    _notify();
    try {
      final updated = await repository.setPlace(
        place,
        enabled: enabled,
        audience: audience,
      );
      places = [
        for (final item in places)
          item.place == place ? updated : item,
      ];
      return null;
    } on AdAdminException catch (error) {
      return error.failure;
    } catch (_) {
      return AdAdminFailure.unknown;
    } finally {
      switching.remove(place);
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
