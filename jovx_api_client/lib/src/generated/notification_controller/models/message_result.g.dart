// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_result.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MessageResult _$MessageResultFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['recipients']);
  return MessageResult(
    recipients: MessageResult._read_recipients(json['recipients']),
    additionalProperties:
        MessageResult._extras(json, 'additionalProperties') == null
        ? const {}
        : MessageResult._readExtras(
            MessageResult._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$MessageResultToJson(MessageResult instance) =>
    <String, dynamic>{
      'recipients': ?MessageResult._write_recipients(instance.recipients),
    };
