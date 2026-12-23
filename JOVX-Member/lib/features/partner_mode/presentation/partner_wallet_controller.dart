import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_wallet_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_wallet_repository.dart';
import 'partner_home_controller.dart';

/// The Arabic sentence for what the server (or the network) answered to a wallet request.
String partnerWalletErrorText(Object error) {
  if (error is JovxApiException) {
    final known = JovxPartnerWalletStrings.errors[error.code];
    if (known != null) return known;
    if (error.status == 403) return JovxPartnerWalletStrings.errors['FORBIDDEN']!;
  }
  return JovxPartnerWalletStrings.unknownError;
}

/// State of the wallet tab: the wallet as the server last returned it, and the requests
/// the partner sends. An earlier answer stays on screen while a reload runs or fails.
class PartnerWalletController extends ChangeNotifier {
  PartnerWalletController({required this.repository});

  final PartnerWalletRepository repository;

  PartnerSection<PartnerWallet> wallet = const PartnerSection.loading();
  bool _disposed = false;

  Future<void> load() async {
    wallet = PartnerSection.loading(wallet.value);
    _notify();
    try {
      wallet = PartnerSection.ready(await repository.wallet());
    } catch (error) {
      wallet = PartnerSection.failed(partnerHomeFailureOf(error), wallet.value);
    }
    _notify();
  }

  /// Sends a top-up or refund request, then reads the wallet again (a refund holds points
  /// at once). Throws the server's refusal so the form can show it.
  Future<void> submit(PartnerWalletRequestKind kind, PartnerWalletDraft draft) async {
    if (kind == PartnerWalletRequestKind.topup) {
      await repository.requestTopup(draft);
    } else {
      await repository.requestRefund(draft);
    }
    await load();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
