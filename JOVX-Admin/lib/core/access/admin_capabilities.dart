enum AdminCapability {
  storeOperations,
  groceryOperations,
  supportOperations,
  membersRead,
  membersWrite,
  cardsRead,
  cardsWrite,
  activationCodes,
  membershipReview,
  partners,
  storeCatalog,
  groceryManagement,
  points,
  dailyRewards,
  rewards,
  notifications,
  ads,
  adsRuntimeManagement,
  adsPaymentManagement,
  transactions,
  audit,
  accountDeletions,
}

/// Single UI capability reference for the Admin application.
///
/// This class intentionally does not decide who may authenticate. The login
/// allow-list remains owned by `AdminIdentity` and the server. These grants only
/// decide which already-existing Admin destinations are visible and reachable.
class AdminCapabilities {
  final String role;
  final Set<AdminCapability> _grants;

  const AdminCapabilities._(this.role, this._grants);

  factory AdminCapabilities.forRole(String role) {
    final normalized = role.trim().toLowerCase();
    return AdminCapabilities._(
      normalized,
      _grantsByRole[normalized] ?? const <AdminCapability>{},
    );
  }

  /// Owner decision 2026-12-14: grocery and the four reward programs (daily
  /// rewards, draws, and, in the routing and hubs, watch-and-earn and partner
  /// gifts) are hidden from the app until the owner decides; no Spring module
  /// exists for them. Remove a capability here to show its entries again.
  static const Set<AdminCapability> hiddenCapabilities = {
    AdminCapability.groceryOperations,
    AdminCapability.groceryManagement,
    AdminCapability.dailyRewards,
    AdminCapability.rewards,
  };

  bool allows(AdminCapability capability) =>
      !hiddenCapabilities.contains(capability) && _grants.contains(capability);

  bool allowsAny(Iterable<AdminCapability> capabilities) =>
      capabilities.any(allows);

  bool get hasOperations => allowsAny(const {
        AdminCapability.storeOperations,
        AdminCapability.groceryOperations,
        AdminCapability.supportOperations,
      });

  bool get hasMemberTools => allowsAny(const {
        AdminCapability.membersRead,
        AdminCapability.cardsRead,
        AdminCapability.activationCodes,
        AdminCapability.membershipReview,
      });

  bool get hasCommerceTools => allowsAny(const {
        AdminCapability.partners,
        AdminCapability.storeCatalog,
        AdminCapability.groceryManagement,
      });

  bool get hasProgramTools => allowsAny(const {
        AdminCapability.points,
        AdminCapability.dailyRewards,
        AdminCapability.rewards,
        AdminCapability.notifications,
        AdminCapability.ads,
      });

  bool get hasOversightTools => allowsAny(const {
        AdminCapability.transactions,
        AdminCapability.audit,
        AdminCapability.accountDeletions,
      });

  static const Map<String, Set<AdminCapability>> _grantsByRole = {
    'super_admin': {
      AdminCapability.storeOperations,
      AdminCapability.groceryOperations,
      AdminCapability.supportOperations,
      AdminCapability.membersRead,
      AdminCapability.membersWrite,
      AdminCapability.cardsRead,
      AdminCapability.cardsWrite,
      AdminCapability.activationCodes,
      AdminCapability.membershipReview,
      AdminCapability.partners,
      AdminCapability.storeCatalog,
      AdminCapability.groceryManagement,
      AdminCapability.points,
      AdminCapability.dailyRewards,
      AdminCapability.rewards,
      AdminCapability.notifications,
      AdminCapability.ads,
      AdminCapability.adsRuntimeManagement,
      AdminCapability.adsPaymentManagement,
      AdminCapability.transactions,
      AdminCapability.audit,
      AdminCapability.accountDeletions,
    },
    'admin': {
      AdminCapability.storeOperations,
      AdminCapability.groceryOperations,
      AdminCapability.supportOperations,
      AdminCapability.membersRead,
      AdminCapability.membersWrite,
      AdminCapability.cardsRead,
      AdminCapability.cardsWrite,
      AdminCapability.activationCodes,
      AdminCapability.membershipReview,
      AdminCapability.partners,
      AdminCapability.storeCatalog,
      AdminCapability.groceryManagement,
      AdminCapability.points,
      AdminCapability.dailyRewards,
      AdminCapability.rewards,
      AdminCapability.notifications,
      AdminCapability.ads,
      AdminCapability.adsRuntimeManagement,
      AdminCapability.adsPaymentManagement,
      AdminCapability.transactions,
      AdminCapability.audit,
      AdminCapability.accountDeletions,
    },
    'support': {
      AdminCapability.supportOperations,
      AdminCapability.membersRead,
      AdminCapability.cardsRead,
      AdminCapability.transactions,
      AdminCapability.accountDeletions,
    },

    // Dormant UI roles are preserved for compatibility with existing sessions.
    // They are not added to the authentication allow-list by this change.
    'partner_ops': {
      AdminCapability.storeOperations,
      AdminCapability.partners,
      AdminCapability.storeCatalog,
      AdminCapability.ads,
      AdminCapability.transactions,
    },
    'finance': {
      AdminCapability.storeOperations,
      AdminCapability.points,
      AdminCapability.transactions,
    },
    'membership_ops': {
      AdminCapability.supportOperations,
      AdminCapability.membersRead,
      AdminCapability.membersWrite,
      AdminCapability.cardsRead,
      AdminCapability.cardsWrite,
      AdminCapability.activationCodes,
      AdminCapability.membershipReview,
    },
  };
}
