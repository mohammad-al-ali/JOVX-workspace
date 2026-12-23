import 'package:flutter/foundation.dart';

import '../domain/points_banner.dart';

/// The banner of one screen visit. Loaded once; while loading, on an error and
/// when the server has none, [banner] is null and the place stays empty.
class PointsBannerController extends ChangeNotifier {
  PointsBannerController(this.repository);

  final PointsBannerRepository repository;

  PointsBanner? banner;
  bool _disposed = false;

  Future<void> load() async {
    PointsBanner? result;
    try {
      result = await repository.load();
    } catch (_) {
      result = null;
    }
    if (_disposed) return;
    banner = result;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
