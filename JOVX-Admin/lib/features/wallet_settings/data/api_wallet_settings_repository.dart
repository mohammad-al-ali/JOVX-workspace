import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/wallet_settings.dart';

/// [WalletSettingsRepository] on `GET` / `PUT /admin/wallets/settings`.
final class ApiWalletSettingsRepository implements WalletSettingsRepository {
  ApiWalletSettingsRepository(this.api);

  final JovxApi api;

  @override
  Future<WalletLimits> load() => _call(() async => _limits(await api.walletController.settings()));

  @override
  Future<WalletLimits> save(WalletLimits limits) => _call(
    () async => _limits(
      await api.walletController.updateSettings(
        body: SettingsRequest(
          minTopup: limits.minTopup,
          maxTopup: limits.maxTopup,
          lowBalanceThreshold: limits.lowBalanceThreshold,
        ),
      ),
    ),
  );

  static WalletLimits _limits(SettingsView view) => WalletLimits(
    minTopup: view.minTopup ?? 0,
    maxTopup: view.maxTopup ?? 0,
    lowBalanceThreshold: view.lowBalanceThreshold ?? 0,
  );

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw WalletSettingsException(switch (failure.code) {
        'INVALID_WALLET_LIMITS' => WalletSettingsFailure.invalidLimits,
        _ when failure.isNetwork => WalletSettingsFailure.network,
        _ when failure.isUnauthenticated => WalletSettingsFailure.sessionEnded,
        _ when failure.isForbidden => WalletSettingsFailure.forbidden,
        _ when failure.status == 400 => WalletSettingsFailure.invalidLimits,
        _ => WalletSettingsFailure.unknown,
      });
    }
  }
}
