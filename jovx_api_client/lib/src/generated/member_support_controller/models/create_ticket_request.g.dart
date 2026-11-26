// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'create_ticket_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CreateTicketRequest _$CreateTicketRequestFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    requiredKeys: const ['requestId', 'subject', 'body'],
    disallowNullValues: const ['requestId', 'subject', 'body'],
  );
  return CreateTicketRequest(
    requestId: json['requestId'] as String,
    subject: json['subject'] as String,
    body: json['body'] as String,
    additionalProperties:
        CreateTicketRequest._extras(json, 'additionalProperties') == null
        ? const {}
        : CreateTicketRequest._readExtras(
            CreateTicketRequest._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$CreateTicketRequestToJson(
  CreateTicketRequest instance,
) => <String, dynamic>{
  'requestId': instance.requestId,
  'subject': instance.subject,
  'body': instance.body,
};
