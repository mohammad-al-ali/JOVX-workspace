import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_wallets.dart';

/// [PartnerWalletRepository] on `/admin/wallets`.
final class ApiPartnerWalletRepository implements PartnerWalletRepository {
  ApiPartnerWalletRepository(this.api);

  final JovxApi api;

  WalletControllerClient get _wallets => api.walletController;

  @override
  Future<List<WalletRequest>> pendingRequests(WalletRequestKind kind) =>
      _call(() async {
        final found = await _wallets.requests(status: RequestsStatus.pending);
        return [
          for (final request in found.map(_request).nonNulls)
            if (request.kind == kind) request,
        ];
      });

  @override
  Future<WalletRequest> approve(
    String requestId, {
    WalletPaymentMethod? payoutMethod,
    String payoutReference = '',
  }) => _call(() async {
    final view = await _wallets.approve(
      requestId: requestId,
      body: payoutMethod == null
          ? null
          : ApproveRequest(
              payoutMethod: ApproveRequestPayoutMethod.fromJson(
                _wire(payoutMethod),
              ),
              payoutReference: _blankToNull(payoutReference),
            ),
    );
    return _decided(view);
  });

  @override
  Future<WalletRequest> reject(String requestId, String reason) =>
      _call(() async {
        final view = await _wallets.reject(
          requestId: requestId,
          body: RejectRequest(reason: reason.trim()),
        );
        return _decided(view);
      });

  @override
  Future<List<PartnerWalletSummary>> summaries() => _call(() async {
    final found = await _wallets.summaries();
    return [
      for (final row in found)
        if ((row.partnerId ?? '').isNotEmpty)
          PartnerWalletSummary(
            partnerId: row.partnerId!,
            partnerName: (row.partnerName ?? '').trim(),
            partnerStatus: _partnerStatus(row.partnerStatus),
            balance: row.balance ?? 0,
            held: row.held ?? 0,
            low: row.low ?? false,
            pendingRequests: row.pendingRequests ?? 0,
          ),
    ];
  });

  @override
  Future<PartnerWallet> wallet(String partnerId) => _call(() async {
    final view = await _wallets.partner(partnerId: partnerId);
    return PartnerWallet(
      partnerId: view.partnerId ?? partnerId,
      partnerName: (view.partnerName ?? '').trim(),
      partnerStatus: _partnerStatus(view.partnerStatus),
      frozen: view.frozen ?? false,
      balance: view.balance ?? 0,
      held: view.held ?? 0,
      low: view.low ?? false,
      lowBalanceThreshold: view.lowBalanceThreshold ?? 0,
      minTopup: view.minTopup ?? 0,
      maxTopup: view.maxTopup ?? 0,
      ledger: [
        for (final entry in view.ledger ?? const <LedgerView>[])
          WalletLedgerEntry(
            kind: _ledgerKind(entry.kind?.toJson()),
            delta: entry.delta ?? 0,
            balanceAfter: entry.balanceAfter ?? 0,
            createdAt: entry.createdAt,
          ),
      ],
      requests: (view.requests ?? const <RequestView>[])
          .map(_request)
          .nonNulls
          .toList(),
    );
  });

  @override
  Future<WalletRequest> topUp(String partnerId, DirectTopup topup) =>
      _call(() async {
        final view = await _wallets.directTopup(
          partnerId: partnerId,
          body: TopupRequest(
            requestId: topup.requestId,
            amount: topup.amount,
            method: TopupRequestMethod.fromJson(_wire(topup.method)),
            reference: _blankToNull(topup.reference),
            note: _blankToNull(topup.note),
          ),
        );
        return _decided(view);
      });

