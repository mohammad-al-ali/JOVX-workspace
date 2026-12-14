import '../access/admin_capabilities.dart';

enum AdminRootSection { dashboard, members, commerce, rewards, more }

enum AdminDestinationId {
  dashboard,
  operationsHub,
  membersHub,
  commerceHub,
  moreHub,
  storeOrders,
  groceryToday,
  groceryProducts,
  groceryInventory,
  groceryManagement,
  supportAll,
  supportWaiting,
  supportWaitingMember,
  supportClosed,
  members,
  cards,
  activationCodes,
  membershipReview,
  membershipRenewals,
  partners,
  storeProducts,
  storeReview,
  storeInventory,
  points,
  dailyRewards,
  rewards,
  notifications,
  ads,
  transactions,
  audit,
  accountDeletions,
}

typedef AdminDestinationOpener = Future<void> Function(AdminRouteIntent intent);

class AdminRouteIntent {
  final AdminDestinationId destination;
  final String entityId;
  final Map<String, dynamic> payload;

  const AdminRouteIntent(
    this.destination, {
    this.entityId = '',
    this.payload = const {},
  });

  /// True for entries hidden by the owner decision of 2026-12-14 (see
  /// `AdminCapabilities.hiddenCapabilities`), including the watch-and-earn
  /// videos, which share the `ads` destination with the Spring sponsored ads.
  bool get isHidden =>
      AdminDestinationRegistry.isHidden(destination) ||
      (destination == AdminDestinationId.ads &&
          payload['rewarded_only'] == true);

  /// Retired trip notifications must not revive removed Admin workflows.
  /// Grocery tokens are not retired payloads; they are hidden separately.
  static bool isRetiredDeliveryPayload(Map<String, dynamic> source) {
    final destination = _text(
      source['destination_id'] ?? source['destination'],
    );
    final action = _text(source['action_type'] ?? source['action']);
    final token = destination.isNotEmpty ? destination : action;
    if (token.startsWith('grocery')) return false;
    final kind = _text(source['kind']);
    return token == 'delivery' ||
        token.startsWith('delivery_') ||
        token.startsWith('courier_') ||
        kind.startsWith('admin_delivery_') ||
        kind.startsWith('delivery_');
  }

  factory AdminRouteIntent.fromLegacyAction(
    String action, {
    Map<String, dynamic> payload = const {},
  }) {
    return AdminRouteIntent.fromPayload({'action_type': action, ...payload});
  }

  /// Converts both the new destination contract and all previously shipped
  /// notification action strings into one typed navigation intent.
  factory AdminRouteIntent.fromPayload(Map<String, dynamic> source) {
    final data = Map<String, dynamic>.unmodifiable(source);
    if (isRetiredDeliveryPayload(source)) {
      return AdminRouteIntent(AdminDestinationId.dashboard, payload: data);
    }
    final intent = _fromToken(source, data);
    // A deep link to a hidden section lands on the dashboard, without an error.
    return intent.isHidden
        ? AdminRouteIntent(AdminDestinationId.dashboard, payload: data)
        : intent;
  }

  static AdminRouteIntent _fromToken(
    Map<String, dynamic> source,
    Map<String, dynamic> data,
  ) {
    final explicit = _text(source['destination_id'] ?? source['destination']);
    final action = _text(source['action_type'] ?? source['action']);
    final token = explicit.isNotEmpty ? explicit : action;
    final entityId = _valueText(
      source['entity_id'] ??
          source['ticket_id'] ??
          source['job_id'] ??
          source['order_id'] ??
          source['action_value'] ??
          source['id'],
    );

    final direct = _wireDestinations[token];
    if (direct != null) {
      return AdminRouteIntent(direct, entityId: entityId, payload: data);
    }

    final filter = _text(source['filter'] ?? source['status']);
    final tab = _text(source['tab'] ?? source['initial_tab']);
    final tabIndex = int.tryParse(tab);

    final destination = switch (token) {
      '' || 'home' || 'overview' => AdminDestinationId.dashboard,
      'operation' || 'operations' || 'ops' => AdminDestinationId.operationsHub,
      'member_hub' => AdminDestinationId.membersHub,
      'commerce' || 'partners_hub' => AdminDestinationId.commerceHub,
      'more' => AdminDestinationId.moreHub,
      'store_orders' => AdminDestinationId.storeOrders,
      'grocery_orders' => AdminDestinationId.groceryToday,
      'grocery_admin' => _groceryDestination(tab, tabIndex),
      'grocery' => _groceryDestination(tab, tabIndex),
      'support' => switch (filter) {
        'waiting_support' => AdminDestinationId.supportWaiting,
        'waiting_member' => AdminDestinationId.supportWaitingMember,
        'closed' => AdminDestinationId.supportClosed,
        _ => AdminDestinationId.supportAll,
      },
      'member_list' => AdminDestinationId.members,
      'card_inventory' => AdminDestinationId.cards,
      'membership_review' => AdminDestinationId.membershipReview,
      'activation_codes' => AdminDestinationId.activationCodes,
      'partner_list' => AdminDestinationId.partners,
      'store' || 'catalog' => _storeDestination(tab, tabIndex),
      _ => AdminDestinationId.dashboard,
    };

    return AdminRouteIntent(destination, entityId: entityId, payload: data);
  }

