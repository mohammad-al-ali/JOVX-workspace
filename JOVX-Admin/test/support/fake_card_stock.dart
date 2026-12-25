import 'dart:async';

import 'package:jovx_admin_flutter/features/cards/domain/card_stock.dart';

/// In-memory printed-card stock: filters by status and by a code or batch
/// fragment, and registers a code once, like the server.
class FakeCardStock implements CardStockRepository {
  FakeCardStock({List<StockCard>? cards}) : cards = cards ?? [stockCard()];

  List<StockCard> cards;
  final reads = <(CardStatus?, String)>[];
  final registrations = <(String, String)>[];

  /// Reported instead of the real totals when set.
  Map<CardStatus, int>? countsAnswer;

  /// Thrown by every call while set.
  CardStockFailure? failWith;

  /// Thrown by [register] only.
  CardStockFailure? registrationFailsWith;

  /// Codes the server refuses as codes.
  final invalidCodes = <String>{};

  /// The answer to a read with this search text waits for [delayed].
  String? delayedQuery;
  Completer<CardInventory>? delayed;

  void _guard() {
    final reason = failWith;
    if (reason != null) throw CardStockException(reason);
  }

  @override
  Future<CardInventory> stock({CardStatus? status, String query = ''}) async {
    reads.add((status, query));
    _guard();
    if (query == delayedQuery && delayed != null) return delayed!.future;
    return CardInventory(
      counts:
          countsAnswer ??
          {
            for (final value in const [CardStatus.inStock, CardStatus.assigned, CardStatus.suspended])
              value: cards.where((card) => card.status == value).length,
          },
      cards: [
        for (final card in cards)
          if ((status == null || card.status == status) &&
              (query.isEmpty || card.code.contains(query) || card.batchLabel.contains(query)))
            card,
      ],
    );
  }

  @override
  Future<CardRegistration> register({required String batchLabel, required String code}) async {
    _guard();
    final reason = registrationFailsWith;
    if (reason != null) throw CardStockException(reason);
    registrations.add((batchLabel, code));
    if (invalidCodes.contains(code)) return CardRegistration.invalid;
    if (cards.any((card) => card.code == code)) return CardRegistration.alreadyRegistered;
    cards = [stockCard(id: 'new-${cards.length}', code: code, batchLabel: batchLabel), ...cards];
    return CardRegistration.added;
  }
}

StockCard stockCard({
  String id = 'card-1',
  String code = 'JOVX-000001',
  CardStatus status = CardStatus.inStock,
  String batchLabel = 'دفعة 1',
  String? memberId,
}) => StockCard(
  id: id,
  code: code,
  status: status,
  batchLabel: batchLabel,
  memberId: memberId,
  registeredAt: DateTime.utc(2026, 12, 1, 12),
  assignedAt: status == CardStatus.inStock ? null : DateTime.utc(2026, 12, 8, 12),
  suspendedAt: status == CardStatus.suspended ? DateTime.utc(2026, 12, 20, 12) : null,
);
