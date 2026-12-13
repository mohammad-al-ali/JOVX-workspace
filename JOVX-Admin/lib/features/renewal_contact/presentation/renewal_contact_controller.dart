import 'package:flutter/foundation.dart';

import '../domain/renewal_contact.dart';

/// The renewal number screen's state. The stored value is always the
/// server's answer; actions return the refusal, or null.
class RenewalContactController extends ChangeNotifier {
  final RenewalContactRepository repository;
  RenewalContactController(this.repository);

  /// What the server stores; null while no number is set.
  String? phone;
  bool loading = false;
  bool failed = false;
  bool busy = false;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      phone = await repository.whatsappPhone();
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<RenewalContactFailure?> save(String typed) => _run(() => repository.save(typed));

  Future<RenewalContactFailure?> clear() => _run(() => repository.save(null));

  Future<RenewalContactFailure?> _run(Future<String?> Function() change) async {
    if (busy) return null;
    busy = true;
    _notify();
    try {
      phone = await change();
      return null;
    } on RenewalContactException catch (error) {
      return error.reason;
    } catch (_) {
      return RenewalContactFailure.unknown;
    } finally {
      busy = false;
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
