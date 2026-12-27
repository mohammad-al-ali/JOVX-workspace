/// Cancellations a partner asked for and the member has not answered yet. A sale is cancelled
/// only if the member agrees; the server decides who may answer and until when.
abstract interface class CancellationRepository {
  Future<List<PendingCancellation>> pending();

  Future<void> accept(String cancellationId);

  Future<void> reject(String cancellationId);
}

/// One request, with the sale it would cancel.
final class PendingCancellation {
  const PendingCancellation({
    required this.id,
    required this.storeName,
    required this.sellerName,
    required this.buyerName,
    required this.reason,
    required this.soldAt,
    required this.expiresAt,
    required this.netAmount,
    required this.discountAmount,
    required this.points,
    required this.lines,
  });

  /// The request's id, which the answer is sent to.
  final String id;
  final String storeName;
  final String sellerName;
  final String buyerName;
  final String reason;
  final DateTime? soldAt;
  final DateTime? expiresAt;
  final int netAmount;
  final int discountAmount;
  final int points;
  final List<CancelledLine> lines;
}

final class CancelledLine {
  const CancelledLine({required this.name, required this.quantity, required this.net});
  final String name;
  final int quantity;
  final int net;
}
