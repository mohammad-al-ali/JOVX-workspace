import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/design/jovx_colors.dart';
import '../../../../core/design/jovx_radius.dart';
import '../../../../core/localization/jovx_common_strings.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_error_state.dart';
import '../../domain/partner_directory.dart';
import '../../domain/partner_map.dart';
import '../partners_map_controller.dart';

/// Opens the partners map as a bottom sheet over [context].
///
/// [map] says which stores are on it (see [PartnersMapController]); the sheet
/// loads them when it opens and disposes [map] when it closes, so an answer
/// that comes after that is dropped. [onOpen] makes the picked store's card
/// offer «فتح الشريك»; without it (the partner page's own map) there is no
/// such button. [userLatitude] and [userLongitude] are the member's position,
/// taken only for this run of the app, when known.
Future<void> showPartnersMap(
  BuildContext context, {
  required PartnersMapController map,
  required String title,
  double? userLatitude,
  double? userLongitude,
  ValueChanged<DirectoryStore>? onOpen,
  TileLayer? tiles,
}) async {
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .78,
        child: PartnersMapSheet(
          map: map,
          title: title,
          userLatitude: userLatitude,
          userLongitude: userLongitude,
          tiles: tiles,
          onOpen: onOpen == null
              ? null
              : (store) {
                  Navigator.pop(sheetContext);
                  onOpen(store);
                },
        ),
      ),
    );
  } finally {
    map.dispose();
  }
}

/// The sheet's content: the stores of [map] as pins on an OpenStreetMap, with
/// the card of the picked one.
///
/// A pin is a map marker whose **tip** is the store's exact coordinate (the
/// marker is shifted so that the glyph's tip, not its box, sits on the point).
/// The picked pin is bigger and in the warm colour, and is drawn above the
/// others, so two stores near each other can be told apart; its card names the
/// store and its address.
class PartnersMapSheet extends StatefulWidget {
  /// The pin glyph's size, and the box (touch target) around it.
  static const pinSize = 44.0;
  static const pinPickedSize = 54.0;
  static const pinBox = 48.0;
  static const pinPickedBox = 58.0;

  /// The tip of the `location_on` glyph is 2 of its 24 grid units above the
  /// bottom of its box.
  static const pinTipRatio = 2 / 24;

  final PartnersMapController map;
  final String title;
  final double? userLatitude;
  final double? userLongitude;
  final ValueChanged<DirectoryStore>? onOpen;

  /// The tiles. OpenStreetMap unless a test brings its own.
  final TileLayer? tiles;

  /// Lets a test read the camera.
  final MapController? mapController;

  const PartnersMapSheet({
    super.key,
    required this.map,
    required this.title,
    this.userLatitude,
    this.userLongitude,
    this.onOpen,
    this.tiles,
    this.mapController,
  });

  /// Where a pin of [size] in a [box] is placed so that the glyph's tip sits
  /// on the coordinate.
  static Alignment pinAlignment(double size, double box) =>
      Marker.computePixelAlignment(
        width: box,
        height: box,
        left: box / 2,
        top: box - size * pinTipRatio,
      );

  @override
  State<PartnersMapSheet> createState() => _PartnersMapSheetState();
}

class _PartnersMapSheetState extends State<PartnersMapSheet> {
  @override
  void initState() {
    super.initState();
    if (widget.map.status == PartnersMapStatus.loading) widget.map.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: ListenableBuilder(
      listenable: widget.map,
      builder: (context, _) => switch (widget.map.status) {
        PartnersMapStatus.loading => const _MapLoading(),
        PartnersMapStatus.failed => Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: JovxErrorState(
              key: const Key('partners-map-failed'),
              title: JovxPartnersPageStrings.mapFailedTitle,
              message: JovxPartnersPageStrings.loadFailedMessage,
              retryLabel: JovxCommonStrings.retry,
              onRetry: widget.map.load,
            ),
          ),
        ),
        PartnersMapStatus.ready =>
          widget.map.located.isEmpty
              ? const _MapEmpty()
              : _MapBody(
                  map: widget.map,
                  userLatitude: widget.userLatitude,
                  userLongitude: widget.userLongitude,
                  onOpen: widget.onOpen,
                  tiles: widget.tiles,
                  mapController: widget.mapController,
                ),
      },
    ),
  );
}

class _MapLoading extends StatelessWidget {
  const _MapLoading();

  @override
  Widget build(BuildContext context) => const Center(
    key: Key('partners-map-loading'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text(JovxPartnersPageStrings.mapLoading),
      ],
    ),
  );
}

class _MapEmpty extends StatelessWidget {
  const _MapEmpty();

