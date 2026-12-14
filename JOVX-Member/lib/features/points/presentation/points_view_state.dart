import '../domain/points_models.dart';

/// One interpretation of the live response for the hero and details.
class PointsViewState {
  final PointsSnapshot data;
  final bool fresh;

  const PointsViewState(this.data, {this.fresh = true});

  bool get known => fresh && data.economy.statusKnown;
  bool get storeEarning => known && data.economy.enabled && data.economy.storePurchaseEnabled;
  bool get partnerEarning => known && data.economy.enabled && data.economy.partnerPurchaseEnabled;

  String get earningLabel {
    if (!known) return 'تعذر التحقق من حالة كسب النقاط';
    if (storeEarning && partnerEarning) return 'نقاط مشتريات المتجر والشركاء تعمل';
    if (storeEarning) return 'نقاط مشتريات المتجر تعمل';
    if (partnerEarning) return 'نقاط مشتريات الشركاء تعمل';
    return 'نقاط المشتريات متوقفة مؤقتًا';
  }
}