  /// A request without an id or of a kind this app does not know cannot be
  /// shown or decided, so it is left out.
  static WalletRequest? _request(RequestView view) {
    final id = view.id ?? '';
    final kind = switch (view.kind?.toJson()) {
      'TOPUP' => WalletRequestKind.topup,
      'REFUND' => WalletRequestKind.refund,
      _ => null,
    };
    if (id.isEmpty || kind == null) return null;
    return WalletRequest(
      id: id,
      partnerId: view.partnerId ?? '',
      partnerName: (view.partnerName ?? '').trim(),
      kind: kind,
      amount: view.amount ?? 0,
      status: switch (view.status?.toJson()) {
        'PENDING' => WalletRequestStatus.pending,
        'APPROVED' => WalletRequestStatus.approved,
        'REJECTED' => WalletRequestStatus.rejected,
        _ => WalletRequestStatus.unknown,
      },
      method: _method(view.method?.toJson()),
      reference: (view.reference ?? '').trim(),
      note: (view.note ?? '').trim(),
      createdAt: view.createdAt,
      decidedAt: view.decidedAt,
      decisionReason: (view.decisionReason ?? '').trim(),
      payoutMethod: _method(view.payoutMethod?.toJson()),
      payoutReference: (view.payoutReference ?? '').trim(),
    );
  }

  /// The answer to a command; one that is not the contract's shape is a failure.
  static WalletRequest _decided(RequestView view) =>
      _request(view) ??
      (throw const PartnerWalletException(PartnerWalletFailure.unknown));

  static WalletPaymentMethod? _method(String? raw) => switch (raw) {
    null => null,
    'CASH' => WalletPaymentMethod.cash,
    'TRANSFER' => WalletPaymentMethod.transfer,
    'SHAM_CASH' => WalletPaymentMethod.shamCash,
    _ => WalletPaymentMethod.other,
  };

  static String _wire(WalletPaymentMethod method) => switch (method) {
    WalletPaymentMethod.cash => 'CASH',
    WalletPaymentMethod.transfer => 'TRANSFER',
    WalletPaymentMethod.shamCash => 'SHAM_CASH',
    WalletPaymentMethod.other => 'OTHER',
  };

  static WalletLedgerKind _ledgerKind(String? raw) => switch (raw) {
    'TOPUP_APPROVED' => WalletLedgerKind.topupApproved,
    'DIRECT_TOPUP' => WalletLedgerKind.directTopup,
    'REFUND_HELD' => WalletLedgerKind.refundHeld,
    'REFUND_RELEASED' => WalletLedgerKind.refundReleased,
    'SALE_POINTS' => WalletLedgerKind.salePoints,
    'SALE_POINTS_RETURNED' => WalletLedgerKind.salePointsReturned,
    _ => WalletLedgerKind.unknown,
  };

  static WalletPartnerStatus _partnerStatus(String? raw) => switch (raw) {
    'ACTIVE' => WalletPartnerStatus.active,
    'SUSPENDED' => WalletPartnerStatus.suspended,
    'PENDING' => WalletPartnerStatus.pending,
    _ => WalletPartnerStatus.unknown,
  };

  static String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnerWalletException(switch (failure.code) {
        'WALLET_REQUEST_NOT_FOUND' => PartnerWalletFailure.requestNotFound,
        'WALLET_REQUEST_DECIDED' => PartnerWalletFailure.requestDecided,
        'PARTNER_NOT_FOUND' => PartnerWalletFailure.partnerNotFound,
        'PARTNER_NOT_ACTIVE' => PartnerWalletFailure.partnerNotActive,
        'TOPUP_OUT_OF_LIMITS' => PartnerWalletFailure.topupOutOfLimits,
        'PAYOUT_METHOD_REQUIRED' => PartnerWalletFailure.payoutMethodRequired,
        'REQUEST_ID_REUSED' => PartnerWalletFailure.requestIdReused,
        'INVALID_REQUEST' => PartnerWalletFailure.invalidRequest,
        _ when failure.isNetwork => PartnerWalletFailure.network,
        _ when failure.isUnauthenticated => PartnerWalletFailure.sessionEnded,
        _ when failure.isForbidden => PartnerWalletFailure.forbidden,
        _ => PartnerWalletFailure.unknown,
      });
    }
  }
}
