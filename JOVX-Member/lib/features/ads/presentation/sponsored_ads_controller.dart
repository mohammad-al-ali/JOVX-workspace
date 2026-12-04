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
  });

  List<SponsoredAd> ads = const [];
  final _viewed = <String>{};
  bool _disposed = false;
  Future<void>? _running;

  Future<void> load() => _running ??= _load().whenComplete(() => _running = null);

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

  void newVisit() => _viewed.clear();

  void clicked(SponsoredAd ad) {
    if (!_disposed) repository.record(ad, AdEventKind.click);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
