import '../domain/partner_wallets.dart';
import 'wallet_decision_controller.dart';

/// The top-up or refund requests that wait for the administration.
class WalletRequestsController extends WalletDecisionController {
  WalletRequestsController(super.repository, this.kind);

  final WalletRequestKind kind;

  List<WalletRequest> requests = const [];
  bool loading = false;

  /// A load answered at least once; before it the list is not known to be empty.
  bool loaded = false;

  /// Why the last load failed; null when it did not.
  PartnerWalletFailure? failure;

  @override
  Future<void> load() async {
    if (loading) return;
    loading = true;
    notify();
    try {
      requests = await repository.pendingRequests(kind);
      failure = null;
      loaded = true;
    } on PartnerWalletException catch (error) {
      failure = error.reason;
    } catch (_) {
      failure = PartnerWalletFailure.unknown;
    } finally {
      loading = false;
      notify();
    }
  }

  @override
  void settled(WalletRequest request) {
    requests = [
      for (final waiting in requests)
        if (waiting.id != request.id) waiting,
    ];
  }
}
