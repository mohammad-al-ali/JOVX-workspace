import 'dart:math';

import '../domain/partner_wallets.dart';
import 'wallet_decision_controller.dart';

/// One partner's wallet: read it, decide its waiting requests and record the
/// administration's own top-up.
class PartnerWalletController extends WalletDecisionController {
  PartnerWalletController(
    super.repository,
    this.partnerId, {
    String Function()? newRequestId,
  }) : newRequestId = newRequestId ?? _uuid;

  final String partnerId;

  /// Makes the id of one top-up form; the form sends it with every attempt.
  final String Function() newRequestId;

  PartnerWallet? wallet;
  bool loading = false;

  /// Why the last load failed; null when it did not.
  PartnerWalletFailure? failure;

  /// Why the last top-up was refused; null before one and after a success.
  PartnerWalletFailure? topupFailure;

  /// The requests of this wallet that wait for a decision, oldest first.
  List<WalletRequest> get waiting => [
    for (final request in (wallet?.requests ?? const <WalletRequest>[]).reversed)
      if (request.pending) request,
  ];

  /// The requests already decided, newest first.
  List<WalletRequest> get decided => [
    for (final request in wallet?.requests ?? const <WalletRequest>[])
      if (!request.pending) request,
  ];

  @override
  Future<void> load() async {
    if (loading) return;
    loading = true;
    notify();
    try {
      wallet = await repository.wallet(partnerId);
      failure = null;
    } on PartnerWalletException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = PartnerWalletFailure.unknown;
    } finally {
      loading = false;
      notify();
    }
  }

  /// Records [topup]; the request the server stored, or null when it refused
  /// ([topupFailure] then says why).
  Future<WalletRequest?> topUp(DirectTopup topup) async {
    if (busy) return null;
    busy = true;
    topupFailure = null;
    notify();
    WalletRequest? stored;
    try {
      stored = await repository.topUp(partnerId, topup);
    } on PartnerWalletException catch (error) {
      topupFailure = error.reason;
    } catch (_) {
      topupFailure = PartnerWalletFailure.unknown;
    }
    // Still busy while the new balance is read, so the form cannot be sent twice.
    if (stored != null) await load();
    busy = false;
    notify();
    return stored;
  }

  static final _random = Random.secure();

  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
