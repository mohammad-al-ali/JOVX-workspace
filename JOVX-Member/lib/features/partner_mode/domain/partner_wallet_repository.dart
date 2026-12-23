/// The partner's points wallet, on the server's rules: the server keeps the balance, the
/// held points of refund requests, the limits and who may ask for what. The phone only asks
/// and shows what it answers.
abstract interface class PartnerWalletRepository {
  /// Balance, limits, the account's rights, the latest requests and ledger movements.
  Future<PartnerWallet> wallet();

  /// Asks the administration to add points after the partner paid. [draft.requestId] is
  /// created once per form: sending it again returns the first request.
  Future<PartnerWalletRequest> requestTopup(PartnerWalletDraft draft);

  /// Asks the administration to pay the points back. The points are held at once.
  Future<PartnerWalletRequest> requestRefund(PartnerWalletDraft draft);
}

enum PartnerPaymentMethod { cash, transfer, shamCash, other }

enum PartnerWalletRequestKind { topup, refund }

enum PartnerWalletRequestStatus { pending, approved, rejected }

enum PartnerLedgerKind { topupApproved, directTopup, refundHeld, refundReleased, salePoints, salePointsReturned, other }

final class PartnerWalletDraft {
  const PartnerWalletDraft({required this.requestId, required this.amount, required this.method, this.reference, this.note});
  final String requestId;
  final int amount;
  final PartnerPaymentMethod method;
  final String? reference;
  final String? note;
}

final class PartnerWallet {
  const PartnerWallet({
    required this.balance,
    required this.held,
    required this.low,
    required this.lowBalanceThreshold,
    required this.frozen,
    required this.minTopup,
    required this.maxTopup,
    required this.canRequestTopup,
    required this.canRequestRefund,
    required this.ledger,
    required this.requests,
    this.partnerName = '',
    this.topupWhatsappPhone,
  });

  /// The partner's name, for the ready WhatsApp message.
  final String partnerName;

  /// The number the administration set for top-up requests; null while none is set.
  final String? topupWhatsappPhone;
  final int balance;
  final int held;
  final bool low;
  final int lowBalanceThreshold;

  /// The partner account is not active: the balance is kept but nothing can be asked.
  final bool frozen;
  final int minTopup;
  final int maxTopup;
  final bool canRequestTopup;
  final bool canRequestRefund;
  final List<PartnerLedgerEntry> ledger;
  final List<PartnerWalletRequest> requests;
}

final class PartnerLedgerEntry {
  const PartnerLedgerEntry({required this.kind, required this.delta, required this.balanceAfter, required this.createdAt});
  final PartnerLedgerKind kind;
  final int delta;
  final int balanceAfter;
  final DateTime? createdAt;
}

final class PartnerWalletRequest {
  const PartnerWalletRequest({
    required this.id,
    required this.kind,
    required this.amount,
    required this.method,
    required this.status,
    required this.createdAt,
    this.reference = '',
    this.note = '',
    this.decisionReason = '',
    this.payoutMethod,
    this.payoutReference = '',
  });
  final String id;
  final PartnerWalletRequestKind kind;
  final int amount;
  final PartnerPaymentMethod method;
  final PartnerWalletRequestStatus status;
  final DateTime? createdAt;
  final String reference;
  final String note;
  final String decisionReason;
  final PartnerPaymentMethod? payoutMethod;
  final String payoutReference;
}
