/// A plan the seller may pick. The server decides price and duration.
class SalePlan {
  final String id;
  final String name;
  final int priceAmount;
  final String currency;
  final int durationMonths;
  const SalePlan({
    required this.id,
    required this.name,
    required this.priceAmount,
    required this.currency,
    required this.durationMonths,
  });
}

enum SalePaymentMethod { cash, transfer, other }

/// What the seller types to sell a membership with a printed card.
/// Deliberately has no `toString`/equality: it carries the card's recovery
/// code and must not be logged or kept after the form closes.
class MembershipSale {
  final String name;
  final String phone;
  final String cardCode;
  final String recoveryCode;
  final String planId;
  final SalePaymentMethod paymentMethod;
  final String paymentReference;
  const MembershipSale({
    required this.name,
    required this.phone,
    required this.cardCode,
    required this.recoveryCode,
    required this.planId,
    required this.paymentMethod,
    this.paymentReference = '',
  });
}

/// The recorded sale as the server answered it.
class SoldMembership {
  final String memberNumber;
  final DateTime? expiresAt;
  const SoldMembership({required this.memberNumber, this.expiresAt});
}

/// Why the sale (or loading the plans) was refused, in the server's terms.
enum MembershipSaleFailure {
  invalidCardCode,
  invalidRecoveryCode,
  invalidRequest,
  cardNotAvailable,
  phoneTaken,
  planNotFound,
  planInactive,
  requestIdReused,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class MembershipSaleException implements Exception {
  final MembershipSaleFailure reason;
  const MembershipSaleException(this.reason);
}

abstract interface class MembershipSaleRepository {
  /// The plans a membership can be sold on (active ones only).
  Future<List<SalePlan>> activePlans();

  /// Records the sale. Sending the same [requestId] again returns the first
  /// sale instead of making a second one. Throws [MembershipSaleException].
  Future<SoldMembership> sell(String requestId, MembershipSale sale);
}

/// Whether [typed] has the shape of a printed recovery code
/// (`RC-XXXX-XXXX-XXXX`: 12 letters or digits; case, spaces, dashes and the
/// `RC` prefix are optional). Only for early feedback in the form: the server
/// decides.
bool looksLikeRecoveryCode(String typed) {
  var compact = typed.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
  if (compact.length == 14 && compact.startsWith('RC')) {
    compact = compact.substring(2);
  }
  return RegExp(r'^[A-Z0-9]{12}$').hasMatch(compact);
}
