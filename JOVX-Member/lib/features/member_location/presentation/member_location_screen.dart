import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/localization/jovx_member_location_strings.dart';
import '../../../core/location/jovx_location.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/member_place.dart';
import 'member_location_controller.dart';

/// One line that says what is known about the saved position.
String memberLocationSummary(MemberLocationController controller) {
  if (controller.loadFailed) return JovxMemberLocationStrings.loadFailed;
  final saved = controller.saved;
  return saved == null
      ? JovxMemberLocationStrings.invite
      : JovxMemberLocationStrings.lastUpdate(_dateTime(saved.savedAt));
}

/// Shows when the position was saved, and saves, updates or deletes it.
class MemberLocationScreen extends StatefulWidget {
  const MemberLocationScreen({super.key, required this.controller});

  final MemberLocationController controller;

  @override
  State<MemberLocationScreen> createState() => _MemberLocationScreenState();
}

class _MemberLocationScreenState extends State<MemberLocationScreen> {
  MemberLocationController get controller => widget.controller;

  /// Saving is possible only after the member agrees, every time.
  Future<void> _share() async {
    final agreed = await showJovxConfirm(
      context,
      title: JovxMemberLocationStrings.consentTitle,
      body: JovxMemberLocationStrings.consentBody,
      confirmText: JovxMemberLocationStrings.consentAccept,
      cancelText: JovxMemberLocationStrings.back,
    );
    if (!agreed || !mounted) return;
    try {
      await controller.shareCurrentPosition();
      if (mounted) showJovxSnack(context, JovxMemberLocationStrings.saved);
    } on JovxApiException catch (error) {
      if (mounted) showJovxSnack(context, _failureText(error, JovxMemberLocationStrings.saveFailed));
    } catch (error) {
      // Reading the position failed: permission, GPS or accuracy.
      if (mounted) showJovxLocationError(context, error);
    }
  }

  Future<void> _delete() async {
    final agreed = await showJovxConfirm(
      context,
      title: JovxMemberLocationStrings.deleteTitle,
      body: JovxMemberLocationStrings.deleteBody,
      confirmText: JovxMemberLocationStrings.deleteConfirm,
      cancelText: JovxMemberLocationStrings.back,
      icon: Icons.location_off_outlined,
      destructive: true,
    );
    if (!agreed || !mounted) return;
    try {
      await controller.deleteSaved();
    } on JovxApiException catch (error) {
      if (mounted) showJovxSnack(context, _failureText(error, JovxMemberLocationStrings.deleteFailed));
    }
  }

  String _failureText(JovxApiException error, String fallback) => switch (error.code) {
        'RATE_LIMITED' => JovxMemberLocationStrings.tooManyAttempts,
        'LOCATION_CAPTURE_BEFORE_WITHDRAWAL' => JovxMemberLocationStrings.waitAfterDelete,
        _ => fallback,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const JovxMemberBar(title: JovxMemberLocationStrings.title),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final place = controller.place;
          final working = controller.busy || (controller.loadFailed && controller.loading);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 220, child: place == null ? const _EmptyMap() : _PlaceMap(place)),
                    if (working) const LinearProgressIndicator(minHeight: 2),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const _LocationIcon(Icons.location_on_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _heading(),
                                  style: const TextStyle(
                                    color: JovxColors.evergreen,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  memberLocationSummary(controller),
                                  style: const TextStyle(color: JovxColors.gray, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: _actions(context, working),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _heading() {
    if (controller.loadFailed) return JovxMemberLocationStrings.title;
    if (controller.saved == null) return JovxMemberLocationStrings.noneTitle;
    final names = controller.place?.names.label ?? '';
    return names.isEmpty ? JovxMemberLocationStrings.savedTitle : names;
  }

  Widget _actions(BuildContext context, bool working) {
    final failed = controller.loadFailed;
    final main = FilledButton.icon(
      key: Key(failed ? 'member-location-retry' : 'member-location-save'),
      onPressed: working ? null : (failed ? controller.load : _share),
      icon: Icon(failed ? Icons.refresh : Icons.my_location),
      label: Text(
        failed
            ? JovxMemberLocationStrings.retry
            : controller.saved == null
                ? JovxMemberLocationStrings.save
                : JovxMemberLocationStrings.update,
      ),
    );
    // Consent can be withdrawn even when the saved state is unknown.
    if (controller.saved == null && !failed) return main;
    return Row(
      children: [
        Expanded(child: main),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('member-location-delete'),
            style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            onPressed: controller.busy ? null : _delete,
            icon: const Icon(Icons.delete_outline),
            label: const Text(JovxMemberLocationStrings.delete),
          ),
        ),
      ],
    );
  }
}

class _EmptyMap extends StatelessWidget {
  const _EmptyMap();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: JovxColors.mintSoft,
        child: Icon(Icons.map_outlined, size: 56, color: JovxColors.emerald),
      );
}

/// A still map with a pin on the saved position.
class _PlaceMap extends StatelessWidget {
  const _PlaceMap(this.place);

  final MemberPlace place;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(place.latitude, place.longitude);
    return Stack(
      children: [
        FlutterMap(
          // A new position builds a new map; the old camera would not move.
          key: ValueKey(place.savedAt),
          options: MapOptions(
            initialCenter: point,
            initialZoom: 15,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.jovx.app',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: point,
                  width: 48,
                  height: 48,
                  alignment: Alignment.topCenter,
                  child: const Icon(Icons.location_on, size: 46, color: JovxColors.evergreen),
                ),
              ],
            ),
          ],
        ),
        const Positioned(
          left: 8,
          bottom: 6,
          child: ColoredBox(
            color: Color(0xCCFFFFFF),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(JovxMemberLocationStrings.mapCredit, style: TextStyle(fontSize: 10)),
            ),
          ),
        ),
      ],
    );
  }
}

/// The rounded icon square used by the rows of the account screens.
class _LocationIcon extends StatelessWidget {
  const _LocationIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.sm),
        ),
        child: Icon(icon, color: JovxColors.emerald, size: 19),
      );
}

String _dateTime(DateTime value) {
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(value.day)}/${two(value.month)}/${value.year} ${two(value.hour)}:${two(value.minute)}';
}
