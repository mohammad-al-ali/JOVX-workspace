import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/renewal_contact.dart';

/// [RenewalContactRepository] on `/admin/settings/renewal-contact`.
final class ApiRenewalContactRepository implements RenewalContactRepository {
  ApiRenewalContactRepository(this.api);

  final JovxApi api;

  RenewalContactControllerClient get _client => api.renewalContactController;

  @override
  Future<String?> whatsappPhone() =>
      _call(() async => (await _client.adminRenewalContact()).whatsappPhone);

  @override
  Future<String?> save(String? phone) {
    final typed = phone?.trim() ?? '';
    return _call(
      () async => (await _client.updateRenewalContact(
        body: RenewalContactRequest(whatsappPhone: typed.isEmpty ? null : typed),
      ))
          .whatsappPhone,
    );
  }

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw RenewalContactException(switch (failure.code) {
        'INVALID_PHONE_NUMBER' || 'INVALID_REQUEST' => RenewalContactFailure.invalidPhone,
        _ when failure.isNetwork => RenewalContactFailure.network,
        _ when failure.isForbidden => RenewalContactFailure.forbidden,
        _ => RenewalContactFailure.unknown,
      });
    }
  }
}
