import 'partner_models.dart';

/// What the partner dashboard shows right after sign-in: who the signed-in
/// account works for, its role, its store and its latest sales.
abstract interface class PartnerWorkspaceRepository {
  /// Throws `JovxApiException` (the code the server answered, `AUTH_REQUIRED`
  /// when there is no valid session, `PARTNER_NOT_ACTIVE` when the partner or the
  /// account may not work any more).
  Future<PartnerMe> load({int transactionLimit = 12});
}
