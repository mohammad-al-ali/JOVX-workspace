import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/membership_sale.dart';

/// [MembershipSaleRepository] on `GET /admin/membership-plans` and
/// `POST /admin/members`.
final class ApiMembershipSaleRepository implements MembershipSaleRepository {
  ApiMembershipSaleRepository(this.api);

  final JovxApi api;

  @override
  Future<List<SalePlan>> activePlans() async {
    try {
      final plans = await api.membershipAdminController.plans();
      return [
        for (final plan in plans)
          if (plan.active == true && (plan.id ?? '').isNotEmpty)
            SalePlan(
              id: plan.id!,
              name: (plan.name ?? '').trim(),
              priceAmount: plan.priceAmount ?? 0,
              currency: plan.currency ?? '',
              durationMonths: plan.durationMonths ?? 0,
            ),
      ];
    } on DioException catch (error) {
      throw MembershipSaleException(_reason(ApiFailure.from(error)));
    }
  }

  @override
  Future<SoldMembership> sell(String requestId, MembershipSale sale) async {
    try {
      final reference = sale.paymentReference.trim();
      final result = await api.membershipAdminController.sell1(
        body: SellMembershipRequest(
          requestId: requestId,
          name: sale.name.trim(),
          phone: sale.phone.trim(),
          cardCode: sale.cardCode.trim(),
          recoveryCode: sale.recoveryCode.trim(),
          planId: sale.planId,
          payment: PaymentRequest(
            method: switch (sale.paymentMethod) {
              SalePaymentMethod.cash => PaymentRequestMethod.cash,
              SalePaymentMethod.transfer => PaymentRequestMethod.transfer,
              SalePaymentMethod.other => PaymentRequestMethod.other,
            },
            reference: reference.isEmpty ? null : reference,
          ),
        ),
      );
      return SoldMembership(
        memberNumber: result.memberNumber ?? '',
        expiresAt: result.expiresAt,
      );
    } on DioException catch (error) {
      throw MembershipSaleException(_reason(ApiFailure.from(error)));
    }
  }

  static MembershipSaleFailure _reason(ApiFailure failure) =>
      switch (failure.code) {
        'INVALID_CARD_CODE' => MembershipSaleFailure.invalidCardCode,
        'INVALID_RECOVERY_CODE' => MembershipSaleFailure.invalidRecoveryCode,
        'INVALID_REQUEST' => MembershipSaleFailure.invalidRequest,
        'CARD_NOT_AVAILABLE' => MembershipSaleFailure.cardNotAvailable,
        'PHONE_ALREADY_REGISTERED' => MembershipSaleFailure.phoneTaken,
        'PLAN_NOT_FOUND' => MembershipSaleFailure.planNotFound,
        'PLAN_INACTIVE' => MembershipSaleFailure.planInactive,
        'REQUEST_ID_REUSED' => MembershipSaleFailure.requestIdReused,
        _ when failure.isNetwork => MembershipSaleFailure.network,
        _ when failure.isUnauthenticated => MembershipSaleFailure.sessionEnded,
        _ when failure.isForbidden => MembershipSaleFailure.forbidden,
        _ when failure.status == 400 => MembershipSaleFailure.invalidRequest,
        _ => MembershipSaleFailure.unknown,
      };
}
