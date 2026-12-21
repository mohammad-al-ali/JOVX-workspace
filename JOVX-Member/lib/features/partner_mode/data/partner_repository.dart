import 'dart:async';


import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/storage/member_session_identity.dart';
import '../domain/partner_auth_repository.dart';
import '../domain/partner_workspace_repository.dart';
import 'api_partner_auth_repository.dart';
import 'api_partner_workspace_repository.dart';
import '../domain/partner_profile_models.dart';

class PartnerRepository {
  final JovxApi api;
  final SessionStore sessions;
  final PartnerAuthRepository? _auth;
  final PartnerWorkspaceRepository? _workspace;

  /// Sign-in, sign-out and the dashboard run on the Spring API; everything else
  /// here still calls the legacy functions with a legacy session.
  PartnerRepository({
    JovxApi? api,
    SessionStore? sessions,
    PartnerAuthRepository? auth,
    PartnerWorkspaceRepository? workspace,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        _auth = auth,
        _workspace = workspace;

  PartnerAuthRepository get auth => _auth ?? ApiPartnerAuthRepository(sessions: sessions);

  PartnerWorkspaceRepository get workspace => _workspace ?? ApiPartnerWorkspaceRepository();

  Future<StoredSession> _requireSession() async {
    final session = await sessions.readPartner();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    // A Spring partner session is never sent to the legacy functions: this call
    // belongs to a screen that has not moved to the Spring API yet.
    if (isSpringSession(session)) throw JovxApiException('FEATURE_NOT_MIGRATED');
    return session;
  }

  Future<PartnerProfileData> profile() async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
    return PartnerProfileData.fromJson(data);
  }

  Future<PartnerProfileData> updateProfile({
    required String description,
    required String phone,
    required String whatsapp,
    required String instagramUrl,
    required String facebookUrl,
    required String websiteUrl,
    required String city,
    required String address,
    Map<String, dynamic>? openingHours,
  }) async {
    final session = await _requireSession();
    final body = <String, dynamic>{
      'action': 'update_profile',
      'description': description,
      'phone': phone,
      'whatsapp': whatsapp,
      'instagram_url': instagramUrl,
      'facebook_url': facebookUrl,
      'website_url': websiteUrl,
      'city': city,
      'address': address,
    };
    if (openingHours != null) {
      body['opening_hours'] = openingHours;
    }
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: body,
    );
    return PartnerProfileData.fromJson(data);
  }

  Future<String> uploadProfileImage(String jpegDataUri) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'upload_image',
        'image_base64': jpegDataUri,
      },
    );
    return (data['image_url'] ?? '').toString();
  }

  Future<void> deleteProfileImage() async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: const {'action': 'delete_image'},
    );
  }

  Future<PartnerProfileBranch> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerLocation,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return PartnerProfileBranch.fromJson(data['branch']);
  }

  Future<void> registerPushDevice({
    required String token,
    required String platform,
    required String appVersion,
    String locale = 'ar',
  }) async {
    final session = await _requireSession();
    await api.rpc(
      'partner_register_push_device_v1',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'p_token': token,
        'p_platform': platform,
        'p_app_version': appVersion,
        'p_locale': locale,
      },
    );
  }

  Future<void> unregisterPushDevice({required String token}) async {
    if (token.trim().isEmpty) return;
    final session = await _requireSession();
    await api.rpc(
      'partner_unregister_push_device_v1',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'p_token': token},
    );
  }

  Future<void> logout() => auth.logout();
}