  static AdminDestinationId _groceryDestination(String tab, int? tabIndex) {
    if (tab == 'settings' || tab == 'management') {
      return AdminDestinationId.groceryManagement;
    }
    if (tab == 'inventory' || tabIndex == 2) {
      return AdminDestinationId.groceryInventory;
    }
    if (tab == 'products' || tabIndex == 1) {
      return AdminDestinationId.groceryProducts;
    }
    return AdminDestinationId.groceryProducts;
  }

  static AdminDestinationId _storeDestination(String tab, int? tabIndex) {
    if (tab == 'inventory' || tabIndex == 2) {
      return AdminDestinationId.storeInventory;
    }
    if (tab == 'review' || tabIndex == 1) {
      return AdminDestinationId.storeReview;
    }
    return AdminDestinationId.storeProducts;
  }

  static String _text(Object? value) =>
      (value ?? '').toString().trim().toLowerCase();

  static String _valueText(Object? value) => (value ?? '').toString().trim();

  static const Map<String, AdminDestinationId> _wireDestinations = {
    'dashboard': AdminDestinationId.dashboard,
    'operations_hub': AdminDestinationId.operationsHub,
    'members_hub': AdminDestinationId.membersHub,
    'commerce_hub': AdminDestinationId.commerceHub,
    'more_hub': AdminDestinationId.moreHub,
    'store_orders': AdminDestinationId.storeOrders,
    'grocery_today': AdminDestinationId.groceryToday,
    'grocery_products': AdminDestinationId.groceryProducts,
    'grocery_inventory': AdminDestinationId.groceryInventory,
    'grocery_management': AdminDestinationId.groceryManagement,
    'support_all': AdminDestinationId.supportAll,
    'support_waiting': AdminDestinationId.supportWaiting,
    'support_waiting_member': AdminDestinationId.supportWaitingMember,
    'support_closed': AdminDestinationId.supportClosed,
    'members': AdminDestinationId.members,
    'cards': AdminDestinationId.cards,
    'activation_codes': AdminDestinationId.activationCodes,
    'membership_review': AdminDestinationId.membershipReview,
    'membership_renewals': AdminDestinationId.membershipRenewals,
    'partners': AdminDestinationId.partners,
    'store_products': AdminDestinationId.storeProducts,
    'store_review': AdminDestinationId.storeReview,
    'store_inventory': AdminDestinationId.storeInventory,
    'points': AdminDestinationId.points,
    'daily_rewards': AdminDestinationId.dailyRewards,
    'rewards': AdminDestinationId.rewards,
    'notifications': AdminDestinationId.notifications,
    'ads': AdminDestinationId.ads,
    'transactions': AdminDestinationId.transactions,
    'audit': AdminDestinationId.audit,
    'account_deletions': AdminDestinationId.accountDeletions,
  };
}

class AdminDestinationRegistry {
  const AdminDestinationRegistry._();

