import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/app/jovx_controller.dart';
import '../../../../core/design/jovx_colors.dart';
import '../../../../core/localization/jovx_partners_page_strings.dart';
import '../../../../core/widgets/jovx_snack.dart';
import '../../../catalog/data/catalog_repository.dart';
import '../jovx_partner_card.dart';

/// The partners shown, on an OpenStreetMap sheet; a pin opens the partner.
Future<void> showPartnersMap(
  BuildContext context, {
  required JovxController controller,
  required List<PartnerSummary> partners,
  required ValueChanged<PartnerSummary> onOpen,
}) async {
  final points = <_PartnerMapPoint>[];
  for (final partner in partners) {
    for (final branch in partner.branches) {
      if (branch.latitude != null && branch.longitude != null) {
        points.add(
          _PartnerMapPoint(
            partner,
            branch,
            LatLng(branch.latitude!, branch.longitude!),
          ),
        );
      }
    }
  }

  if (points.isEmpty) {
    showJovxSnack(context, JovxPartnersPageStrings.mapEmpty);
    return;
  }

  final mapPoints = points.map((e) => e.point).toList();
  if (controller.userLatitude != null && controller.userLongitude != null) {
    mapPoints.add(LatLng(controller.userLatitude!, controller.userLongitude!));
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: .78,
      child: Scaffold(
        appBar: AppBar(title: const Text(JovxPartnersPageStrings.mapTitle)),
        body: FlutterMap(
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: LatLngBounds.fromPoints(mapPoints),
              padding: const EdgeInsets.all(52),
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.jovx.app',
            ),
            MarkerLayer(
              markers: [
                ...points.map(
                  (item) => Marker(
                    point: item.point,
                    width: 56,
                    height: 56,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(sheetContext);
                        onOpen(item.partner);
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: JovxColors.evergreen,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${partnerCardPercent(item.partner.discount)}%',
                            style: const TextStyle(
                              color: JovxColors.warmAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (controller.userLatitude != null &&
                    controller.userLongitude != null)
                  Marker(
                    point: LatLng(
                      controller.userLatitude!,
                      controller.userLongitude!,
                    ),
                    width: 44,
                    height: 44,
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: JovxColors.info,
                      size: 34,
                    ),
                  ),
              ],
            ),
            const Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: Color(0xCCFFFFFF)),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 9),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PartnerMapPoint {
  final PartnerSummary partner;
  final PartnerBranch branch;
  final LatLng point;

  const _PartnerMapPoint(this.partner, this.branch, this.point);
}
