import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/sponsored_ads_admin.dart';

const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

/// "30 ديسمبر" in the device's time zone.
String adDayText(DateTime moment) {
  final local = moment.toLocal();
  return '${local.day} ${_months[local.month - 1]}';
}

String adPlacesText(List<AdPlace> places) =>
    places.isEmpty ? 'بلا مكان' : places.map((p) => p.label).join('، ');

String adWhenText(AdCampaign campaign, DateTime now) =>
    switch (campaign.phaseAt(now)) {
      AdPhase.scheduled => 'تبدأ ${adDayText(campaign.startsAt)}',
      AdPhase.ended || AdPhase.archived => 'انتهت ${adDayText(campaign.endsAt)}',
      _ => 'حتى ${adDayText(campaign.endsAt)}',
    };

String adStatsText(AdStats stats) =>
    '${stats.views} ظهور · ${stats.clicks} ضغطة';

({Color background, Color ink}) adPhaseColors(AdPhase phase) => switch (phase) {
  AdPhase.running => (background: AdPalette.runningSoft, ink: AdminPalette.success),
  AdPhase.scheduled => (background: AdPalette.scheduledSoft, ink: AdPalette.scheduled),
  AdPhase.noImage => (background: AdminPalette.goldSoft, ink: AdminPalette.warning),
  _ => (background: AdminPalette.softGray, ink: AdminPalette.muted),
};

abstract final class AdPalette {
  static const runningSoft = Color(0xFFE3F4EC);
  static const scheduledSoft = Color(0xFFE6F1FB);
  static const scheduled = Color(0xFF185FA5);
}

String adFailureText(AdAdminFailure failure) => switch (failure) {
  AdAdminFailure.invalidTitle => 'العنوان مطلوب، سطر واحد حتى 80 حرفاً.',
  AdAdminFailure.invalidSubtitle => 'السطر الثاني حتى 160 حرفاً.',
  AdAdminFailure.invalidDestination => 'اختر ما يفتحه الإعلان.',
  AdAdminFailure.destinationNotFound => 'الشريك أو المنتج المختار لم يعد موجوداً.',
  AdAdminFailure.partnerTerminated => 'شراكة هذا الشريك منتهية.',
  AdAdminFailure.invalidPlacement => 'اختر مكاناً واحداً على الأقل.',
  AdAdminFailure.invalidWindow => 'تاريخ النهاية يجب أن يكون بعد البداية، والبداية خلال سنة.',
  AdAdminFailure.windowEnded => 'تاريخ النهاية مضى.',
  AdAdminFailure.windowTooLong => 'المدة سنة على الأكثر.',
  AdAdminFailure.archived => 'هذه الحملة مؤرشفة ولا تتغير.',
  AdAdminFailure.notFound => 'لم تعد هذه الحملة موجودة.',
  AdAdminFailure.imageTooLarge => 'الصورة أكبر من 2 ميغا. اختر صورة أصغر أو اقصّها من جديد.',
  AdAdminFailure.imageType => 'الصورة يجب أن تكون JPG أو PNG. اختر ملفاً بهذا النوع.',
  AdAdminFailure.imageUnreadable => 'تعذرت قراءة الصورة، قد تكون تالفة. اختر صورة أخرى.',
  AdAdminFailure.imageBusy => 'يجري رفع صورة أخرى الآن. انتظر قليلاً ثم اضغط حفظ.',
  AdAdminFailure.imageStorage => 'تخزين الصور غير متاح الآن. حاول بعد قليل.',
  AdAdminFailure.forbidden => 'ليست لديك صلاحية إدارة الإعلانات.',
  AdAdminFailure.network => 'لا يوجد اتصال بالخادم.',
  AdAdminFailure.unknown => 'حدث خطأ. حاول مرة أخرى.',
};

class AdPhasePill extends StatelessWidget {
  final AdPhase phase;
  const AdPhasePill(this.phase, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = adPhaseColors(phase);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(phase.label, style: TextStyle(color: colors.ink, fontSize: 11)),
    );
  }
}

/// The campaign picture, or a plain tile while it has none.
class AdThumbnail extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  const AdThumbnail(this.url, {super.key, this.width = 64, this.height = 40});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: SizedBox(
      width: width,
      height: height,
      child: url.isEmpty
          ? const ColoredBox(
              color: AdminPalette.softGray,
              child: Icon(Icons.image_outlined, color: AdminPalette.muted, size: 18),
            )
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AdminPalette.mint,
                child: Icon(Icons.broken_image_outlined, color: AdminPalette.forest, size: 18),
              ),
            ),
    ),
  );
}
