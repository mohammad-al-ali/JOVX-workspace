import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_error_bridge.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/member_location_repository.dart';

/// [MemberLocationRepository] on the Spring API (`/api/v1/member/location`).
final class ApiMemberLocationRepository implements MemberLocationRepository {
  ApiMemberLocationRepository({SessionStore? sessions, spring.JovxApi? memberApi})
      : _sessions = sessions ?? SessionStore(),
        _memberApi = memberApi;

  final SessionStore _sessions;
  final spring.JovxApi? _memberApi;

  @override
  Future<SavedLocation?> read() async =>
      _saved(await _call((client) => client.memberLocationController.readMyLocation()));

  @override
  Future<SavedLocation?> save(CapturedPosition position) async => _saved(
        await _call(
          (client) => client.memberLocationController.saveMyLocation(
            body: spring.SaveLocationRequest(
              latitude: position.latitude,
              longitude: position.longitude,
              accuracyMeters: position.accuracyMeters,
              capturedAt: position.capturedAt.toUtc(),
              consent: true,
            ),
          ),
        ),
      );

  @override
  Future<void> delete() => _call((client) => client.memberLocationController.deleteMyLocation());

  SavedLocation? _saved(spring.MemberLocationView view) {
    final location = view.location;
    if (location == null) return null;
    return SavedLocation(savedAt: location.savedAt.toLocal(), accuracyMeters: location.accuracyMeters);
  }

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    if (await _sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _memberApi ?? appContainer.read(jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }
}
