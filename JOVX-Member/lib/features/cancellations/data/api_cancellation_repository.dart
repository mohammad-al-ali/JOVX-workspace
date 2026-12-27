import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/cancellation_repository.dart';

/// [CancellationRepository] on `/api/v1/member/cancellations` with the member's session.
/// Failures are thrown as the app's [JovxApiException].
class ApiCancellationRepository implements CancellationRepository {
  const ApiCancellationRepository({spring.JovxApi? api}) : _api = api;

  final spring.JovxApi? _api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<List<PendingCancellation>> pending() =>
      _call(() async => pendingCancellationsFrom(await _client.salesController.awaitingCancellations()));

  @override
  Future<void> accept(String cancellationId) =>
      _call(() => _client.salesController.acceptCancellation(cancellationId: cancellationId));

  @override
  Future<void> reject(String cancellationId) =>
      _call(() => _client.salesController.rejectCancellation(cancellationId: cancellationId));

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}

/// The sales as the server returns them, shaped for the screen. A sale without a request id
/// cannot be answered and is left out.
List<PendingCancellation> pendingCancellationsFrom(List<spring.SaleView> sales) => [
  for (final sale in sales)
    if ((sale.cancellation?.id ?? '').isNotEmpty)
      PendingCancellation(
        id: sale.cancellation!.id!,
        storeName: (sale.storeName ?? sale.partnerName ?? '').trim(),
        sellerName: (sale.sellerName ?? '').trim(),
        buyerName: (sale.buyerName ?? '').trim(),
        reason: (sale.cancellation!.reason ?? '').trim(),
        soldAt: sale.createdAt,
        expiresAt: sale.cancellation!.expiresAt,
        netAmount: sale.netAmount ?? 0,
        discountAmount: sale.discountAmount ?? 0,
        points: sale.points ?? 0,
        lines: [
          for (final line in sale.lines ?? const <spring.LineView>[])
            CancelledLine(
              name: (line.name ?? '').trim(),
              quantity: line.quantity ?? 0,
              net: line.lineNet ?? 0,
            ),
        ],
      ),
];
