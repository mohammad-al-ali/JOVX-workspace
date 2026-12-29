import '../widgets/jovx_snack.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../localization/jovx_l10n.dart';

bool validCoordinates(double? lat, double? lng) =>
    lat != null &&
    lng != null &&
    lat.isFinite &&
    lng.isFinite &&
    lat >= -90 &&
    lat <= 90 &&
    lng >= -180 &&
    lng <= 180;

class JovxLocationFailure implements Exception {
  final String message;
  final bool appSettings, locationSettings;
  const JovxLocationFailure(
    this.message, {
    this.appSettings = false,
    this.locationSettings = false,
  });
}

Future<Position> locateJovx({double maximumAccuracy = 1000}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw JovxLocationFailure(
      jovxL10n.locationServiceOff,
      locationSettings: true,
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied)
    permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.deniedForever)
    throw JovxLocationFailure(
      jovxL10n.locationPermissionBlocked,
      appSettings: true,
    );
  if (permission != LocationPermission.always &&
      permission != LocationPermission.whileInUse)
    throw JovxLocationFailure(
      jovxL10n.locationPermissionDenied,
      appSettings: true,
    );
  Position p;
  try {
    p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  } on TimeoutException {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) rethrow;
    p = await Geolocator.getCurrentPosition(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        forceLocationManager: true,
        timeLimit: const Duration(seconds: 15),
      ),
    );
  }
  if (!validCoordinates(p.latitude, p.longitude))
    throw JovxLocationFailure(jovxL10n.locationInvalidFix);
  if (DateTime.now().difference(p.timestamp).abs() > const Duration(minutes: 2))
    throw JovxLocationFailure(
      jovxL10n.locationStaleFix,
    );
  if (!p.accuracy.isFinite || p.accuracy < 0 || p.accuracy > maximumAccuracy)
    throw JovxLocationFailure(
      jovxL10n.locationLowAccuracy,
    );
  return p;
}

void showJovxLocationError(BuildContext context, Object error) {
  final failure = error is JovxLocationFailure
      ? error
      : JovxLocationFailure(
          error is TimeoutException
              ? jovxL10n.locationTimeout
              : jovxL10n.locationFailed,
        );
  showJovxSnack(
    context,
    failure.message,
    action: failure.appSettings || failure.locationSettings
        ? SnackBarAction(
            label: jovxL10n.commonSettings,
            onPressed: () {
              if (failure.appSettings) {
                Geolocator.openAppSettings();
              } else {
                Geolocator.openLocationSettings();
              }
            },
          )
        : null,
  );
}
