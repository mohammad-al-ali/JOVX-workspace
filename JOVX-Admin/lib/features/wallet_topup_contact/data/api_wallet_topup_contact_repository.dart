import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../../renewal_contact/domain/renewal_contact.dart';

/// The top-up WhatsApp number on `/admin/wallets/topup-contact`. It has the same shape as the
/// renewal number, so it reuses that feature's interface, controller and failures.
final class ApiWalletTopupContactRepository implements RenewalContactRepository {
  ApiWalletTopupContactRepository(this.api);

  final JovxApi api;

  WalletControllerClient get _client => api.walletController;

  @override
  Future<String?> whatsappPhone() =>
      _call(() async => (await _client.topupContact()).whatsappPhone);

  @override
  Future<String?> save(String? phone) {
    final typed = phone?.trim() ?? '';
    return _call(
      () async => (await _client.updateTopupContact(
        body: TopupContactRequest(whatsappPhone: typed.isEmpty ? null : typed),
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
