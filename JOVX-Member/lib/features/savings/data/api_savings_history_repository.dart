import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/savings_history.dart';
import '../domain/savings_models.dart';
import 'savings_repository.dart';

/// [SavingsHistoryRepository] on `GET /member/purchases`: the server searches
/// store, partner and product names, keeps the Damascus days asked for,
/// sorts, pages and counts the matches.
final class ApiSavingsHistoryRepository implements SavingsHistoryRepository {
  ApiSavingsHistoryRepository({spring.JovxApi? api}) : _api = api;

  final spring.JovxApi? _api;

  @override
  Future<SavingsHistoryPage> page(
    SavingsHistoryQuery query, {
    required SavingsDay today,
    int offset = 0,
    int limit = 30,
  }) async {
    final spring.JovxApi client = _api ?? appContainer.read(jovxApiProvider);
    final range = query.range(today);
    final text = query.text.trim();
    try {
      final answer = await client.salesController.purchases(
        q: text.isEmpty ? null : text,
        from: range.from == null ? null : savingsDayText(range.from!),
        to: range.to == null ? null : savingsDayText(range.to!),
        sort: query.sort == SavingsSort.newest ? null : query.sort.wire,
        offset: offset,
        limit: limit,
      );
      final items = [
        for (final sale in answer.items ?? const <spring.SaleView>[])
          SavingsTransaction.fromJson(savingsRowJson(sale)),
      ];
      return SavingsHistoryPage(
        items: items,
        // An older server sends no count; what it sent is all there is.
        matching: answer.matching ?? offset + items.length,
      );
    } catch (error) {
      throw legacyApiException(error);
    }
  }
}
