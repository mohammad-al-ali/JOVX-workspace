import 'package:flutter/foundation.dart';

import '../domain/points_banner.dart';

/// The banner of one screen visit, asked for again when the member refreshes.
/// [banner] is null, and the place empty, until the server gives one and once it
/// gives none. A refresh that fails keeps what is shown.
class PointsBannerController extends ChangeNotifier {
  PointsBannerController(this.repository);

  final PointsBannerRepository repository;

  PointsBanner? banner;
  bool _disposed = false;
  int _asked = 0;

  Future<void> load() async {
    final request = ++_asked;
    final PointsBanner? result;
    try {
      result = await repository.load();
    } catch (_) {
      return;
    }
    if (_disposed || request != _asked) return;
    banner = result;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
