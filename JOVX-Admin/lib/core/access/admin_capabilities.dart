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

  /// Points store products, reservations and the log (`rewards.manage`).
  pointsStoreManage,

  /// Points store hand-over scan (`rewards.handover`).
  pointsStoreHandover,
}

/// Single UI capability reference for the Admin application.
///
/// This class intentionally does not decide who may authenticate. The login
/// allow-list remains owned by `AdminIdentity` and the server. These grants only
/// decide which already-existing Admin destinations are visible and reachable.
class AdminCapabilities {
  final String role;
  final Set<AdminCapability> _grants;

  const AdminCapabilities._(
    this.role,
    this._grants, {
    this.pointsStoreAuthoritiesUnknown = false,
  });

  /// An `admin` whose session authorities could not be read: the points store
  /// capabilities are off (nothing is offered that may be refused) and the
  /// tab offers a retry instead.
  final bool pointsStoreAuthoritiesUnknown;

  /// The server's permission keys behind the points store capabilities.
  static const pointsStoreManageAuthority = 'rewards.manage';
  static const pointsStoreHandoverAuthority = 'rewards.handover';

  /// [authorities] are the server's authorities of the session (`GET
  /// /session`). They decide the points store capabilities of an `admin`;
  /// null means they could not be read, so an `admin` has neither capability
  /// until they are read again (owner decision 2026-12-20). A `super_admin`
  /// always has both.
  factory AdminCapabilities.forRole(String role, {Set<String>? authorities}) {
    final normalized = role.trim().toLowerCase();
    final grants = {
      ...(_grantsByRole[normalized] ?? const <AdminCapability>{}),
    };
    if (normalized == 'admin') {
      grants
        ..remove(AdminCapability.pointsStoreManage)
        ..remove(AdminCapability.pointsStoreHandover);
      if (authorities?.contains(pointsStoreManageAuthority) ?? false) {
        grants.add(AdminCapability.pointsStoreManage);
      }
      if (authorities?.contains(pointsStoreHandoverAuthority) ?? false) {
        grants.add(AdminCapability.pointsStoreHandover);
      }
    }
    return AdminCapabilities._(
      normalized,
      grants,
      pointsStoreAuthoritiesUnknown:
          normalized == 'admin' && authorities == null,
    );
  }

  bool allows(AdminCapability capability) => _grants.contains(capability);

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
        AdminCapability.pointsStoreManage,
        AdminCapability.pointsStoreHandover,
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

  bool get hasAdvancedTools => allowsAny(const {
        AdminCapability.points,
        AdminCapability.dailyRewards,
        AdminCapability.rewards,
        AdminCapability.notifications,
        AdminCapability.ads,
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
      AdminCapability.pointsStoreManage,
      AdminCapability.pointsStoreHandover,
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
      AdminCapability.pointsStoreManage,
      AdminCapability.pointsStoreHandover,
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
