import 'package:flutter/foundation.dart';

import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/featured_partners.dart';

/// Where the member is, as far as the app knows. It goes to the featured
/// partners request and nowhere else.
typedef FeaturedPosition = ({double latitude, double longitude});

/// The featured partners shown on Home. A failed refresh keeps the last list;
/// with none (or none yet) the section stays hidden.
///
/// When the member's position is known the request carries it and the server
/// fills each store's distance; the partners and their order stay the
/// server's. A new position asks again, and what is shown stays until the
/// answer comes (a failed answer leaves it).
class HomeFeaturedPartnersController extends ChangeNotifier {
  final FeaturedPartnersRepository repository;
  HomeFeaturedPartnersController({
    this.repository = const SpringPartnerDirectoryRepository(),
    FeaturedPosition? position,
  }) : _position = position;

  /// Home shows at most three featured partners (owner decision 2026-12-04).
  /// Which ones, and in what order, is the server's choice.
  static const homeLimit = 3;

  List<FeaturedPartner> partners = const [];
  bool loading = false;

  FeaturedPosition? _position;
  Future<void>? _running;
  bool _disposed = false;

  /// The position the next request carries; null when the app does not know it.
  FeaturedPosition? get position => _position;

  Future<void> load() => _running ??= _drain().whenComplete(() {
    _running = null;
  });

  /// The member's position is now [position] (null: no longer known). The same
  /// position asks nothing; a different one asks again.
  Future<void> moveTo(FeaturedPosition? position) {
    if (_disposed) return Future.value();
    if (position == _position) return _running ?? Future.value();
    _position = position;
    return load();
  }

  /// Asks until the answer is for the position held now: a position that
  /// changed while a request was out makes that answer stale, so it is not
  /// shown.
  Future<void> _drain() async {
    loading = true;
    _notify();
    try {
      while (!_disposed) {
        final asked = _position;
        List<FeaturedPartner>? answer;
        try {
          answer = await repository.featured(
            limit: homeLimit,
            latitude: asked?.latitude,
            longitude: asked?.longitude,
          );
        } catch (_) {
          // Home stays usable; the strip is extra, not essential.
        }
        if (asked != _position) continue;
        if (answer != null && !_disposed) {
          partners = answer;
        }
        break;
      }
    } finally {
      loading = false;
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
