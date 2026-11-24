// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SessionView _$SessionViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['subject', 'authorities']);
  return SessionView(
    subject: json['subject'] as String?,
    authorities: (json['authorities'] as List<dynamic>?)
        ?.map((e) => e as String)
        .toList(),
    additionalProperties:
        SessionView._extras(json, 'additionalProperties') == null
        ? const {}
        : SessionView._readExtras(
            SessionView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SessionViewToJson(SessionView instance) =>
    <String, dynamic>{
      'subject': ?instance.subject,
      'authorities': ?instance.authorities,
    };
