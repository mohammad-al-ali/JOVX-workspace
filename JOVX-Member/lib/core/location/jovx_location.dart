import '../widgets/jovx_snack.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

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
    throw const JovxLocationFailure(
      'خدمة GPS متوقفة. فعّل الموقع ثم أعد المحاولة.',
      locationSettings: true,
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied)
    permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.deniedForever)
    throw const JovxLocationFailure(
      'إذن الموقع مرفوض. افتح إعدادات التطبيق واسمح بالموقع.',
      appSettings: true,
    );
  if (permission != LocationPermission.always &&
      permission != LocationPermission.whileInUse)
    throw const JovxLocationFailure(
      'لم تسمح باستخدام الموقع. اسمح به من الإعدادات أو حاول مجدداً.',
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
    throw const JovxLocationFailure('لم يصل موقع صالح. أعد المحاولة.');
  if (DateTime.now().difference(p.timestamp).abs() > const Duration(minutes: 2))
    throw const JovxLocationFailure(
      'الموقع المستلم قديم. أعد المحاولة لتحديثه.',
    );
  if (!p.accuracy.isFinite || p.accuracy < 0 || p.accuracy > maximumAccuracy)
    throw const JovxLocationFailure(
      'دقة الموقع ضعيفة. فعّل الموقع الدقيق أو جرّب في مكان مفتوح.',
    );
  return p;
}

void showJovxLocationError(BuildContext context, Object error) {
  final failure = error is JovxLocationFailure
      ? error
      : JovxLocationFailure(
          error is TimeoutException
              ? 'لم تصل إشارة الموقع خلال المهلة. جرّب قرب نافذة أو في مكان مفتوح.'
              : 'تعذر تحديد الموقع. تحقق من GPS والاتصال ثم أعد المحاولة.',
        );
  showJovxSnack(
    context,
    failure.message,
    action: failure.appSettings || failure.locationSettings
        ? SnackBarAction(
            label: 'الإعدادات',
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
