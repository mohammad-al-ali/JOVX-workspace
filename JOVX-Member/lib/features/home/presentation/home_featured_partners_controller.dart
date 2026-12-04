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
      partners = await repository.featured();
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
