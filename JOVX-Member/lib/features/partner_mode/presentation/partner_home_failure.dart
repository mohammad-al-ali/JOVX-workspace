import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;

/// Why one part of a partner page could not be read.
enum PartnerHomeFailure { signedOut, forbidden, network, other }

PartnerHomeFailure partnerHomeFailureOf(Object error) {
  if (error is! JovxApiException) return PartnerHomeFailure.other;
  if (error.code == 'AUTH_REQUIRED' || error.status == 401) return PartnerHomeFailure.signedOut;
  if (error.status == 403) return PartnerHomeFailure.forbidden;
  if (error.code == 'NETWORK_ERROR') return PartnerHomeFailure.network;
  return PartnerHomeFailure.other;
}

String partnerFailureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerHomeStrings.loadFailed,
};

/// One independently loaded part of a partner page.
@immutable
final class PartnerSection<T> {
  const PartnerSection.loading([this.value]) : failure = null, loading = true;
  const PartnerSection.ready(this.value) : failure = null, loading = false;
  const PartnerSection.failed(this.failure, [this.value]) : loading = false;

  final bool loading;
  final T? value;
  final PartnerHomeFailure? failure;

  bool get hasValue => value != null;
  bool get failed => failure != null;
}
