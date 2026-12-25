import 'package:flutter/foundation.dart';

import '../domain/partner_registration.dart';

sealed class RegistrationOutcome {
  const RegistrationOutcome();
}

/// Created and active.
final class RegistrationDone extends RegistrationOutcome {
  final String partnerId;
  const RegistrationDone(this.partnerId);
}

/// Created, still PENDING: only [PartnerRegistrationController.retryActivation] may follow.
final class RegistrationNotActivated extends RegistrationOutcome {
  final PartnerRegistrationFailure reason;
  const RegistrationNotActivated(this.reason);
}

/// Nothing was created.
final class RegistrationFailed extends RegistrationOutcome {
  final PartnerRegistrationFailure reason;
  const RegistrationFailed(this.reason);
}

/// The create-then-activate flow. It never keeps the PIN: only the id of a
/// partner waiting for activation, so a retry cannot create it twice.
class PartnerRegistrationController extends ChangeNotifier {
  PartnerRegistrationController(this.repository);

  final PartnerRegistrationRepository repository;

  String? _pendingPartnerId;
  bool _busy = false;

  bool get busy => _busy;
  bool get awaitingActivation => _pendingPartnerId != null;

  Future<RegistrationOptions> options() => repository.options();

  Future<RegistrationOutcome> submit(NewPartner partner) async {
    if (_busy) return const RegistrationFailed(PartnerRegistrationFailure.unknown);
    if (_pendingPartnerId != null) return retryActivation();
    _set(true);
    try {
      return RegistrationDone(await repository.register(partner));
    } on PartnerNotActivatedException catch (error) {
      _pendingPartnerId = error.partnerId;
      return RegistrationNotActivated(error.reason);
    } on PartnerRegistrationException catch (error) {
      return RegistrationFailed(error.reason);
    } finally {
      _set(false);
    }
  }

  Future<RegistrationOutcome> retryActivation() async {
    final id = _pendingPartnerId;
    if (id == null || _busy) return const RegistrationFailed(PartnerRegistrationFailure.unknown);
    _set(true);
    try {
      await repository.activate(id);
      _pendingPartnerId = null;
      return RegistrationDone(id);
    } on PartnerRegistrationException catch (error) {
      return RegistrationNotActivated(error.reason);
    } finally {
      _set(false);
    }
  }

  void _set(bool value) {
    _busy = value;
    notifyListeners();
  }
}
