import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api_sponsored_ads_repository.dart';
import '../domain/sponsored_ads.dart';

/// The ads of one place. A view is counted once per ad and visit: the screens
/// stay alive in the tab bar, so [newVisit] starts the next visit when the tab
/// is shown again.
class SponsoredAdsController extends ChangeNotifier {
  final AdSlot slot;
  final SponsoredAdsRepository repository;
  SponsoredAdsController(
    this.slot, {
    this.repository = const ApiSponsoredAdsRepository(),
    this.retryGap = const Duration(seconds: 15),
  });

  List<SponsoredAd> ads = const [];
  final _viewed = <String>{};
  bool _disposed = false;

  /// The least time between two requests of a page with nothing to show. The
  /// banner is built again every time it scrolls back into view.
  final Duration retryGap;

  /// When the page last asked for its ads.
  DateTime? _askedAt;
  Future<void>? _running;

  Future<void> load() {
    _askedAt = DateTime.now();
    return _running ??= _load().whenComplete(() => _running = null);
  }

  Future<void> _load() async {
    final answer = await repository.ads(slot);
    if (_disposed) return;
    ads = answer;
    notifyListeners();
  }

  void viewed(SponsoredAd ad) {
    if (_disposed) return;
    if (_viewed.add(ad.id)) repository.record(ad, AdEventKind.view);
  }

  /// Counts views afresh. With nothing to show it asks again: a request that
  /// failed when the app opened reads as "no ads" too.
  void newVisit() {
    _viewed.clear();
    final asked = _askedAt;
    if (asked == null || ads.isNotEmpty) return;
    if (DateTime.now().difference(asked) >= retryGap) unawaited(load());
  }

  void clicked(SponsoredAd ad) {
    if (!_disposed) repository.record(ad, AdEventKind.click);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
