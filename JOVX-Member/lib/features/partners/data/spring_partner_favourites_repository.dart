import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../domain/partner_favourites_repository.dart';

/// The partners' hearts from the Spring API (`/api/v1/member/...`).
///
/// Failures are thrown as the app's [JovxApiException], as the Store does: an
/// unknown or hidden partner is `PARTNER_NOT_FOUND` (404 of the add), a
/// session that ended is `AUTH_REQUIRED`, a lost connection `NETWORK_ERROR`.
/// Removing never fails for a signed-in account (the server always answers 204).
class SpringPartnerFavouritesRepository implements PartnerFavouritesRepository {
  final spring.JovxApi? _api;

  const SpringPartnerFavouritesRepository({spring.JovxApi? api}) : _api = api;

  spring.JovxApi get _client => _api ?? appContainer.read(jovxApiProvider);

  @override
  Future<Set<String>> ids() => _call(() async {
    final answer = await _client.memberPartnerController.partnerFavouriteIds();
    return {
      for (final id in answer.partnerIds ?? const <String>[])
        if (id.trim().isNotEmpty) id.trim(),
    };
  });

  @override
  Future<void> set(String partnerId, {required bool favourite}) => _call(
    () => favourite
        ? _client.memberPartnerController.addPartnerFavourite(
            partnerId: partnerId,
          )
        : _client.memberPartnerController.removePartnerFavourite(
            partnerId: partnerId,
          ),
  );

  Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}
