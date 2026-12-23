import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_product_review_repository.dart';
import 'domain/product_review.dart';

final productReviewRepositoryProvider = Provider<ProductReviewRepository>(
  (ref) => ApiProductReviewRepository(ref.watch(jovxApiProvider)),
);
