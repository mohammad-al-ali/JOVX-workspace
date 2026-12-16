import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../domain/partner_contact_phone_repository.dart';

/// [PartnerContactPhoneRepository] on the Spring API (`GET`/`PUT
/// /api/v1/partner/contact-phone`, role `PARTNER`, owner only).
///
/// The [api] is given, not read from the app container: it must carry the
/// partner's session, which does not exist on Spring yet (partner mode still
/// signs in on the legacy system). Wire it when partner sign-in moves.
final class ApiPartnerContactPhoneRepository implements PartnerContactPhoneRepository {
  ApiPartnerContactPhoneRepository({required spring.JovxApi api}) : _api = api;

  final spring.JovxApi _api;

  @override
  Future<String?> load() async {
    try {
      final view = await _api.partnerManagementController.ownPartnerContactPhone();
      return _stored(view.partnerContactPhone);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  @override
  Future<String?> save(String? phone) async {
    // Trimming is all the app does: the server normalises and validates.
    // A blank number is sent as no number, which clears it.
    final text = phone?.trim();
    try {
      final view = await _api.partnerManagementController.setOwnPartnerContactPhone(
        body: spring.PartnerContactPhoneRequest(
          partnerContactPhone: (text == null || text.isEmpty) ? null : text,
        ),
      );
      return _stored(view.partnerContactPhone);
    } catch (error) {
      throw legacyApiException(error);
    }
  }

  static String? _stored(String? value) {
    final text = value?.trim();
    return (text == null || text.isEmpty) ? null : text;
  }
}
