import 'dart:async';
import '../../../core/storage/session_store.dart';
import '../domain/ad_models.dart';

typedef AdsCacheScope = ({String identity, int epoch});

/// Process-local, member-scoped cache. No credentials are retained.
class AdsCacheState {
  AdsCacheState() {
    SessionManager.instance.addMemberIdentityListener(clear);
  }

  static const maxEntries = 128;

  AdsCacheScope? scope;
  final Map<String, ({JovxAd ad, DateTime cachedAt})> decisions = {};
  final Map<String, ({List<JovxAd> ads, DateTime cachedAt})> carousels = {};
  final Set<String> acknowledgedImpressions = {};
  final Map<String, String> pendingImpressions = {};
  final Map<String, Future<void>> inFlightImpressions = {};

  void clear() {
    scope = null;
    decisions.clear();
    carousels.clear();
    acknowledgedImpressions.clear();
    pendingImpressions.clear();
    inFlightImpressions.clear();
  }

  void activate(AdsCacheScope next) {
    if (scope == next) return;
    clear();
    scope = next;
  }

  bool isCurrent(AdsCacheScope expected) {
    final manager = SessionManager.instance;
    return scope == expected &&
        manager.memberIdentity == expected.identity &&
        manager.memberIdentityEpoch == expected.epoch;
  }

  void putDecision(String key, JovxAd ad, AdsCacheScope expected) {
    if (!isCurrent(expected)) return;
    _trim(decisions);
    decisions[key] = (ad: ad, cachedAt: DateTime.now());
  }

  void putCarousel(
    String key,
    List<JovxAd> ads,
    AdsCacheScope expected,
  ) {
    if (!isCurrent(expected)) return;
    _trim(carousels);
    carousels[key] = (ads: List<JovxAd>.unmodifiable(ads),
        cachedAt: DateTime.now());
  }

  void acknowledgeImpression(String key, AdsCacheScope expected) {
    if (!isCurrent(expected)) return;
    pendingImpressions.remove(key);
    _trimSet(acknowledgedImpressions);
    acknowledgedImpressions.add(key);
  }

  void rememberPending(String key, String eventId) {
    if (pendingImpressions.containsKey(key)) return;
    if (pendingImpressions.length >= maxEntries) {
      // Never evict an in-flight event: its retry must keep its event ID.
      for (final old in pendingImpressions.keys.toList()) {
        if (!inFlightImpressions.containsKey(old)) {
          pendingImpressions.remove(old);
          break;
        }
      }
    }
    pendingImpressions[key] = eventId;
  }

  void _trim<K, V>(Map<K, V> values) {
    if (values.length >= maxEntries) values.remove(values.keys.first);
  }

  void _trimSet(Set<String> values) {
    if (values.length >= maxEntries) values.remove(values.first);
  }
}
