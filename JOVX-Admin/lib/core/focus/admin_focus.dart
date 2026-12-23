import 'package:flutter/material.dart';
import '../access/admin_feature_visibility.dart';
import '../navigation/admin_destination.dart';
import '../theme/admin_tokens.dart';

enum AdminFocus {
  grocery('grocery', 'DH1', 'دكان الحارة'),
  pointsStore('points_store', 'MN2', 'متجر النقاط'),
  commerce('commerce', 'SH3', 'المتجر العام والشركاء'),
  membershipSupport('membership_support', 'SC4', 'العضوية وخدمة العملاء'),
  administratorOne('administrator_one', 'JOVX1', 'الإدارة الأولى'),
  administratorTwo('administrator_two', 'JOVX2', 'الإدارة الثانية');

  const AdminFocus(this.wire, this.username, this.label);
  final String wire, username, label;
  bool get isFullAdministrator => this == administratorOne || this == administratorTwo;

  /// The welcome banner names the account's section, so it goes while that
  /// section is hidden.
  bool get showsBanner => this != grocery || AdminFeatureVisibility.grocery;

  static AdminFocus? parse(String value) =>
      values.where((v) => v.wire == value).firstOrNull;
  bool highlightsRoot(AdminRootSection root) =>
      isFullAdministrator || root == AdminRootSection.dashboard ||
      (this == membershipSupport
          ? root == AdminRootSection.members
          : root == AdminRootSection.commerce);
  bool highlightsCommerce(int index) => switch (this) {
    administratorOne || administratorTwo => true,
    grocery => index == 2,
    pointsStore => index == 1 || index == 6,
    commerce => index == 0 || index == 3,
    membershipSupport => false,
  };
  Map<String, dynamic> get routePayload => switch (this) {
    pointsStore => const {'store_section': 'points', 'rewarded_only': true},
    commerce => const {'store_section': 'general'},
    _ => const {},
  };
  Map<AdminDestinationId, String> get actions => switch (this) {
    administratorOne || administratorTwo => {
      AdminDestinationId.members: 'الأعضاء',
      AdminDestinationId.cards: 'البطاقات',
      AdminDestinationId.partners: 'الشركاء',
      AdminDestinationId.storeProducts: 'المنتجات',
      AdminDestinationId.groceryManagement: 'دكان الحارة',
      AdminDestinationId.points: 'النقاط',
      AdminDestinationId.dailyRewards: 'امسح واربح',
      AdminDestinationId.ads: 'شاهد واربح',
      AdminDestinationId.rewards: 'السحوبات',
    },
    grocery => {
      AdminDestinationId.groceryToday: 'طلبات الدكان',
      AdminDestinationId.groceryManagement: 'منتجات الدكان',
    },
    pointsStore => {
      AdminDestinationId.storeOrders: 'طلبات النقاط',
      AdminDestinationId.storeProducts: 'منتجات النقاط',
      AdminDestinationId.storeInventory: 'مخزون النقاط',
      AdminDestinationId.points: 'إعدادات النقاط',
      AdminDestinationId.dailyRewards: 'امسح واربح',
      AdminDestinationId.ads: 'شاهد واربح',
      AdminDestinationId.rewards: 'السحوبات والجوائز',
    },
    commerce => {
      AdminDestinationId.storeOrders: 'طلبات المتجر العام',
      AdminDestinationId.storeProducts: 'منتجات المتجر العام',
      AdminDestinationId.storeReview: 'مراجعة منتجات الشركاء',
      AdminDestinationId.storeInventory: 'المخزون',
      AdminDestinationId.partners: 'الشركاء',
    },
    membershipSupport => {
      AdminDestinationId.members: 'الأعضاء',
      AdminDestinationId.cards: 'البطاقات',
      AdminDestinationId.supportWaiting: 'خدمة العملاء',
    },
  };
}

class AdminFocusScope extends InheritedWidget {
  const AdminFocusScope({super.key, required this.focus, required super.child});
  final AdminFocus? focus;
  static AdminFocus? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AdminFocusScope>()?.focus;
  @override
  bool updateShouldNotify(AdminFocusScope oldWidget) =>
      oldWidget.focus != focus;
}

/// Static emphasis avoids motion and keeps the original identity palette.
class AdminFocusGlow extends StatelessWidget {
  const AdminFocusGlow({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;
  @override
  Widget build(BuildContext context) => !enabled
      ? child
      : DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AdminPalette.gold.withValues(alpha: .25),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: child,
        );
}

/// Presentation only: no effect on capabilities, reward values or actions.
class AdminRewardsFocus extends StatelessWidget {
  const AdminRewardsFocus({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (AdminFocusScope.of(context) != AdminFocus.pointsStore) return child;
    final theme = Theme.of(context);
    final side = BorderSide(color: AdminPalette.gold.withValues(alpha: .55));
    return Theme(
      data: theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: (theme.filledButtonTheme.style ?? const ButtonStyle()).copyWith(
            side: WidgetStateProperty.resolveWith((states) =>
                states.contains(WidgetState.disabled) ? null : side),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: (theme.outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
            side: WidgetStateProperty.resolveWith((states) =>
                states.contains(WidgetState.disabled) ? null : side),
          ),
        ),
        cardTheme: theme.cardTheme.copyWith(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: side),
        ),
      ),
      child: child,
    );
  }
}
