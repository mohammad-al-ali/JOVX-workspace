/// The limits of every partner wallet (`/admin/wallets/settings`), in points.
class WalletLimits {
  /// The smallest and the largest top-up a partner may ask for.
  final int minTopup;
  final int maxTopup;

  /// A wallet below this many points is shown as low; 0 switches the alert off.
  final int lowBalanceThreshold;

  const WalletLimits({
    required this.minTopup,
    required this.maxTopup,
    required this.lowBalanceThreshold,
  });
}

enum WalletSettingsFailure { invalidLimits, sessionEnded, forbidden, network, unknown }

class WalletSettingsException implements Exception {
  final WalletSettingsFailure reason;
  const WalletSettingsException(this.reason);
}

/// The server decides what limits are valid and who may change them.
abstract interface class WalletSettingsRepository {
  Future<WalletLimits> load();

  /// Saves and returns what the server stored.
  Future<WalletLimits> save(WalletLimits limits);
}
