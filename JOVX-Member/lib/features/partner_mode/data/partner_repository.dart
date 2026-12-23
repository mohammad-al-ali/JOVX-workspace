import 'dart:async';


import '../../../core/storage/session_store.dart';
import '../../notifications/data/notifications_repository.dart';
import '../domain/partner_auth_repository.dart';
import '../domain/partner_workspace_repository.dart';
import 'api_partner_auth_repository.dart';
import 'api_partner_workspace_repository.dart';

class PartnerRepository {
  final SessionStore sessions;
  final PartnerAuthRepository? _auth;
  final PartnerWorkspaceRepository? _workspace;
  final NotificationsRepository? _injectedNotifications;

  /// The partner's session, sign-in, sign-out and push token: all on the Spring API.
  PartnerRepository({
    SessionStore? sessions,
    PartnerAuthRepository? auth,
    PartnerWorkspaceRepository? workspace,
    NotificationsRepository? notifications,
  })  : sessions = sessions ?? SessionStore(),
        _auth = auth,
        _workspace = workspace,
        _injectedNotifications = notifications;

  NotificationsRepository get _notifications =>
      _injectedNotifications ?? NotificationsRepository(sessions: sessions, partner: true);

  PartnerAuthRepository get auth => _auth ?? ApiPartnerAuthRepository(sessions: sessions);

  PartnerWorkspaceRepository get workspace => _workspace ?? ApiPartnerWorkspaceRepository();

  /// The phone's push token, on the Spring API with the partner's session.
  Future<void> registerPushDevice({
    required String token,
    required String platform,
    required String appVersion,
    String locale = 'ar',
  }) => _notifications.registerDevice(token: token, platform: platform, appVersion: appVersion, locale: locale);

  Future<void> unregisterPushDevice({required String token}) => _notifications.unregisterDevice(token: token);

  Future<void> logout() => auth.logout();
}
