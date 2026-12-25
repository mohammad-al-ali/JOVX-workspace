import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_card_stock_repository.dart';
import 'domain/card_stock.dart';

final cardStockRepositoryProvider = Provider<CardStockRepository>(
  (ref) => ApiCardStockRepository(ref.watch(jovxApiProvider)),
);
