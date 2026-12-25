import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_partner_wallet_repository.dart';
import 'domain/partner_wallets.dart';

final partnerWalletRepositoryProvider = Provider<PartnerWalletRepository>(
  (ref) => ApiPartnerWalletRepository(ref.watch(jovxApiProvider)),
);
