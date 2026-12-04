import 'package:flutter/foundation.dart';

import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/featured_partners.dart';

/// The featured partners shown on Home. A failed refresh keeps the last list;
/// with none (or none yet) the section stays hidden.
class HomeFeaturedPartnersController extends ChangeNotifier {
  final FeaturedPartnersRepository repository;
  HomeFeaturedPartnersController({
    this.repository = const SpringPartnerDirectoryRepository(),
  });

  /// Home shows at most three featured partners (owner decision 2026-12-04).
  /// Which ones, and in what order, is the server's choice.
  static const homeLimit = 3;

  List<FeaturedPartner> partners = const [];
  bool loading = false;

  Future<void>? _running;
  bool _disposed = false;

  Future<void> load() =>
      _running ??= _load().whenComplete(() => _running = null);

  Future<void> _load() async {
    loading = true;
    _notify();
    try {
      partners = await repository.featured(limit: homeLimit);
    } catch (_) {
      // Home stays usable; the strip is extra, not essential.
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
