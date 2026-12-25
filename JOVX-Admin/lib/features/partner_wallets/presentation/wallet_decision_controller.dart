import 'package:flutter/foundation.dart';

import '../domain/partner_wallets.dart';

/// What a screen that decides wallet requests shares: one command at a time,
/// then what the server holds is read again. Every rule is the server's.
abstract class WalletDecisionController extends ChangeNotifier {
  WalletDecisionController(this.repository);

  final PartnerWalletRepository repository;

  /// A command is being sent.
  bool busy = false;

  /// The request being decided, for the progress on its card.
  String? decidingId;

  /// Why the last decision was refused; null before one and after a success.
  PartnerWalletFailure? decisionFailure;

  bool _disposed = false;

  /// Reads again what the screen shows.
  Future<void> load();

  /// [request] is no longer waiting on the server.
  @protected
  void settled(WalletRequest request) {}

  /// Approves [request]; true when the server did it.
  Future<bool> approve(
    WalletRequest request, {
    WalletPaymentMethod? payoutMethod,
    String payoutReference = '',
  }) => _decide(
    request,
    () => repository.approve(
      request.id,
      payoutMethod: payoutMethod,
      payoutReference: payoutReference,
    ),
  );

  /// Refuses [request]; true when the server did it.
  Future<bool> reject(WalletRequest request, String reason) =>
      _decide(request, () => repository.reject(request.id, reason));

  Future<bool> _decide(
    WalletRequest request,
    Future<WalletRequest> Function() send,
  ) async {
    if (busy) return false;
    busy = true;
    decidingId = request.id;
    decisionFailure = null;
    notify();
    var done = false;
    try {
      await send();
      done = true;
    } on PartnerWalletException catch (error) {
      decisionFailure = error.reason;
    } catch (_) {
      decisionFailure = PartnerWalletFailure.unknown;
    }
    // Decided here, or by someone else before this answer.
    final gone =
        done ||
        decisionFailure == PartnerWalletFailure.requestDecided ||
        decisionFailure == PartnerWalletFailure.requestNotFound;
    if (gone) settled(request);
    busy = false;
    decidingId = null;
    notify();
    if (gone) await load();
    return done;
  }

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
