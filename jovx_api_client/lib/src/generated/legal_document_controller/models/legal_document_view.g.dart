// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legal_document_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LegalDocumentView _$LegalDocumentViewFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const [
      'key',
      'locale',
      'title',
      'body',
      'version',
      'updatedAt',
    ],
    disallowNullValues: const [
      'key',
      'locale',
      'title',
      'body',
      'version',
      'updatedAt',
    ],
  );
  return LegalDocumentView(
    key: json['key'] as String,
    locale: json['locale'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    version: LegalDocumentView._read_version(json['version']),
    updatedAt: LegalDocumentView._read_updatedAt(json['updatedAt']),
    additionalProperties:
        LegalDocumentView._extras(json, 'additionalProperties') == null
        ? const {}
        : LegalDocumentView._readExtras(
            LegalDocumentView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$LegalDocumentViewToJson(LegalDocumentView instance) =>
    <String, dynamic>{
      'key': instance.key,
      'locale': instance.locale,
      'title': instance.title,
      'body': instance.body,
      'version': ?LegalDocumentView._write_version(instance.version),
      'updatedAt': ?LegalDocumentView._write_updatedAt(instance.updatedAt),
    };
