import 'package:flutter/foundation.dart';

import '../data/home_discounts_repository.dart';
import '../domain/home_offer.dart';

/// The discounts shown on Home. A failed refresh keeps the last list.
class HomeDiscountsController extends ChangeNotifier {
  final HomeDiscountsRepository repository;
  HomeDiscountsController({this.repository = const HomeDiscountsRepository()});

  List<HomeOffer> offers = const [];
  bool loading = false;
  bool loaded = false;
  bool failed = false;

  Future<void>? _running;
  bool _disposed = false;

  Future<void> load() =>
      _running ??= _load().whenComplete(() => _running = null);

  Future<void> _load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      offers = await repository.top();
      loaded = true;
    } catch (_) {
      failed = true;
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
