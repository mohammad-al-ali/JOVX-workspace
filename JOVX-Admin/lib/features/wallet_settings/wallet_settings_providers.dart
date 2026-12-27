import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_providers.dart';
import 'data/api_wallet_settings_repository.dart';
import 'domain/wallet_settings.dart';

final walletSettingsRepositoryProvider = Provider<WalletSettingsRepository>(
  (ref) => ApiWalletSettingsRepository(ref.watch(jovxApiProvider)),
);
