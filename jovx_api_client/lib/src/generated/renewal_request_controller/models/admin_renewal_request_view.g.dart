// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_renewal_request_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminRenewalRequestView _$AdminRenewalRequestViewFromJson(
  Map<String, dynamic> json,
) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'id',
      'status',
      'memberId',
      'memberNumber',
      'memberName',
      'memberPhone',
      'planName',
      'priceAmount',
      'currency',
      'durationMonths',
      'previousExpiresAt',
      'requestedAt',
      'paymentMethod',
    ],
  );
  return AdminRenewalRequestView(
    id: json['id'] as String?,
    status: AdminRenewalRequestView._read_status(json['status']),
    memberId: json['memberId'] as String?,
    memberNumber: json['memberNumber'] as String?,
    memberName: json['memberName'] as String?,
    memberPhone: json['memberPhone'] as String?,
    planName: json['planName'] as String?,
    priceAmount: AdminRenewalRequestView._read_priceAmount(json['priceAmount']),
    currency: json['currency'] as String?,
    durationMonths: AdminRenewalRequestView._read_durationMonths(
      json['durationMonths'],
    ),
    previousExpiresAt: AdminRenewalRequestView._read_previousExpiresAt(
      json['previousExpiresAt'],
    ),
    previewExpiresAt: AdminRenewalRequestView._read_previewExpiresAt(
      json['previewExpiresAt'],
    ),
    requestedAt: AdminRenewalRequestView._read_requestedAt(json['requestedAt']),
    reviewedAt: AdminRenewalRequestView._read_reviewedAt(json['reviewedAt']),
    reviewedByName: json['reviewedByName'] as String?,
    reviewNote: json['reviewNote'] as String?,
    newExpiresAt: AdminRenewalRequestView._read_newExpiresAt(
      json['newExpiresAt'],
    ),
    paymentMethod: AdminRenewalRequestView._read_paymentMethod(
      json['paymentMethod'],
    ),
    paidAmount: AdminRenewalRequestView._read_paidAmount(json['paidAmount']),
    additionalProperties:
        AdminRenewalRequestView._extras(json, 'additionalProperties') == null
        ? const {}
        : AdminRenewalRequestView._readExtras(
            AdminRenewalRequestView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AdminRenewalRequestViewToJson(
  AdminRenewalRequestView instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'status': ?AdminRenewalRequestView._write_status(instance.status),
  'memberId': ?instance.memberId,
  'memberNumber': ?instance.memberNumber,
  'memberName': ?instance.memberName,
  'memberPhone': ?instance.memberPhone,
  'planName': ?instance.planName,
  'priceAmount': ?AdminRenewalRequestView._write_priceAmount(
    instance.priceAmount,
  ),
  'currency': ?instance.currency,
  'durationMonths': ?AdminRenewalRequestView._write_durationMonths(
    instance.durationMonths,
  ),
  'previousExpiresAt': ?AdminRenewalRequestView._write_previousExpiresAt(
    instance.previousExpiresAt,
  ),
  'previewExpiresAt': ?AdminRenewalRequestView._write_previewExpiresAt(
    instance.previewExpiresAt,
  ),
  'requestedAt': ?AdminRenewalRequestView._write_requestedAt(
    instance.requestedAt,
  ),
  'reviewedAt': ?AdminRenewalRequestView._write_reviewedAt(instance.reviewedAt),
  'reviewedByName': ?instance.reviewedByName,
  'reviewNote': ?instance.reviewNote,
  'newExpiresAt': ?AdminRenewalRequestView._write_newExpiresAt(
    instance.newExpiresAt,
  ),
  'paymentMethod': ?AdminRenewalRequestView._write_paymentMethod(
    instance.paymentMethod,
  ),
  'paidAmount': ?AdminRenewalRequestView._write_paidAmount(instance.paidAmount),
};
