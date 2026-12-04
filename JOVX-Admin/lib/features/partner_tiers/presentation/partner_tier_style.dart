import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/partner_tiers.dart';

/// Colours of each tier on the tier screens.
extension PartnerTierStyle on PartnerTierLevel {
  Color get ink => switch (this) {
    PartnerTierLevel.gold => const Color(0xFF8A5A0B),
    PartnerTierLevel.silver => const Color(0xFF455A64),
    PartnerTierLevel.bronze => const Color(0xFF7A3F17),
    PartnerTierLevel.regular => AdminPalette.muted,
  };

  Color get soft => switch (this) {
    PartnerTierLevel.gold => AdminPalette.goldSoft,
    PartnerTierLevel.silver => const Color(0xFFECEFF1),
    PartnerTierLevel.bronze => const Color(0xFFF6E3D6),
    PartnerTierLevel.regular => AdminPalette.softGray,
  };
}

/// The date only, at midnight, so day counts are whole days.
DateTime tierDay(DateTime value) => DateTime(value.year, value.month, value.day);

/// "Ends in N days" in Arabic, counted from [today].
String tierEndsText(DateTime expiresOn, DateTime today) {
  final days = tierDay(expiresOn).difference(tierDay(today)).inDays;
  return switch (days) {
    < 0 => 'انتهت',
    0 => 'تنتهي اليوم',
    1 => 'تنتهي غدًا',
    2 => 'تنتهي بعد يومين',
    <= 10 => 'تنتهي بعد $days أيام',
    _ => 'تنتهي بعد $days يومًا',
  };
}

String tierStoresText(int count) => switch (count) {
  <= 0 => 'بلا فروع',
  1 => 'فرع واحد',
  2 => 'فرعان',
  <= 10 => '$count فروع',
  _ => '$count فرعًا',
};

/// YYYY-MM-DD, always left to right.
String tierDateText(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
