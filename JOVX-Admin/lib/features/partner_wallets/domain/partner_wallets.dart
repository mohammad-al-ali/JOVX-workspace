/// Partner points wallets as the administration sees them on `/admin/wallets`.
/// Every amount, limit, flag and permission here is the server's answer.
library;

enum WalletRequestKind { topup, refund }

enum WalletRequestStatus { pending, approved, rejected, unknown }

enum WalletPaymentMethod { cash, transfer, shamCash, other }

enum WalletLedgerKind {
  topupApproved,
  directTopup,
  refundHeld,
  refundReleased,
  salePoints,
  salePointsReturned,
  unknown,
}

enum WalletPartnerStatus { active, suspended, pending, unknown }

/// A top-up or refund a partner asked for (or a top-up the administration
/// recorded itself, which arrives already approved).
class WalletRequest {
  const WalletRequest({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.kind,
    required this.amount,
    required this.status,
    this.method,
    this.reference = '',
    this.note = '',
    this.createdAt,
    this.decidedAt,
    this.decisionReason = '',
    this.payoutMethod,
    this.payoutReference = '',
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final WalletRequestKind kind;

  /// Points.
  final int amount;
  final WalletRequestStatus status;

  /// How the partner pays a top-up, or wants the money of a refund returned.
  final WalletPaymentMethod? method;
  final String reference;
  final String note;
  final DateTime? createdAt;
  final DateTime? decidedAt;

  /// Why it was refused; empty otherwise.
  final String decisionReason;

  /// How the administration paid an approved refund out.
  final WalletPaymentMethod? payoutMethod;
  final String payoutReference;

  bool get pending => status == WalletRequestStatus.pending;
}

/// One movement of a wallet's spendable balance.
class WalletLedgerEntry {
  const WalletLedgerEntry({
    required this.kind,
    required this.delta,
    required this.balanceAfter,
    this.createdAt,
  });

  final WalletLedgerKind kind;
  final int delta;
  final int balanceAfter;
  final DateTime? createdAt;
}

/// One partner's wallet with its recent requests and movements.
class PartnerWallet {
  const PartnerWallet({
    required this.partnerId,
    required this.partnerName,
    required this.partnerStatus,
    required this.frozen,
    required this.balance,
    required this.held,
    required this.low,
    required this.lowBalanceThreshold,
    required this.minTopup,
    required this.maxTopup,
    this.ledger = const [],
    this.requests = const [],
  });

  final String partnerId;
  final String partnerName;
  final WalletPartnerStatus partnerStatus;

  /// The partner is not active: the server refuses any top-up.
  final bool frozen;

  /// Spendable points.
  final int balance;

  /// Points reserved by refund requests that wait for a decision.
  final int held;

  /// The balance is under [lowBalanceThreshold].
  final bool low;
  final int lowBalanceThreshold;
  final int minTopup;
  final int maxTopup;
  final List<WalletLedgerEntry> ledger;
  final List<WalletRequest> requests;
}

/// One row of the wallets list.
class PartnerWalletSummary {
  const PartnerWalletSummary({
    required this.partnerId,
    required this.partnerName,
    required this.partnerStatus,
    required this.balance,
    required this.held,
    required this.low,
    required this.pendingRequests,
  });

  final String partnerId;
  final String partnerName;
  final WalletPartnerStatus partnerStatus;
  final int balance;
  final int held;
  final bool low;
  final int pendingRequests;

  bool get stopped => partnerStatus != WalletPartnerStatus.active;
}

/// A top-up the administration records itself after it was paid outside the
/// system. [requestId] is made once per form: sending it again returns the
/// first top-up instead of adding the points twice.
class DirectTopup {
  const DirectTopup({
    required this.requestId,
    required this.amount,
    required this.method,
    this.reference = '',
    this.note = '',
  });

  final String requestId;
  final int amount;
  final WalletPaymentMethod method;
  final String reference;
  final String note;
}

/// Why a wallet call failed, in the server's terms.
enum PartnerWalletFailure {
  requestNotFound,
  requestDecided,
  partnerNotFound,
  partnerNotActive,
  topupOutOfLimits,
  payoutMethodRequired,
  requestIdReused,
  invalidRequest,
  sessionEnded,
  forbidden,
  network,
  unknown,
}

class PartnerWalletException implements Exception {
  const PartnerWalletException(this.reason);

  final PartnerWalletFailure reason;
}

abstract interface class PartnerWalletRepository {
  /// The requests of [kind] that wait for a decision, oldest first.
  Future<List<WalletRequest>> pendingRequests(WalletRequestKind kind);

  /// Approves a waiting request. A refund needs [payoutMethod]: how the money
  /// was paid to the partner.
  Future<WalletRequest> approve(
    String requestId, {
    WalletPaymentMethod? payoutMethod,
    String payoutReference = '',
  });

  /// Refuses a waiting request; the server requires the [reason].
  Future<WalletRequest> reject(String requestId, String reason);

  /// Every partner's wallet, except partners still waiting for activation.
  Future<List<PartnerWalletSummary>> summaries();

  Future<PartnerWallet> wallet(String partnerId);

  /// Adds points to an active partner's wallet at once.
  Future<WalletRequest> topUp(String partnerId, DirectTopup topup);
}
