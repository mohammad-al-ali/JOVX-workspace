import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/partner_contact_phone.dart';

/// [PartnerContactPhoneRepository] on `GET /admin/partners/{id}` and
/// `PUT /admin/partners/{id}/contact-phone`.
final class ApiPartnerContactPhoneRepository implements PartnerContactPhoneRepository {
  ApiPartnerContactPhoneRepository(this.api);

  final JovxApi api;

  @override
  Future<String?> current(String partnerId) => _call(() async {
    final detail = await api.partnerManagementController.detail(partnerId: partnerId);
    return _blankToNull(detail.partnerContactPhone);
  });

  @override
  Future<String?> save(String partnerId, String? phone) => _call(() async {
    final view = await api.partnerManagementController.setPartnerContactPhone(
      partnerId: partnerId,
      // Only trimmed here: the server accepts local Syrian numbers and decides validity.
      body: PartnerContactPhoneRequest(partnerContactPhone: _blankToNull(phone)),
    );
    return _blankToNull(view.partnerContactPhone);
  });

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw PartnerContactPhoneException(switch (failure.code) {
        'INVALID_PHONE_NUMBER' => PartnerContactPhoneFailure.invalidPhone,
        'PARTNER_NOT_FOUND' => PartnerContactPhoneFailure.notFound,
        _ when failure.isNetwork => PartnerContactPhoneFailure.network,
        _ when failure.isUnauthenticated => PartnerContactPhoneFailure.sessionEnded,
        _ when failure.isForbidden => PartnerContactPhoneFailure.forbidden,
        _ => PartnerContactPhoneFailure.unknown,
      });
    }
  }
}
