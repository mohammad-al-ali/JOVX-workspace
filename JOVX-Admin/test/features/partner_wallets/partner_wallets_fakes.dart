import 'dart:async';

import 'package:jovx_admin_flutter/features/partner_wallets/domain/partner_wallets.dart';

WalletRequest walletRequest({
  String id = 'request-1',
  String partnerId = 'partner-1',
  String partnerName = 'متجر الأمل',
  WalletRequestKind kind = WalletRequestKind.topup,
  int amount = 5000,
  WalletRequestStatus status = WalletRequestStatus.pending,
  WalletPaymentMethod? method = WalletPaymentMethod.cash,
  String reference = '',
  String note = '',
  String decisionReason = '',
  WalletPaymentMethod? payoutMethod,
  String payoutReference = '',
}) => WalletRequest(
  id: id,
  partnerId: partnerId,
  partnerName: partnerName,
  kind: kind,
  amount: amount,
  status: status,
  method: method,
  reference: reference,
  note: note,
  createdAt: DateTime.utc(2026, 12, 20, 9),
  decidedAt: status == WalletRequestStatus.pending
      ? null
      : DateTime.utc(2026, 12, 21, 9),
  decisionReason: decisionReason,
  payoutMethod: payoutMethod,
  payoutReference: payoutReference,
);

PartnerWallet partnerWallet({
  String partnerId = 'partner-1',
  String partnerName = 'متجر الأمل',
  WalletPartnerStatus status = WalletPartnerStatus.active,
  bool frozen = false,
  int balance = 12000,
  int held = 0,
  bool low = false,
  List<WalletLedgerEntry> ledger = const [],
  List<WalletRequest> requests = const [],
}) => PartnerWallet(
  partnerId: partnerId,
  partnerName: partnerName,
  partnerStatus: status,
  frozen: frozen,
  balance: balance,
  held: held,
  low: low,
  lowBalanceThreshold: 2000,
  minTopup: 1000,
  maxTopup: 500000,
  ledger: ledger,
  requests: requests,
);

PartnerWalletSummary walletRow({
  String partnerId = 'partner-1',
  String partnerName = 'متجر الأمل',
  WalletPartnerStatus status = WalletPartnerStatus.active,
  int balance = 12000,
  int held = 0,
  bool low = false,
  int pendingRequests = 0,
}) => PartnerWalletSummary(
  partnerId: partnerId,
  partnerName: partnerName,
  partnerStatus: status,
  balance: balance,
  held: held,
  low: low,
  pendingRequests: pendingRequests,
);

/// In-memory wallets that decide and top up the way the server answers.
class FakePartnerWallets implements PartnerWalletRepository {
  /// Every waiting request, both kinds.
  List<WalletRequest> waiting = [];
  List<PartnerWalletSummary> rows = [];
  PartnerWallet walletAnswer = partnerWallet();

  /// Thrown by every read while set.
  PartnerWalletFailure? readFailsWith;

  /// Thrown by approve, reject and topUp while set.
  PartnerWalletFailure? commandFailsWith;

  /// A command waits for this before it answers.
  Completer<void>? gate;

  int requestReads = 0, summaryReads = 0, walletReads = 0;
  final approvals =
      <({String id, WalletPaymentMethod? method, String reference})>[];
  final rejections = <({String id, String reason})>[];
  final topups = <DirectTopup>[];

  void _read() {
    final reason = readFailsWith;
    if (reason != null) throw PartnerWalletException(reason);
  }

  Future<void> _command() async {
    final waitFor = gate;
    if (waitFor != null) await waitFor.future;
    final reason = commandFailsWith;
    if (reason != null) throw PartnerWalletException(reason);
  }

  WalletRequest _take(String id, WalletRequestStatus status) {
    final request = waiting.firstWhere(
      (r) => r.id == id,
      orElse: () => throw const PartnerWalletException(
        PartnerWalletFailure.requestNotFound,
      ),
    );
    waiting = [
      for (final r in waiting)
        if (r.id != id) r,
    ];
    return walletRequest(
      id: request.id,
      partnerId: request.partnerId,
      partnerName: request.partnerName,
      kind: request.kind,
      amount: request.amount,
      status: status,
    );
  }

  @override
  Future<List<WalletRequest>> pendingRequests(WalletRequestKind kind) async {
    requestReads++;
    _read();
    return [
      for (final request in waiting)
        if (request.kind == kind) request,
    ];
  }

  @override
  Future<WalletRequest> approve(
    String requestId, {
    WalletPaymentMethod? payoutMethod,
    String payoutReference = '',
  }) async {
    approvals.add((
      id: requestId,
      method: payoutMethod,
      reference: payoutReference,
    ));
    await _command();
    return _take(requestId, WalletRequestStatus.approved);
  }

  @override
  Future<WalletRequest> reject(String requestId, String reason) async {
    rejections.add((id: requestId, reason: reason));
    await _command();
    return _take(requestId, WalletRequestStatus.rejected);
  }

  @override
  Future<List<PartnerWalletSummary>> summaries() async {
    summaryReads++;
    _read();
    return rows;
  }

  @override
  Future<PartnerWallet> wallet(String partnerId) async {
    walletReads++;
    _read();
    return walletAnswer;
  }

  @override
  Future<WalletRequest> topUp(String partnerId, DirectTopup topup) async {
    topups.add(topup);
    await _command();
    final current = walletAnswer;
    walletAnswer = partnerWallet(
      partnerId: current.partnerId,
      partnerName: current.partnerName,
      balance: current.balance + topup.amount,
      held: current.held,
      requests: current.requests,
      ledger: [
        WalletLedgerEntry(
          kind: WalletLedgerKind.directTopup,
          delta: topup.amount,
          balanceAfter: current.balance + topup.amount,
          createdAt: DateTime.utc(2026, 12, 25, 8),
        ),
        ...current.ledger,
      ],
    );
    return walletRequest(
      id: 'stored-${topup.requestId}',
      partnerId: partnerId,
      amount: topup.amount,
      status: WalletRequestStatus.approved,
      method: topup.method,
    );
  }
}
