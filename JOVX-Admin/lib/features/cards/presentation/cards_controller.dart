import 'package:flutter/foundation.dart';

import '../domain/card_stock.dart';

/// The printed-card stock on screen: one read at a time (the newest answer
/// wins) and the registration of one card. Every rule is the server's.
class CardsController extends ChangeNotifier {
  CardsController(this.repository);

  final CardStockRepository repository;

  List<StockCard> cards = const [];

  /// How many cards exist in every status, whatever the filter and search.
  Map<CardStatus, int> counts = const {};

  /// The status the server filters by; null for every card.
  CardStatus? filter;
  bool loading = false, saving = false;

  /// Why the last read failed; null when it did not.
  CardStockFailure? failure;

  /// Why the last registration failed; null before one and after an answer.
  CardStockFailure? registrationFailure;

  /// The batch the last card was registered under, offered again for the next.
  String lastBatchLabel = '';

  bool _blankQuery = true;
  int _revision = 0;
  bool _disposed = false;

  /// Whether the server holds more cards of the shown status than it
  /// returned (it caps the list). Only known for a blank search.
  bool get moreOnServer {
    if (!_blankQuery) return false;
    final status = filter;
    final total = status == null
        ? counts.values.fold<int>(0, (sum, count) => sum + count)
        : counts[status] ?? 0;
    return total > cards.length;
  }

  Future<void> load(String query) async {
    final request = ++_revision;
    final typed = query.trim();
    loading = true;
    failure = null;
    _notify();
    try {
      final stock = await repository.stock(status: filter, query: typed);
      if (request != _revision) return;
      cards = stock.cards;
      counts = stock.counts;
      _blankQuery = typed.isEmpty;
    } on CardStockException catch (error) {
      if (request == _revision) failure = error.reason;
    } catch (_) {
      if (request == _revision) failure = CardStockFailure.unknown;
    } finally {
      if (request == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  /// Shows one status (null: every card). The cards of the previous choice
  /// are never shown as the answer to the new one.
  Future<void> show(CardStatus? next, String query) {
    filter = next;
    cards = const [];
    return load(query);
  }

  /// Registers one card; null when the call failed (see
  /// [registrationFailure]). The stock is read again after an added card.
  Future<CardRegistration?> register({
    required String batchLabel,
    required String code,
    required String query,
  }) async {
    if (saving) return null;
    saving = true;
    registrationFailure = null;
    _notify();
    CardRegistration? outcome;
    try {
      outcome = await repository.register(batchLabel: batchLabel, code: code);
      lastBatchLabel = batchLabel.trim();
    } on CardStockException catch (error) {
      registrationFailure = error.reason;
    } catch (_) {
      registrationFailure = CardStockFailure.unknown;
    } finally {
      saving = false;
      _notify();
    }
    if (outcome == CardRegistration.added) await load(query);
    return outcome;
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
