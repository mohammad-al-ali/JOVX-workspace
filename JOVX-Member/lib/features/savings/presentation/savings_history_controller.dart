import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/savings_history.dart';
import '../domain/savings_models.dart';

/// The savings history: what the member searched and filtered, and the pages
/// the server answered. Only the newest request's answer is kept.
class SavingsHistoryController extends ChangeNotifier {
  final SavingsHistoryRepository repository;

  /// The member's calendar day, for the period filters; tests pass their own.
  final SavingsDay Function() today;

  /// The pause after typing before the search is sent.
  final Duration debounce;

  SavingsHistoryController(
    this.repository, {
    SavingsDay Function()? today,
    this.debounce = const Duration(milliseconds: 350),
  }) : today = today ?? _today;

  static const pageSize = 30;

  SavingsHistoryQuery query = const SavingsHistoryQuery();
  List<SavingsTransaction> rows = const [];
  int matching = 0;
  bool loading = false;
  bool loadingMore = false;
  bool failed = false;

  bool get hasMore => rows.length < matching;

  int _request = 0;
  Timer? _typing;
  bool _disposed = false;

  Future<void> load() => _fetch(reset: true);

  /// The search text; sent after a short pause in typing.
  void search(String text) {
    final next = text.length > SavingsHistoryQuery.maxTextLength
        ? text.substring(0, SavingsHistoryQuery.maxTextLength)
        : text;
    if (next == query.text) return;
    query = query.copyWith(text: next);
    _typing?.cancel();
    _typing = Timer(debounce, load);
  }

  /// Sends the search now (the keyboard's search key).
  Future<void> searchNow() {
    _typing?.cancel();
    return load();
  }

  Future<void> apply(SavingsHistoryQuery next) {
    _typing?.cancel();
    if (next == query) return Future.value();
    query = next;
    return load();
  }

  Future<void> clearFilters() => apply(SavingsHistoryQuery(text: query.text));

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    await _fetch(reset: false);
  }

  Future<void> _fetch({required bool reset}) async {
    final request = ++_request;
    final asked = query;
    if (reset) {
      loading = true;
      failed = false;
    } else {
      loadingMore = true;
    }
    _notify();
    try {
      final page = await repository.page(
        asked,
        today: today(),
        offset: reset ? 0 : rows.length,
        limit: pageSize,
      );
      if (request != _request) return;
      rows = List.unmodifiable([if (!reset) ...rows, ...page.items]);
      matching = page.matching;
      failed = false;
    } catch (_) {
      if (request != _request) return;
      if (reset) {
        rows = const [];
        matching = 0;
      }
      failed = true;
    } finally {
      if (request == _request) {
        loading = false;
        loadingMore = false;
        _notify();
      }
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _typing?.cancel();
    super.dispose();
  }

  /// Today in Damascus (UTC+3 all year since 2022), the server's calendar.
  static SavingsDay _today() {
    final now = DateTime.now().toUtc().add(const Duration(hours: 3));
    return (year: now.year, month: now.month, day: now.day);
  }
}
