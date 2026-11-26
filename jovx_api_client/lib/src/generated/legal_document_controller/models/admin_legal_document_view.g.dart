// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_legal_document_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminLegalDocumentView _$AdminLegalDocumentViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    requiredKeys: const [
      'key',
      'locale',
      'title',
      'body',
      'version',
      'updatedAt',
      'publishedBy',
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
  return AdminLegalDocumentView(
    key: json['key'] as String,
    locale: json['locale'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    version: AdminLegalDocumentView._read_version(json['version']),
    updatedAt: AdminLegalDocumentView._read_updatedAt(json['updatedAt']),
    publishedBy: json['publishedBy'] as String?,
    additionalProperties:
        AdminLegalDocumentView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminLegalDocumentView._readExtras(
            AdminLegalDocumentView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminLegalDocumentViewToJson(
  AdminLegalDocumentView instance,
) => <String, dynamic>{
  'key': instance.key,
  'locale': instance.locale,
  'title': instance.title,
  'body': instance.body,
  'version': ?AdminLegalDocumentView._write_version(instance.version),
  'updatedAt': ?AdminLegalDocumentView._write_updatedAt(instance.updatedAt),
  'publishedBy': instance.publishedBy,
};
