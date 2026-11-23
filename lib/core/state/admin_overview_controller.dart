import 'package:flutter/foundation.dart';

import '../../data/admin_repository.dart';
import '../network/admin_api.dart';

/// Owns the one shared overview snapshot used by the dashboard and hubs.
class AdminOverviewController extends ChangeNotifier {
  final AdminRepository repository;

  Map<String, dynamic> _snapshot;
  bool _loading;
  bool _refreshing = false;
  bool _disposed = false;
  String _error = '';
  DateTime? _updatedAt;
  Future<void>? _refreshFuture;

  AdminOverviewController({
    required this.repository,
    Map<String, dynamic> initial = const {},
  })  : _snapshot = Map<String, dynamic>.from(initial),
        _loading = initial.isEmpty,
        _updatedAt = initial.isEmpty ? null : DateTime.now();

  Map<String, dynamic> get snapshot => _snapshot;
  bool get loading => _loading;
  bool get refreshing => _refreshing;
  String get error => _error;
  DateTime? get updatedAt => _updatedAt;

  Future<void> refresh({bool silent = false}) {
    final pending = _refreshFuture;
    if (pending != null) return pending;

    final refresh = _refresh(silent: silent);
    _refreshFuture = refresh;
    return refresh;
  }

  Future<void> _refresh({required bool silent}) async {
    if (!silent || _snapshot.isEmpty) {
      _loading = _snapshot.isEmpty;
      _refreshing = true;
      _notifySafely();
    }

    try {
      final fresh = await repository.loadSection('overview');
      _snapshot = Map<String, dynamic>.from(fresh);
      _error = '';
      _updatedAt = DateTime.now();
    } on AdminApiException catch (error) {
      _error = adminErrorText(error);
    } catch (_) {
      _error = 'تعذر تحديث ملخص الإدارة.';
    } finally {
      _loading = false;
      _refreshing = false;
      _refreshFuture = null;
      _notifySafely();
    }
  }

  void _notifySafely() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