  static String wireIdOf(AdminDestinationId destination) {
    return destination.name
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (match) => '${match.group(1)}_${match.group(2)}',
        )
        .toLowerCase();
  }

  static AdminRootSection rootOf(AdminDestinationId destination) {
    return switch (destination) {
      AdminDestinationId.dashboard => AdminRootSection.dashboard,
      AdminDestinationId.operationsHub ||
      AdminDestinationId.storeOrders ||
      AdminDestinationId.groceryToday ||
      AdminDestinationId.supportAll ||
      AdminDestinationId.supportWaiting ||
      AdminDestinationId.supportWaitingMember => AdminRootSection.dashboard,
      AdminDestinationId.supportClosed => AdminRootSection.more,
      AdminDestinationId.membersHub ||
      AdminDestinationId.members ||
      AdminDestinationId.cards ||
      AdminDestinationId.activationCodes ||
      AdminDestinationId.membershipReview ||
      AdminDestinationId.membershipRenewals => AdminRootSection.members,
      AdminDestinationId.commerceHub ||
      AdminDestinationId.partners ||
      AdminDestinationId.groceryProducts ||
      AdminDestinationId.groceryInventory ||
      AdminDestinationId.groceryManagement ||
      AdminDestinationId.storeProducts ||
      AdminDestinationId.storeReview ||
      AdminDestinationId.storeInventory => AdminRootSection.commerce,
      AdminDestinationId.points ||
      AdminDestinationId.dailyRewards ||
      AdminDestinationId.rewards ||
      AdminDestinationId.notifications ||
      AdminDestinationId.ads => AdminRootSection.rewards,
      AdminDestinationId.moreHub ||
      AdminDestinationId.transactions ||
      AdminDestinationId.audit ||
      AdminDestinationId.accountDeletions => AdminRootSection.more,
    };
  }

  static bool isRoot(AdminDestinationId destination) => switch (destination) {
    AdminDestinationId.dashboard ||
    AdminDestinationId.operationsHub ||
    AdminDestinationId.membersHub ||
    AdminDestinationId.commerceHub ||
    AdminDestinationId.moreHub => true,
    _ => false,
  };

  /// Destinations whose required capability is hidden for every role.
  static bool isHidden(AdminDestinationId destination) =>
      AdminCapabilities.hiddenCapabilities.contains(
        requiredCapability(destination),
      );

  static bool canOpen(
    AdminDestinationId destination,
    AdminCapabilities capabilities,
  ) {
    if (isHidden(destination)) return false;
    return switch (destination) {
      AdminDestinationId.dashboard || AdminDestinationId.moreHub => true,
      AdminDestinationId.operationsHub => capabilities.hasOperations,
      AdminDestinationId.membersHub => capabilities.hasMemberTools,
      AdminDestinationId.commerceHub => capabilities.hasCommerceTools,
      _ => capabilities.allows(requiredCapability(destination)!),
    };
  }

  static AdminCapability? requiredCapability(AdminDestinationId destination) {
    return switch (destination) {
      AdminDestinationId.dashboard ||
      AdminDestinationId.operationsHub ||
      AdminDestinationId.membersHub ||
      AdminDestinationId.commerceHub ||
      AdminDestinationId.moreHub => null,
      AdminDestinationId.storeOrders => AdminCapability.storeOperations,
      AdminDestinationId.groceryToday => AdminCapability.groceryOperations,
      AdminDestinationId.groceryProducts ||
      AdminDestinationId.groceryInventory ||
      AdminDestinationId.groceryManagement => AdminCapability.groceryManagement,
      AdminDestinationId.supportAll ||
      AdminDestinationId.supportWaiting ||
      AdminDestinationId.supportWaitingMember ||
      AdminDestinationId.supportClosed => AdminCapability.supportOperations,
      AdminDestinationId.members => AdminCapability.membersRead,
      AdminDestinationId.cards => AdminCapability.cardsRead,
      AdminDestinationId.activationCodes => AdminCapability.activationCodes,
      AdminDestinationId.membershipReview ||
      AdminDestinationId.membershipRenewals => AdminCapability.membershipReview,
      AdminDestinationId.partners => AdminCapability.partners,
      AdminDestinationId.storeProducts ||
      AdminDestinationId.storeReview ||
      AdminDestinationId.storeInventory => AdminCapability.storeCatalog,
      AdminDestinationId.points => AdminCapability.points,
      AdminDestinationId.dailyRewards => AdminCapability.dailyRewards,
      AdminDestinationId.rewards => AdminCapability.rewards,
      AdminDestinationId.notifications => AdminCapability.notifications,
      AdminDestinationId.ads => AdminCapability.ads,
      AdminDestinationId.transactions => AdminCapability.transactions,
      AdminDestinationId.audit => AdminCapability.audit,
      AdminDestinationId.accountDeletions => AdminCapability.accountDeletions,
    };
  }

  static String titleOf(AdminDestinationId destination) {
    return switch (destination) {
      AdminDestinationId.dashboard => 'الرئيسية',
      AdminDestinationId.operationsHub => 'العمليات',
      AdminDestinationId.membersHub => 'الأعضاء',
      AdminDestinationId.commerceHub => 'الشركاء والمتجر',
      AdminDestinationId.moreHub => 'السجلات',
      AdminDestinationId.storeOrders => 'طلبات المتجر',
      AdminDestinationId.groceryToday => 'دكان الحارة · اليوم',
      AdminDestinationId.groceryProducts => 'دكان الحارة · المنتجات',
      AdminDestinationId.groceryInventory => 'دكان الحارة · المخزون',
      AdminDestinationId.groceryManagement => 'إعدادات دكان الحارة',
      AdminDestinationId.supportAll => 'خدمة العملاء',
      AdminDestinationId.supportWaiting => 'بانتظار الدعم',
      AdminDestinationId.supportWaitingMember => 'بانتظار العضو',
      AdminDestinationId.supportClosed => 'رسائل الدعم المغلقة',
      AdminDestinationId.members => 'الأعضاء',
      AdminDestinationId.cards => 'البطاقات',
      AdminDestinationId.activationCodes => 'أكواد التفعيل',
      AdminDestinationId.membershipReview => 'طلبات العضوية',
      AdminDestinationId.membershipRenewals => 'طلبات التجديد',
      AdminDestinationId.partners => 'الشركاء',
      AdminDestinationId.storeProducts => 'كتالوج المتجر',
      AdminDestinationId.storeReview => 'مراجعة منتجات المتجر',
      AdminDestinationId.storeInventory => 'مخزون المتجر',
      AdminDestinationId.points => 'النقاط والمهمات',
      AdminDestinationId.dailyRewards => 'امسح واربح',
      AdminDestinationId.rewards => 'السحوبات والجوائز',
      AdminDestinationId.notifications => 'الإشعارات',
      AdminDestinationId.ads => 'الإعلانات',
      AdminDestinationId.transactions => 'كل العمليات',
      AdminDestinationId.audit => 'سجل التدقيق',
      AdminDestinationId.accountDeletions => 'طلبات حذف الحساب',
    };
  }
}
