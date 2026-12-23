import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_wallet_repository.dart';

/// [PartnerWalletRepository] on the Spring API with the partner's session:
/// `GET /partner/wallet`, `POST /partner/wallet/topups` and `/refunds`.
final class ApiPartnerWalletRepository implements PartnerWalletRepository {
  ApiPartnerWalletRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(partnerJovxApiProvider);

  spring.WalletControllerClient get _wallets => _api.walletController;

  @override
  Future<PartnerWallet> wallet() async {
    try {
      final w = await _wallets.own();
      return PartnerWallet(
        partnerName: (w.partnerName ?? '').trim(),
        topupWhatsappPhone: w.topupWhatsappPhone,
        balance: w.balance ?? 0,
        held: w.held ?? 0,
        low: w.low ?? false,
        lowBalanceThreshold: w.lowBalanceThreshold ?? 0,
        frozen: w.frozen ?? false,
        minTopup: w.minTopup ?? 0,
        maxTopup: w.maxTopup ?? 0,
        canRequestTopup: w.canRequestTopup ?? false,
        canRequestRefund: w.canRequestRefund ?? false,
        ledger: [for (final l in w.ledger ?? const <spring.LedgerView>[]) _ledger(l)],
        requests: [for (final r in w.requests ?? const <spring.RequestView>[]) _request(r)],
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerWalletRequest> requestTopup(PartnerWalletDraft d) async {
    try {
      final r = await _wallets.topup(
        body: spring.TopupRequest(
          requestId: d.requestId,
          amount: d.amount,
          method: switch (d.method) {
            PartnerPaymentMethod.cash => spring.TopupRequestMethod.cash,
            PartnerPaymentMethod.transfer => spring.TopupRequestMethod.transfer,
            PartnerPaymentMethod.shamCash => spring.TopupRequestMethod.shamCash,
            PartnerPaymentMethod.other => spring.TopupRequestMethod.other,
          },
          reference: _blankToNull(d.reference),
          note: _blankToNull(d.note),
        ),
      );
      return _request(r);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<PartnerWalletRequest> requestRefund(PartnerWalletDraft d) async {
    try {
      final r = await _wallets.refund(
        body: spring.RefundRequest(
          requestId: d.requestId,
          amount: d.amount,
          method: switch (d.method) {
            PartnerPaymentMethod.cash => spring.RefundRequestMethod.cash,
            PartnerPaymentMethod.transfer => spring.RefundRequestMethod.transfer,
            PartnerPaymentMethod.shamCash => spring.RefundRequestMethod.shamCash,
            PartnerPaymentMethod.other => spring.RefundRequestMethod.other,
          },
          reference: _blankToNull(d.reference),
          note: _blankToNull(d.note),
        ),
      );
      return _request(r);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  static String? _blankToNull(String? v) {
    final t = v?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  static PartnerLedgerEntry _ledger(spring.LedgerView l) {
    final k = l.kind;
    return PartnerLedgerEntry(
      kind: k is spring.LedgerViewKindKnown
          ? switch (k.value) {
              spring.LedgerViewKindValue.topupApproved => PartnerLedgerKind.topupApproved,
              spring.LedgerViewKindValue.directTopup => PartnerLedgerKind.directTopup,
              spring.LedgerViewKindValue.refundHeld => PartnerLedgerKind.refundHeld,
              spring.LedgerViewKindValue.refundReleased => PartnerLedgerKind.refundReleased,
              spring.LedgerViewKindValue.salePoints => PartnerLedgerKind.salePoints,
              spring.LedgerViewKindValue.salePointsReturned => PartnerLedgerKind.salePointsReturned,
            }
          : PartnerLedgerKind.other,
      delta: l.delta ?? 0,
      balanceAfter: l.balanceAfter ?? 0,
      createdAt: l.createdAt,
    );
  }

  static PartnerPaymentMethod _method(Object? m) {
    final v = switch (m) {
      spring.RequestViewMethodKnown(:final value) => value.value,
      spring.RequestViewPayoutMethodKnown(:final value) => value.value,
      _ => '',
    };
    return switch (v) {
      'CASH' => PartnerPaymentMethod.cash,
      'TRANSFER' => PartnerPaymentMethod.transfer,
      'SHAM_CASH' => PartnerPaymentMethod.shamCash,
      _ => PartnerPaymentMethod.other,
    };
  }

  static PartnerWalletRequest _request(spring.RequestView r) {
    final kind = r.kind;
    final status = r.status;
    final payout = r.payoutMethod;
    return PartnerWalletRequest(
      id: r.id ?? '',
      kind: kind is spring.RequestViewKindKnown && kind.value == spring.RequestViewKindValue.refund
          ? PartnerWalletRequestKind.refund
          : PartnerWalletRequestKind.topup,
      amount: r.amount ?? 0,
      method: _method(r.method),
      status: status is spring.RequestViewStatusKnown
          ? switch (status.value) {
              spring.RequestViewStatusValue.approved => PartnerWalletRequestStatus.approved,
              spring.RequestViewStatusValue.rejected => PartnerWalletRequestStatus.rejected,
              spring.RequestViewStatusValue.pending => PartnerWalletRequestStatus.pending,
            }
          : PartnerWalletRequestStatus.pending,
      createdAt: r.createdAt,
      reference: (r.reference ?? '').trim(),
      note: (r.note ?? '').trim(),
      decisionReason: (r.decisionReason ?? '').trim(),
      payoutMethod: payout == null ? null : _method(payout),
      payoutReference: (r.payoutReference ?? '').trim(),
    );
  }
}