  @override
  Widget build(BuildContext context) => const Center(
    key: Key('partners-map-empty'),
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        JovxPartnersPageStrings.mapEmpty,
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _MapBody extends StatelessWidget {
  final PartnersMapController map;
  final double? userLatitude;
  final double? userLongitude;
  final ValueChanged<DirectoryStore>? onOpen;
  final TileLayer? tiles;
  final MapController? mapController;

  const _MapBody({
    required this.map,
    required this.userLatitude,
    required this.userLongitude,
    required this.onOpen,
    required this.tiles,
    required this.mapController,
  });

  static LatLng _point(DirectoryStore store) =>
      LatLng(store.latitude!, store.longitude!);

  MapOptions _options(List<DirectoryStore> located) {
    final camera = PartnerMapCamera.of([for (final s in located) _point(s)])!;
    return switch (camera) {
      PartnerMapCentre(:final point) => MapOptions(
        initialCenter: point,
        initialZoom: PartnerMapCamera.streetZoom,
        minZoom: PartnerMapCamera.minZoom,
        maxZoom: PartnerMapCamera.maxZoom,
        onTap: (_, _) => map.select(null),
      ),
      PartnerMapFit(:final points) => MapOptions(
        initialCameraFit: CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(PartnerMapCamera.fitPadding),
          maxZoom: PartnerMapCamera.fitMaxZoom,
        ),
        minZoom: PartnerMapCamera.minZoom,
        maxZoom: PartnerMapCamera.maxZoom,
        onTap: (_, _) => map.select(null),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final located = map.located;
    final selected = map.selected;
    // The picked pin last: it is drawn above the others.
    final ordered = [
      for (final store in located)
        if (store.id != selected?.id) store,
      ?(selected != null && selected.hasLocation ? selected : null),
    ];
    final user = userLatitude != null && userLongitude != null
        ? LatLng(userLatitude!, userLongitude!)
        : null;
    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: _options(located),
          children: [
            tiles ??
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.jovx.app',
                ),
            MarkerLayer(
              markers: [
                if (user != null)
                  Marker(
                    point: user,
                    width: 44,
                    height: 44,
                    child: Semantics(
                      label: JovxPartnersPageStrings.mapYourLocation,
                      child: const Icon(
                        Icons.my_location_rounded,
                        color: JovxColors.info,
                        size: 34,
                      ),
                    ),
                  ),
                for (final store in ordered)
                  _marker(store, store.id == selected?.id),
              ],
            ),
          ],
        ),
        PositionedDirectional(
          start: 5,
          bottom: 5,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xCCFFFFFF)),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text(
                JovxPartnersPageStrings.mapAttribution,
                style: TextStyle(fontSize: 9),
              ),
            ),
          ),
        ),
        if (map.truncated)
          PositionedDirectional(
            start: 8,
            end: 8,
            top: 8,
            child: Material(
              key: const Key('partners-map-truncated'),
              color: JovxColors.warningSoft,
              borderRadius: BorderRadius.circular(JovxRadii.sm),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  JovxPartnersPageStrings.mapTruncated(map.stores.length),
                  style: const TextStyle(fontSize: 12, color: JovxColors.ink),
                ),
              ),
            ),
          ),
        if (selected != null)
          PositionedDirectional(
            start: 10,
            end: 10,
            bottom: 28,
            child: _StoreCard(
              store: selected,
              onOpen: onOpen == null ? null : () => onOpen!(selected),
            ),
          ),
      ],
    );
  }

  Marker _marker(DirectoryStore store, bool picked) {
    final size = picked
        ? PartnersMapSheet.pinPickedSize
        : PartnersMapSheet.pinSize;
    final box = picked
        ? PartnersMapSheet.pinPickedBox
        : PartnersMapSheet.pinBox;
    return Marker(
      key: ValueKey('partners-map-pin-${store.id}'),
      point: _point(store),
      width: box,
      height: box,
      alignment: PartnersMapSheet.pinAlignment(size, box),
      child: Semantics(
        button: true,
        selected: picked,
        label: store.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => map.select(store.id),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Icon(
              Icons.location_on,
              size: size,
              color: picked ? JovxColors.warmAccent : JovxColors.evergreen,
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  final DirectoryStore store;
  final VoidCallback? onOpen;

  const _StoreCard({required this.store, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final place = store.placeLabel;
    return Material(
      key: const Key('partners-map-card'),
      color: JovxColors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    store.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (place.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      place,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: JovxColors.gray,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onOpen != null) ...[
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('partners-map-open'),
                onPressed: onOpen,
                child: const Text(JovxPartnersPageStrings.mapOpenPartner),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
