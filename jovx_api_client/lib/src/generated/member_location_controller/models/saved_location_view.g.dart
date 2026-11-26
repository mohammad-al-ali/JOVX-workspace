// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_location_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SavedLocationView _$SavedLocationViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['accuracyMeters', 'capturedAt', 'savedAt'],
    disallowNullValues: const ['accuracyMeters', 'capturedAt', 'savedAt'],
  );
  return SavedLocationView(
    accuracyMeters: SavedLocationView._read_accuracyMeters(
      json['accuracyMeters'],
    ),
    capturedAt: SavedLocationView._read_capturedAt(json['capturedAt']),
    savedAt: SavedLocationView._read_savedAt(json['savedAt']),
    additionalProperties:
        SavedLocationView._extras(json, 'additionalProperties') == null
        ? const {}
        : SavedLocationView._readExtras(
            SavedLocationView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SavedLocationViewToJson(SavedLocationView instance) =>
    <String, dynamic>{
      'accuracyMeters': ?SavedLocationView._write_accuracyMeters(
        instance.accuracyMeters,
      ),
      'capturedAt': ?SavedLocationView._write_capturedAt(instance.capturedAt),
      'savedAt': ?SavedLocationView._write_savedAt(instance.savedAt),
    };
