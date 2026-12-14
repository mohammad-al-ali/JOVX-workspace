import 'package:latlong2/latlong.dart';

import 'partner_directory.dart';

/// Where the partners map looks when it opens.
sealed class PartnerMapCamera {
  const PartnerMapCamera();

  /// Street level: about the block around one store.
  static const streetZoom = 16.0;

  /// The farthest the member can zoom out or in.
  static const minZoom = 3.0;
  static const maxZoom = 18.0;

  /// Two stores very close together never zoom the fit beyond this.
  static const fitMaxZoom = 17.0;

  /// Room kept round the outer pins when the camera fits several.
  static const fitPadding = 52.0;

  /// Two points closer than this (in degrees, about 10 cm) are one place.
  static const _same = 1e-6;

  /// The camera for [points], the places of the pins:
  /// one place (or all the same) is centred at [streetZoom]; several are fitted
  /// to their bounds. No points, no camera.
  ///
  /// The member's own position never moves the camera: a member far from the
  /// stores would otherwise shrink every pin onto the others.
  static PartnerMapCamera? of(List<LatLng> points) {
    if (points.isEmpty) return null;
    final first = points.first;
    final allSame = points.every(
      (point) =>
          (point.latitude - first.latitude).abs() < _same &&
          (point.longitude - first.longitude).abs() < _same,
    );
    return allSame ? PartnerMapCentre(first) : PartnerMapFit(points);
  }
}

/// One place: the camera is centred on it at [PartnerMapCamera.streetZoom].
class PartnerMapCentre extends PartnerMapCamera {
  final LatLng point;
  const PartnerMapCentre(this.point);
}

/// Several places: the camera shows all of them with padding.
class PartnerMapFit extends PartnerMapCamera {
  final List<LatLng> points;
  const PartnerMapFit(this.points);
}

/// What the all-stores read brought.
class DirectoryStoresResult {
  final List<DirectoryStore> stores;

  /// The read stopped at [maxPages] while the server still had stores.
  final bool truncated;

  const DirectoryStoresResult(this.stores, {this.truncated = false});
}

/// Most stores the server sends in one page.
const mapStoresPageSize = 50;

/// Most pages one all-stores read asks for: 20 pages of 50, a thousand stores.
const mapStoresMaxPages = 20;

/// Every store the server lists for [filters], page by page, for the map.
///
/// It asks in the server's default order whatever sort the page has (the map
/// needs the stores, not an order), with the same [latitude] and [longitude]
/// as the list so each store keeps its distance. It stops at the end of the
/// list, at an empty page, or after [maxPages] pages ([DirectoryStoresResult.truncated]).
/// A page that fails fails the whole read: a map with some stores missing
/// without saying so would be wrong. [cancelled] is asked before each page and
/// after the last: once it says yes nothing more is asked and the result is
/// whatever came so far.
Future<DirectoryStoresResult> loadAllDirectoryStores(
  PartnerDirectoryRepository repository, {
  required DirectoryFilters filters,
  double? latitude,
  double? longitude,
  int maxPages = mapStoresMaxPages,
  bool Function()? cancelled,
}) async {
  final wanted = filters.copyWith(sort: DirectorySort.recommended);
  final stores = <DirectoryStore>[];
  final seen = <String>{};
  var received = 0;
  var pages = 0;
  var total = 0;
  var empty = false;
  while (pages < maxPages) {
    if (cancelled?.call() ?? false) return DirectoryStoresResult(stores);
    final page = await repository.stores(
      latitude: latitude,
      longitude: longitude,
      offset: received,
      limit: mapStoresPageSize,
      filters: wanted,
    );
    pages++;
    total = page.total;
    received += page.items.length;
    for (final store in page.items) {
      if (seen.add(store.id)) stores.add(store);
    }
    if (page.items.isEmpty) {
      empty = true;
      break;
    }
    if (received >= total) break;
  }
  return DirectoryStoresResult(stores, truncated: !empty && received < total);
}
