import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/store_categories.dart';

/// The categories screen's state. Every change goes to the server; the list
/// then shows the server's answer. Actions return the refusal, or null.
class StoreCategoriesController extends ChangeNotifier {
  final StoreCategoryRepository repository;
  StoreCategoriesController(this.repository);

  List<AdminStoreCategory> categories = const [];
  bool loading = false;
  bool failed = false;

  /// A change is on its way; actions wait for it.
  bool busy = false;
  bool _disposed = false;

  /// The request id of a creation not confirmed yet, so a retry after a lost
  /// answer does not create the category twice.
  String? _pendingCreate;
  String? _pendingName;

  Future<void> load() async {
    loading = true;
    failed = false;
    _notify();
    try {
      categories = List.unmodifiable(await repository.categories());
    } catch (_) {
      failed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<StoreCategoryFailure?> create(String name) {
    final text = name.trim();
    if (_pendingName != text) {
      _pendingName = text;
      _pendingCreate = _uuid();
    }
    final requestId = _pendingCreate!;
    return _run(() async {
      final created = await repository.create(text, requestId: requestId);
      _pendingCreate = _pendingName = null;
      categories = List.unmodifiable([
        for (final category in categories)
          if (category.id != created.id) category,
        created,
      ]);
    });
  }

  Future<StoreCategoryFailure?> rename(String id, String name) => _run(
    () async => _replace(await repository.rename(id, name.trim())),
  );

  Future<StoreCategoryFailure?> setHidden(String id, bool hidden) =>
      _run(() async => _replace(await repository.setHidden(id, hidden)));

  Future<StoreCategoryFailure?> uploadIcon(String id, String filePath) =>
      _run(() async => _replace(await repository.uploadIcon(id, filePath)));

  Future<StoreCategoryFailure?> delete(String id) => _run(() async {
    await repository.delete(id);
    categories = List.unmodifiable([
      for (final category in categories)
        if (category.id != id) category,
    ]);
  });

  /// Moves the category at [oldIndex] to [target] (its final place): shown at
  /// once, then saved; a refusal puts the previous order back.
  Future<StoreCategoryFailure?> move(int oldIndex, int target) async {
    if (busy || target == oldIndex) return null;
    final before = categories;
    final next = [...before];
    next.insert(target, next.removeAt(oldIndex));
    categories = List.unmodifiable(next);
    final failure = await _run(() async {
      categories = List.unmodifiable(
        await repository.reorder([for (final category in next) category.id]),
      );
    });
    if (failure != null) {
      categories = before;
      _notify();
    }
    return failure;
  }

  void _replace(AdminStoreCategory updated) {
    categories = List.unmodifiable([
      for (final category in categories)
        category.id == updated.id ? updated : category,
    ]);
  }

  Future<StoreCategoryFailure?> _run(Future<void> Function() change) async {
    if (busy) return null;
    busy = true;
    _notify();
    try {
      await change();
      return null;
    } on StoreCategoryException catch (error) {
      return error.reason;
    } catch (_) {
      return StoreCategoryFailure.unknown;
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

  static final _random = Random.secure();

  /// A random (version 4) UUID.
  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
