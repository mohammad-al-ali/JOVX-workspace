import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geocoding/geocoding.dart';

import '../../../core/storage/session_store.dart';
import '../domain/member_place.dart';

/// Area names from the phone's own geocoding service, which receives the
/// coordinates (the privacy policy says so).
final class DevicePlaceNameResolver implements PlaceNameResolver {
  const DevicePlaceNameResolver();

  @override
  Future<PlaceNames> resolve(double latitude, double longitude) async {
    final places =
        await Geocoding(locale: const Locale('ar')).placemarkFromCoordinates(latitude, longitude);
    if (places.isEmpty) return const PlaceNames();
    final first = places.first;
    String firstOf(List<String?> values) =>
        values.map((value) => value?.trim() ?? '').firstWhere((value) => value.isNotEmpty, orElse: () => '');
    return PlaceNames(
      governorate: firstOf([first.administrativeArea, first.subAdministrativeArea]),
      district: firstOf([first.subLocality, first.locality]),
    );
  }
}

/// [MemberPlaceStore] in the phone's secure storage. The record names its owner,
/// so another account never sees it.
final class SecureMemberPlaceStore implements MemberPlaceStore {
  SecureMemberPlaceStore({SessionStore? sessions}) : _sessions = sessions ?? SessionStore();

  static const _storage = FlutterSecureStorage();
  static const _key = 'jovx.member.place.v1';

  final SessionStore _sessions;

  @override
  Future<MemberPlace?> read() async {
    final owner = await _owner();
    final raw = await _storage.read(key: _key);
    if (owner == null || raw == null) return null;
    final data = jsonDecode(raw);
    if (data is! Map || data['owner'] != owner) return null;
    final latitude = data['latitude'];
    final longitude = data['longitude'];
    final savedAt = DateTime.tryParse('${data['savedAt']}');
    if (latitude is! num || longitude is! num || savedAt == null) return null;
    return MemberPlace(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
      names: PlaceNames(
        governorate: '${data['governorate'] ?? ''}',
        district: '${data['district'] ?? ''}',
      ),
      savedAt: savedAt.toLocal(),
    );
  }

  @override
  Future<void> write(MemberPlace place) async {
    final owner = await _owner();
    if (owner == null) return;
    await _storage.write(
      key: _key,
      value: jsonEncode({
        'owner': owner,
        'latitude': place.latitude,
        'longitude': place.longitude,
        'governorate': place.names.governorate,
        'district': place.names.district,
        'savedAt': place.savedAt.toUtc().toIso8601String(),
      }),
    );
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);

  Future<String?> _owner() async {
    await _sessions.readMember();
    return _sessions.memberIdentity;
  }
}
