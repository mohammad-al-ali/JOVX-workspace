import '../domain/points_report.dart';

/// Arabic texts of the points report (Admin has no localization layer).
abstract final class PointsReportStrings {
  static const title = 'تقرير النقاط';
  static const tabNow = 'النقاط الآن';
  static const tabPeriod = 'حسب الفترة';
  static const refresh = 'تحديث';

  static const total = 'إجمالي النقاط في النظام';
  static const points = 'نقطة';
  static const partnersSide = 'عند الشركاء';
  static const membersSide = 'عند الأعضاء';
  static const all = 'الكل';
  static const partners = 'الشركاء';
  static const members = 'الأعضاء';
  static const partner = 'شريك';
  static const member = 'عضو';
  static const holders = 'أصحاب النقاط';
  static const empty = 'لا يوجد أحد ضمن هذا التصنيف.';

  static const bought = 'اشترى الشركاء';
  static const granted = 'مُنحت للأعضاء';
  static const refunded = 'استُرجعت';
  static const boughtShort = 'اشترى';
  static const grantedShort = 'منح';
  static const refundedShort = 'استرجع';
  static const changePeriod = 'تغيير الفترة';
  static const noMovement = 'لا توجد حركة نقاط في هذه الفترة.';

  static String bucket(PointsBucket bucket) => switch (bucket) {
    PointsBucket.active => 'نشطة',
    PointsBucket.frozen => 'مجمدة',
  };

  static String bucketNote(PointsBucket bucket) => switch (bucket) {
    PointsBucket.active => 'يمكن استخدامها الآن.',
    PointsBucket.frozen =>
      'لا يمكن استخدامها الآن: شريك موقوف، أو عضو انتهت عضويته أو أُوقف، أو طلب استرجاع ينتظر قرارك، أو منتج حجزه عضو ولم يستلمه بعد. لا تُحذف.',
  };

  static String state(PointsHolderState state) => switch (state) {
    PointsHolderState.active => 'فعّال',
    PointsHolderState.partnerStopped => 'الشريك موقوف',
    PointsHolderState.membershipEnded => 'العضوية منتهية',
    PointsHolderState.memberStopped => 'البطاقة أو الحساب موقوف',
    PointsHolderState.unknown => 'غير معروف',
  };

  static String failure(PointsReportFailure reason) => switch (reason) {
    PointsReportFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PointsReportFailure.forbidden => 'ليست لديك صلاحية عرض تقرير النقاط.',
    PointsReportFailure.invalidPeriod => 'الفترة غير صالحة. اختر فترة لا تزيد على خمس سنوات.',
    PointsReportFailure.network => 'تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.',
    PointsReportFailure.unknown => 'تعذر تحميل التقرير. حاول مجددًا.',
  };

  /// 25000 → 25,000.
  static String number(int value) {
    final digits = value.abs().toString();
    final out = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
      out.write(digits[i]);
    }
    return out.toString();
  }

  static String date(DateTime day) =>
      '${day.year}/${day.month.toString().padLeft(2, '0')}/${day.day.toString().padLeft(2, '0')}';
}
