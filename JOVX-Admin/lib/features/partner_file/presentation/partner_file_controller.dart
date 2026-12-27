import 'package:flutter/foundation.dart';

import '../domain/partner_file.dart';

/// The state of one partner's file: the partner, its employees, and the one
/// action that may run at a time. Every rule stays on the server.
class PartnerFileController extends ChangeNotifier {
  PartnerFileController(this.repository, this.partnerId);

  final PartnerFileRepository repository;
  final String partnerId;

  PartnerFile? file;
  bool loading = false;
  PartnerFileFailure? loadFailure;

  /// Null until the employees section is opened.
  List<PartnerEmployee>? employees;
  bool employeesLoading = false;
  PartnerFileFailure? employeesFailure;

  bool _busy = false;
  bool _changed = false;
  bool _disposed = false;

  /// An action is running; no second one starts meanwhile.
  bool get busy => _busy;

  /// Something about the partner changed since the file was opened.
  bool get changed => _changed;

  Future<void> load() async {
    loading = true;
    loadFailure = null;
    _notify();
    try {
      file = await repository.load(partnerId);
    } on PartnerFileException catch (error) {
      loadFailure = error.reason;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> loadEmployees() async {
    if (employeesLoading) return;
    employeesLoading = true;
    employeesFailure = null;
    _notify();
    try {
      employees = await repository.employees(partnerId);
    } on PartnerFileException catch (error) {
      employeesFailure = error.reason;
    } finally {
      employeesLoading = false;
      _notify();
    }
  }

  Future<PartnerFileFailure?> activate() => _act(() => repository.activate(partnerId));

  Future<PartnerFileFailure?> suspend(String reason) =>
      _act(() => repository.suspend(partnerId, reason));

  Future<PartnerFileFailure?> reactivate() => _act(() => repository.reactivate(partnerId));

  Future<PartnerFileFailure?> terminate(String reason) =>
      _act(() => repository.terminate(partnerId, reason));

  Future<PartnerFileFailure?> setDiscount(num percent) =>
      _act(() => repository.setDiscount(partnerId, percent));

  Future<PartnerFileFailure?> resetPin(String pin) =>
      _act(() => repository.resetPin(partnerId, pin), reload: false);

  Future<PartnerFileFailure?> setEmployeeSuspended(
    PartnerEmployee employee, {
    required bool suspended,
    String reason = '',
  }) async {
    final failure = await _act(
      () => repository.setEmployeeSuspended(
        partnerId,
        employee.id,
        suspended: suspended,
        reason: reason,
      ),
      reload: false,
    );
    if (failure == null) await loadEmployees();
    return failure;
  }

  /// Something outside this controller changed the partner (its tier, its
  /// contact phone): read it again and remember the list is stale.
  Future<void> refreshAfterEdit() {
    _changed = true;
    return _reload();
  }

  Future<PartnerFileFailure?> _act(Future<void> Function() action, {bool reload = true}) async {
    if (_busy) return PartnerFileFailure.unknown;
    _busy = true;
    _notify();
    try {
      await action();
      _changed = true;
      if (reload) await _reload();
      return null;
    } on PartnerFileException catch (error) {
      return error.reason;
    } finally {
      _busy = false;
      _notify();
    }
  }

  /// Reads the partner again without the full-page spinner; a failure keeps
  /// what is shown.
  Future<void> _reload() async {
    try {
      file = await repository.load(partnerId);
    } on PartnerFileException {
      // The action itself succeeded; the next manual refresh shows the result.
    }
    _notify();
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
