import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_sheet.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../services/notification_permission_gateway.dart';
import 'notifications_strings.dart';

/// Offers to turn the phone's notifications on, over the inbox. Closes by
/// itself, with a short confirmation, once they are on.
Future<void> showNotificationPermissionSheet(
  BuildContext context,
  NotificationPermissionGateway gateway,
) =>
    showJovxSheet<void>(
      context: context,
      builder: (_) => _PermissionSheet(gateway: gateway, messenger: context),
    );

class _PermissionSheet extends StatefulWidget {
  const _PermissionSheet({required this.gateway, required this.messenger});

  final NotificationPermissionGateway gateway;

  /// The inbox's context: the confirmation shows after the sheet is gone.
  final BuildContext messenger;

  @override
  State<_PermissionSheet> createState() => _PermissionSheetState();
}

class _PermissionSheetState extends State<_PermissionSheet> with WidgetsBindingObserver {
  bool busy = false;

  /// The phone's prompt was asked and the permission is still not given: the
  /// next tap goes to the phone's settings, where it can be turned on.
  bool needsSettings = false;

  /// The phone's settings page could not be opened.
  bool settingsFailed = false;

  /// The sheet is closing: only one pop, whichever path asks first, or the
  /// second would close the inbox under it.
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Back from the phone's settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && needsSettings) unawaited(_closeIfAllowed());
  }

  Future<bool> _closeIfAllowed() async {
    if (_closing) return true;
    final allowed = await widget.gateway.isAllowed() ?? false;
    if (!allowed || !mounted || _closing) return _closing;
    _closing = true;
    final messenger = widget.messenger;
    Navigator.of(context).pop();
    if (messenger.mounted) showJovxSnack(messenger, JovxNotificationsStrings.permissionEnabled);
    return true;
  }

  void _later() {
    if (_closing) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  Future<void> _enable() async {
    if (busy || _closing) return;
    setState(() => busy = true);
    try {
      if (needsSettings) {
        final opened = await widget.gateway.openSettings();
        if (mounted) setState(() => settingsFailed = !opened);
        return;
      }
      await widget.gateway.request();
      if (await _closeIfAllowed()) return;
      if (mounted) setState(() => needsSettings = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 4, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: CircleAvatar(
              radius: 28,
              backgroundColor: JovxColors.mintSoft,
              child: Icon(Icons.notifications_active_outlined, color: JovxColors.emerald, size: 28),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            JovxNotificationsStrings.permissionTitle,
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            JovxNotificationsStrings.permissionBody,
            textAlign: TextAlign.center,
            style: text.bodyMedium,
          ),
          if (needsSettings) ...[
            const SizedBox(height: 10),
            Text(
              settingsFailed
                  ? JovxNotificationsStrings.permissionSettingsFailed
                  : JovxNotificationsStrings.permissionSettingsHint,
              key: Key(settingsFailed ? 'notification-permission-settings-failed' : 'notification-permission-hint'),
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: JovxColors.gray),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('notification-permission-enable'),
            onPressed: busy ? null : _enable,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: Text(
              needsSettings
                  ? JovxNotificationsStrings.permissionOpenSettings
                  : JovxNotificationsStrings.permissionEnable,
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            key: const Key('notification-permission-later'),
            onPressed: _later,
            child: const Text(JovxNotificationsStrings.permissionLater),
          ),
        ],
      ),
    );
  }
}
