import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/renewal_request.dart';

/// [RenewalRequestRepository] on `/admin/renewal-requests`.
final class ApiRenewalRequestRepository implements RenewalRequestRepository {
  ApiRenewalRequestRepository(this.api);

  final JovxApi api;

  RenewalRequestControllerClient get _client => api.renewalRequestController;

  @override
  Future<RenewalRequestPage> list({
    RenewalRequestStatus status = RenewalRequestStatus.pending,
    String? memberNumber,
    int offset = 0,
  }) =>
      _call(() async {
        final number = memberNumber?.trim() ?? '';
        final page = await _client.adminRenewalRequests(
          status: switch (status) {
            RenewalRequestStatus.approved => AdminRenewalRequestsStatus.approved,
            RenewalRequestStatus.rejected => AdminRenewalRequestsStatus.rejected,
            RenewalRequestStatus.cancelled => AdminRenewalRequestsStatus.cancelled,
            _ => AdminRenewalRequestsStatus.pending,
          },
          memberNumber: number.isEmpty ? null : number,
          offset: offset,
        );
        return RenewalRequestPage([for (final row in page.items ?? const <AdminRenewalRequestView>[]) _row(row)],
            hasMore: page.hasMore ?? false);
      });

  @override
  Future<RenewalRequestRow> approve(String id, {required RenewalPaymentMethod method, String reference = ''}) =>
      _call(() async {
        final typed = reference.trim();
        return _row(await _client.approveRenewalRequest(
          requestId: id,
          body: ApproveRenewalRequest(
            payment: PaymentRequest(
              method: switch (method) {
                RenewalPaymentMethod.cash => PaymentRequestMethod.cash,
                RenewalPaymentMethod.transfer => PaymentRequestMethod.transfer,
                RenewalPaymentMethod.other => PaymentRequestMethod.other,
              },
              reference: typed.isEmpty ? null : typed,
            ),
          ),
        ));
      });

  @override
  Future<RenewalRequestRow> reject(String id, {required String note}) => _call(() async =>
      _row(await _client.rejectRenewalRequest(requestId: id, body: RejectRenewalRequest(note: note.trim()))));

  static RenewalRequestRow _row(AdminRenewalRequestView v) => RenewalRequestRow(
        id: v.id ?? '',
        status: switch (v.status?.toJson()) {
          'PENDING' => RenewalRequestStatus.pending,
          'APPROVED' => RenewalRequestStatus.approved,
          'REJECTED' => RenewalRequestStatus.rejected,
          'CANCELLED' => RenewalRequestStatus.cancelled,
          _ => RenewalRequestStatus.unknown,
        },
        memberNumber: v.memberNumber ?? '',
        memberName: v.memberName ?? '',
        memberPhone: v.memberPhone ?? '',
        planName: v.planName ?? '',
        priceAmount: v.priceAmount ?? 0,
        currency: v.currency ?? '',
        durationMonths: v.durationMonths ?? 0,
        previousExpiresAt: v.previousExpiresAt,
        previewExpiresAt: v.previewExpiresAt,
        requestedAt: v.requestedAt,
        reviewedAt: v.reviewedAt,
        reviewedByName: v.reviewedByName ?? '',
        reviewNote: v.reviewNote ?? '',
        newExpiresAt: v.newExpiresAt,
        paymentMethod: switch (v.paymentMethod?.toJson()) {
          'CASH' => RenewalPaymentMethod.cash,
          'TRANSFER' => RenewalPaymentMethod.transfer,
          'OTHER' => RenewalPaymentMethod.other,
          _ => null,
        },
      );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw RenewalRequestException(failure.isNetwork ? 'NETWORK_UNAVAILABLE' : failure.code);
    }
  }
}
