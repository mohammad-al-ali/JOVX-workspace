import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/card_stock.dart';

/// [CardStockRepository] on `/admin/member-cards`.
final class ApiCardStockRepository implements CardStockRepository {
  ApiCardStockRepository(this.api);

  final JovxApi api;

  MembershipAdminControllerClient get _client => api.membershipAdminController;

  @override
  Future<CardInventory> stock({CardStatus? status, String query = ''}) =>
      _call(() async {
        final typed = query.trim();
        final stock = await _client.cards(
          status: switch (status) {
            CardStatus.inStock => CardsStatus.inStock,
            CardStatus.assigned => CardsStatus.assigned,
            CardStatus.suspended => CardsStatus.suspended,
            _ => null,
          },
          q: typed.isEmpty ? null : typed,
        );
        return CardInventory(
          counts: {
            for (final entry in (stock.counts ?? const <String, int>{}).entries)
              _status(entry.key): entry.value,
          },
          cards: [
            for (final card in stock.cards ?? const <CardView>[])
              StockCard(
                id: card.id ?? '',
                code: card.code ?? '',
                status: _status(card.status?.toJson()),
                batchLabel: (card.batchLabel ?? '').trim(),
                memberId: card.memberId,
                registeredAt: card.registeredAt,
                assignedAt: card.assignedAt,
                suspendedAt: card.suspendedAt,
              ),
          ],
        );
      });

  @override
  Future<CardRegistration> register({
    required String batchLabel,
    required String code,
  }) => _call(() async {
    final result = await _client.registerCards(
      body: CardBatchRequest(batchLabel: batchLabel.trim(), codes: [code.trim()]),
    );
    if ((result.added ?? 0) > 0) return CardRegistration.added;
    if ((result.alreadyRegistered ?? const []).isNotEmpty) {
      return CardRegistration.alreadyRegistered;
    }
    // Refused as a code, or blank: the server added nothing.
    return CardRegistration.invalid;
  });

  static CardStatus _status(String? raw) => switch (raw) {
    'IN_STOCK' => CardStatus.inStock,
    'ASSIGNED' => CardStatus.assigned,
    'SUSPENDED' => CardStatus.suspended,
    _ => CardStatus.unknown,
  };

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw CardStockException(switch (failure.code) {
        'INVALID_REQUEST' => CardStockFailure.invalidRequest,
        _ when failure.isNetwork => CardStockFailure.network,
        _ when failure.isUnauthenticated => CardStockFailure.sessionEnded,
        _ when failure.isForbidden => CardStockFailure.forbidden,
        _ when failure.status == 400 => CardStockFailure.invalidRequest,
        _ => CardStockFailure.unknown,
      });
    }
  }
}
