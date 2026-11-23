import '../domain/points_models.dart';

/// One interpretation of the live response for the hero, details and rewards.
class PointsViewState {
  final PointsSnapshot data;
  final bool fresh;

  const PointsViewState(this.data, {this.fresh = true});

  bool get known => fresh && data.economy.statusKnown;
  bool get storeEarning => known && data.economy.enabled && data.economy.storePurchaseEnabled;
  bool get partnerEarning => known && data.economy.enabled && data.economy.partnerPurchaseEnabled;
  bool get programRedemption => known && data.economy.enabled && data.economy.redemptionEnabled;

  String get earningLabel {
    if (!known) return 'تعذر التحقق من حالة كسب النقاط';
    if (storeEarning && partnerEarning) return 'نقاط مشتريات المتجر والشركاء تعمل';
    if (storeEarning) return 'نقاط مشتريات المتجر تعمل';
    if (partnerEarning) return 'نقاط مشتريات الشركاء تعمل';
    return 'نقاط المشتريات متوقفة مؤقتًا';
  }

  String? get redemptionBlock {
    if (!known) return 'حدّث الصفحة للتحقق من إتاحة الاستبدال';
    if (!programRedemption) return 'الاستبدال متوقف مؤقتًا';
    if (data.membershipKind == 'family') return 'الاستبدال لصاحب العضوية الأساسية فقط';
    if (!data.membershipActive || data.walletStatus == 'frozen') {
      return 'جدّد عضويتك لاستخدام النقاط';
    }
    if (!data.redemptionEnabled) return 'الاستبدال غير متاح لهذه العضوية';
    return null;
  }

  String get redemptionLabel => redemptionBlock ?? 'الاستبدال متاح';

  String? rewardBlock(PointsReward reward, {bool busy = false}) {
    if (redemptionBlock != null) return redemptionBlock;
    if (reward.stockQty <= 0) return 'نفدت المكافأة حاليًا';
    if (reward.pointsPrice <= 0) return 'المكافأة غير متاحة حاليًا';
    if (data.availableBalance < reward.pointsPrice) return 'رصيدك غير كافٍ للاستبدال';
    if (busy) return 'جارٍ تنفيذ طلب الاستبدال';
    return null;
  }
}
