import 'package:flutter/foundation.dart';

import '../domain/partner_tiers.dart';

/// The tier screen's state: every partner, grouped gold, silver, bronze,
/// then regular, filtered by the search text.
class PartnerTiersController extends ChangeNotifier {
  final PartnerTierRepository repository;
  PartnerTiersController(this.repository);

  List<TierPartner> _all = const [];
  bool loading = false;
  bool failed = false;
  String query = '';
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      _all = await repository.partners();
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  void search(String text) {
    query = text.trim();
    _notify();
  }

  bool get isEmpty => _all.isEmpty;

  /// Each tier with its partners, best tier first; a group may be empty.
  Map<PartnerTierLevel, List<TierPartner>> get groups {
    final needle = query.toLowerCase();
    final result = {
      for (final tier in PartnerTierLevel.values) tier: <TierPartner>[],
    };
    for (final partner in _all) {
      if (needle.isNotEmpty && !partner.name.toLowerCase().contains(needle)) {
        continue;
      }
      result[partner.tier]!.add(partner);
    }
    for (final list in result.values) {
      list.sort((a, b) {
        // Featured partners: the one ending soonest first; regular: by name.
        final ends = (a.expiresOn ?? DateTime(9999)).compareTo(
          b.expiresOn ?? DateTime(9999),
        );
        return ends != 0 ? ends : a.name.compareTo(b.name);
      });
    }
    return result;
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
