/// Where a printed card stands in the stock.
enum CardStatus { inStock, assigned, suspended, unknown }

/// One printed card of the stock.
class StockCard {
  const StockCard({
    required this.id,
    required this.code,
    required this.status,
    this.batchLabel = '',
    this.memberId,
    this.registeredAt,
    this.assignedAt,
    this.suspendedAt,
  });

  final String id, code, batchLabel;
  final CardStatus status;

  /// The member the card was sold to; null while it is in stock.
  final String? memberId;
  final DateTime? registeredAt, assignedAt, suspendedAt;
}

/// The cards the server returned (it caps the list) and how many cards exist
/// in every status.
class CardInventory {
  const CardInventory({required this.counts, required this.cards});

  final Map<CardStatus, int> counts;
  final List<StockCard> cards;
}

/// What the server did with one registered code.
enum CardRegistration { added, alreadyRegistered, invalid }

/// Why a call was refused or failed, in the server's terms.
enum CardStockFailure { invalidRequest, sessionEnded, forbidden, network, unknown }

class CardStockException implements Exception {
  const CardStockException(this.reason);
  final CardStockFailure reason;
  @override
  String toString() => 'CardStockException(${reason.name})';
}

abstract interface class CardStockRepository {
  /// The stock, newest registration first. [status] keeps one status;
  /// [query] matches the card code or the batch label.
  Future<CardInventory> stock({CardStatus? status, String query = ''});

  /// Registers one printed card in the stock under [batchLabel]. Sending the
  /// same code again adds nothing: the answer is
  /// [CardRegistration.alreadyRegistered].
  Future<CardRegistration> register({
    required String batchLabel,
    required String code,
  });
}
