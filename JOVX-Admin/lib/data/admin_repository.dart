import 'dart:convert';
import 'dart:io';
import '../core/focus/admin_focus.dart';

import '../core/network/admin_api.dart';
import '../core/storage/admin_session_store.dart';
import '../core/utils/admin_utils.dart';

class AdminIdentity {
  final String role;
  final String userId;
  final String username;
  final AdminFocus? focus;

  const AdminIdentity({
    required this.role,
    required this.userId,
    this.username = '',
    this.focus,
  });

  factory AdminIdentity.fromOverview(Map<String, dynamic> data) {
    final admin = mapOf(data['admin']);
    return AdminIdentity(
      role: s(admin['role']),
      userId: s(admin['user_id']),
      username: s(admin['login_username']),
      focus: AdminFocus.parse(s(admin['focus_area'])),
    );
  }

  factory AdminIdentity.fromLogin(Map<String, dynamic> data) {
    final admin = mapOf(data['admin']);
    final identity = AdminIdentity(
      role: s(admin['role']),
      userId: s(admin['user_id']),
      username: s(admin['login_username']),
      focus: AdminFocus.parse(s(admin['focus_area'])),
    );
    if (!identity.isAllowed) {
      throw const AdminApiException('ADMIN_IDENTITY_INVALID');
    }
    return identity;
  }

  bool get isAllowed =>
      userId.isNotEmpty &&
      const {'super_admin', 'admin', 'support'}.contains(role);

  bool matches(AdminIdentity other) =>
      userId == other.userId && role == other.role;
}

class AdminLoginResult {
  final AdminIdentity identity;
  final Map<String, dynamic> overview;

  const AdminLoginResult({required this.identity, required this.overview});
}

class AdminRepository {
  Future<Map<String,dynamic>> partnerGifts({String? month, String? partnerId}) => api.function('admin-daily-rewards', method:'GET', query:{'module':'partner_gifts',if(month != null) 'month':month, if(partnerId != null) 'partner_id':partnerId});
  Future<Map<String,dynamic>> updatePartnerGift(Map<String,dynamic> body) => api.function('admin-daily-rewards', method:'POST', body:{...body,'action':'partner_gifts','gift_action':body['action']});

  final AdminApi api;
  final AdminSessionStore sessions;

  factory AdminRepository({AdminApi? api, AdminSessionStore? sessions}) {
    final store = sessions ?? api?.sessions ?? AdminSessionStore();
    return AdminRepository._(api ?? AdminApi(sessions: store), store);
  }

  AdminRepository._(this.api, this.sessions);

  Future<AdminLoginResult?> bootstrap() async {
    final existing = await sessions.read();
    if (existing == null) return null;
    try {
      final overview = await loadSection('overview');
      final identity = AdminIdentity.fromOverview(overview);
      if (!identity.isAllowed) throw const AdminApiException('ADMIN_ACCESS_DENIED', status: 403);
      return AdminLoginResult(
        identity: identity,
        overview: overview,
      );
    } on AdminApiException catch (error) {
      if (isDefinitiveSessionFailure(error)) {
        await sessions.clearIfCurrent(existing);
        return null;
      }
      rethrow;
    }
  }

  Future<AdminLoginResult> login({
    required String identifier,
    required String pin,
  }) async {
    final data = await api.function(
      'internal-admin-login',
      method: 'POST',
      auth: false,
      body: {'identifier': identifier.trim(), 'pin': pin.trim()},
    );
    final loginIdentity = AdminIdentity.fromLogin(data);
    final rawSession = mapOf(data['session']);
    final session = AdminSession.fromJson(rawSession);
    if (!session.isValid)
      throw const AdminApiException('LOGIN_SESSION_INVALID');

    // The session is needed for admin-console verification, but every failure
    // after this point clears it so a partially verified Admin login never persists.
    await sessions.write(session);
    try {
      final overview = await loadSection('overview');
      final verifiedIdentity = AdminIdentity.fromOverview(overview);
      if (!verifiedIdentity.isAllowed ||
          !loginIdentity.matches(verifiedIdentity)) {
        throw const AdminApiException('ADMIN_IDENTITY_MISMATCH', status: 403);
      }
      return AdminLoginResult(identity: verifiedIdentity, overview: overview);
    } catch (_) {
      await sessions.clearIfCurrent(session);
      rethrow;
    }
  }

  // Shared Admin push registration is hosted by this legacy endpoint.
  // Keep it for grocery, support, membership, and store notifications.
  Future<void> registerPushDevice(
    String token, {
    String platform = 'android',
    String? deviceId,
    String? appVersion,
    String locale = 'ar',
    String? timezone,
  }) async {
    await api.function(
      'admin-delivery-ops',
      method: 'POST',
      body: {
        'action': 'register_push_device',
        'token': token,
        'platform': platform,
        'device_id': deviceId,
        'app_version': appVersion,
        'locale': locale,
        'timezone': timezone,
        'notifications_enabled': true,
      },
    );
  }

  Future<void> unregisterPushDevice(String token) async {
    await api.function(
      'admin-delivery-ops',
      method: 'POST',
      body: {'action': 'unregister_push_device', 'token': token},
    );
  }

  Future<void> logout() => sessions.clear();

  Future<Map<String, dynamic>> loadSection(
    String section, {
    String query = '',
  }) {
    return api.function(
      'admin-console',
      query: {
        'section': section,
        if (query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> manage(
    String action,
    Map<String, dynamic> data,
  ) {
    return api.function(
      'admin-manage',
      method: 'POST',
      body: {'action': action, ...data},
    );
  }

  Future<Map<String, dynamic>> members([String query = '']) =>
      loadSection('members', query: query);
  Future<Map<String, dynamic>> searchMembers({
    String query = '',
    String status = 'all',
    int offset = 0,
  }) => api.function(
    'admin-member-details',
    query: {
      'action': 'search',
      'q': query.trim(),
      'status': status,
      'offset': '$offset',
    },
  );
  Future<Map<String, dynamic>> inviteFamilyMember(
    String membershipId, {
    required String name,
    required String phone,
    required String relation,
  }) => api.function(
    'admin-member-details',
    method: 'POST',
    body: {
      'action': 'invite_family',
      'membership_id': membershipId,
      'name': name,
      'phone': phone,
      'relation': relation,
    },
  );
  Future<Map<String, dynamic>> memberRenewals(
    String membershipId, {
    String status = 'pending',
    int offset = 0,
  }) => api.function(
    'admin-member-details',
    query: {
      'action': 'renewals',
      'membership_id': membershipId,
      'status': status,
      'offset': '$offset',
    },
  );
  Future<Map<String, dynamic>> memberDetails(String membershipId) => api
      .function('admin-member-details', query: {'membership_id': membershipId});

  Future<void> membershipStatus(String id, String status) async {
    await manage('membership_status', {'membership_id': id, 'status': status});
  }

  Future<Map<String, dynamic>> activationCodes() =>
      loadSection('activation_codes');
  Future<Map<String, dynamic>> createActivationCode({
    String phone = '',
    int hours = 168,
    String note = '',
  }) {
    return api.function(
      'admin-create-activation-code',
      method: 'POST',
      body: {
        'plan_code': 'platinum',
        'phone': phone.trim().isEmpty ? null : phone.trim(),
        'expires_hours': hours,
        'note': note.trim().isEmpty ? null : note.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> partners({
    String q = '',
    String status = '',
    String category = '',
    String city = '',
    String sort = 'newest',
    int page = 1,
    int pageSize = 25,
  }) => api.function(
    'admin-partners',
    query: {
      'compact': '1',
      if (q.trim().isNotEmpty) 'q': q.trim(),
      if (status.trim().isNotEmpty) 'status': status.trim(),
      if (category.trim().isNotEmpty) 'category': category.trim(),
      if (city.trim().isNotEmpty) 'city': city.trim(),
      'sort': sort,
      'page': page.toString(),
      'page_size': pageSize.toString(),
    },
  );

  Future<Map<String, dynamic>> partnerDetails(String partnerId) =>
      api.function('admin-partners', query: {'partner_id': partnerId});
  Future<Map<String, dynamic>> createPartner({
    required String name,
    required String category,
    required double discount,
    required String phone,
    required String temporaryPin,
    String branch = '',
    String city = '',
    String address = '',
  }) => api.function(
    'admin-create-partner-with-pin',
    method: 'POST',
    body: {
      'name': name,
      'category': category,
      'discount_percent': discount,
      'phone': phone.trim(),
      'temporary_pin': temporaryPin.trim(),
      'branch_name': branch,
      'city': city,
      'address': address,
    },
  );
  Future<Map<String, dynamic>> updatePartner(
    String id, {
    String? status,
    double? discount,
    String? name,
    String? category,
    String? description,
    String? phone,
    String? whatsapp,
    String? instagramUrl,
    String? facebookUrl,
    String? websiteUrl,
    String? benefitType,
    String? benefitDescription,
    Map<String, dynamic>? openingHours,
    bool? featured,
    int? sortOrder,
  }) => api.function(
    'admin-partners',
    method: 'POST',
    body: {
      'action': 'update_partner',
      'partner_id': id,
      'status': ?status,
      'discount_percent': ?discount,
      'name': ?name,
      'category': ?category,
      'description': ?description,
      'phone': ?phone,
      'whatsapp': ?whatsapp,
      'instagram_url': ?instagramUrl,
      'facebook_url': ?facebookUrl,
      'website_url': ?websiteUrl,
      'benefit_type': ?benefitType,
      'benefit_description': ?benefitDescription,
      'opening_hours': ?openingHours,
      'featured': ?featured,
      'sort_order': ?sortOrder,
    },
  );

  Future<Map<String, dynamic>> createBranch(
    String partnerId, {
    required String name,
    String city = '',
    String address = '',
    double? latitude,
    double? longitude,
  }) => api.function(
    'admin-partners',
    method: 'POST',
    body: {
      'action': 'create_branch',
      'partner_id': partnerId,
      'name': name,
      'city': city,
      'address': address,
      'latitude': ?latitude,
      'longitude': ?longitude,
    },
  );

  Future<Map<String, dynamic>> updateBranch(
    String branchId, {
    String? status,
    String? name,
    String? city,
    String? address,
    double? latitude,
    double? longitude,
    bool clearLatitude = false,
    bool clearLongitude = false,
  }) => api.function(
    'admin-partners',
    method: 'POST',
    body: {
      'action': 'update_branch',
      'branch_id': branchId,
      'status': ?status,
      'name': ?name,
      'city': ?city,
      'address': ?address,
      if (latitude != null || clearLatitude) 'latitude': latitude,
      if (longitude != null || clearLongitude) 'longitude': longitude,
    },
  );

  Future<Map<String, dynamic>> createStaffInvite(
    String partnerId, {
    String? branchId,
    String role = 'cashier',
    String phone = '',
    int expiresHours = 168,
    String note = '',
  }) => manage('create_staff_invite', {
    'partner_id': partnerId,
    'branch_id': branchId,
    'role': role,
    'phone': phone.trim().isEmpty ? null : phone.trim(),
    'expires_hours': expiresHours,
    'note': note.trim().isEmpty ? null : note.trim(),
  });

  Future<void> revokeStaffInvite(String inviteId) async {
    await manage('revoke_staff_invite', {'invite_id': inviteId});
  }

  Future<void> setStaffActive(String staffId, bool active) async {
    await manage('set_staff_active', {'staff_id': staffId, 'active': active});
  }

  Future<Map<String, dynamic>> updateStaffAssignment(
    String staffId, {
    required String role,
    String? branchId,
  }) => manage('update_staff_assignment', {
    'staff_id': staffId,
    'role': role,
    'branch_id': branchId,
  });

  Future<Map<String, dynamic>> updateStaffPhone(String staffId, String phone) =>
      manage('update_staff_phone', {
        'staff_id': staffId,
        'phone': phone.trim(),
      });

  Future<Map<String, dynamic>> resetStaffPin(
    String staffId,
    String temporaryPin,
  ) => manage('reset_staff_pin', {
    'staff_id': staffId,
    'temporary_pin': temporaryPin.trim(),
  });

  Future<Map<String, dynamic>> createOffer(
    String partnerId, {
    required String name,
    required double discount,
    String? branchId,
    int minBill = 0,
    int? maxDiscount,
    DateTime? startsAt,
    DateTime? endsAt,
    int? usageLimitPerMember,
    List<String> eligiblePlanCodes = const [],
    bool active = true,
  }) => manage('create_offer', {
    'partner_id': partnerId,
    'name': name.trim(),
    'discount_percent': discount,
    'branch_id': branchId,
    'min_bill_syp': minBill,
    'max_discount_syp': maxDiscount,
    'starts_at': startsAt?.toUtc().toIso8601String(),
    'ends_at': endsAt?.toUtc().toIso8601String(),
    'usage_limit_per_member': usageLimitPerMember,
    'eligible_plan_codes': eligiblePlanCodes,
    'active': active,
  });

  Future<Map<String, dynamic>> updateOffer(
    String offerId,
    int version, {
    String? name,
    double? discount,
    String? branchId,
    bool clearBranch = false,
    int? minBill,
    int? maxDiscount,
    bool clearMaxDiscount = false,
    DateTime? startsAt,
    DateTime? endsAt,
    bool clearStartsAt = false,
    bool clearEndsAt = false,
    int? usageLimitPerMember,
    bool clearUsageLimit = false,
    List<String>? eligiblePlanCodes,
    bool? active,
  }) => manage('update_offer', {
    'offer_id': offerId,
    'version': version,
    if (name != null) 'name': name.trim(),
    'discount_percent': ?discount,
    if (branchId != null || clearBranch) 'branch_id': branchId,
    'min_bill_syp': ?minBill,
    if (maxDiscount != null || clearMaxDiscount)
      'max_discount_syp': maxDiscount,
    if (startsAt != null || clearStartsAt)
      'starts_at': startsAt?.toUtc().toIso8601String(),
    if (endsAt != null || clearEndsAt)
      'ends_at': endsAt?.toUtc().toIso8601String(),
    if (usageLimitPerMember != null || clearUsageLimit)
      'usage_limit_per_member': usageLimitPerMember,
    'eligible_plan_codes': ?eligiblePlanCodes,
    'active': ?active,
  });

  Future<Map<String, dynamic>> ensurePartnerStore(String partnerId) =>
      manage('ensure_partner_store', {'partner_id': partnerId});

  Future<Map<String, dynamic>> updatePartnerStore(
    String partnerId, {
    bool? pickupEnabled,
    int? defaultEtaMinutes,
    bool clearEta = false,
  }) => manage('update_partner_store', {
    'partner_id': partnerId,
    'pickup_enabled': ?pickupEnabled,
    if (defaultEtaMinutes != null || clearEta)
      'default_eta_minutes': defaultEtaMinutes,
  });

  Future<Map<String, dynamic>> uploadPartnerImage(
    String partnerId,
    String imagePath,
  ) async {
    List<int> bytes;
    try {
      bytes = await File(imagePath).readAsBytes();
    } on FileSystemException {
      throw const AdminApiException('IMAGE_FILE_NOT_FOUND');
    }
    if (bytes.isEmpty) throw const AdminApiException('PARTNER_IMAGE_INVALID');
    if (bytes.length > 2 * 1024 * 1024) {
      throw const AdminApiException('PARTNER_IMAGE_TOO_LARGE');
    }
    final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    return api.function(
      'partner-profile',
      method: 'POST',
      body: {
        'action': 'upload_image',
        'partner_id': partnerId,
        'image_base64': dataUri,
      },
    );
  }

  Future<Map<String, dynamic>> deletePartnerImage(String partnerId) =>
      api.function(
        'partner-profile',
        method: 'POST',
        body: {'action': 'delete_image', 'partner_id': partnerId},
      );

  Future<Map<String, dynamic>> cards({String status = '', String query = ''}) =>
      api.function(
        'admin-cards',
        query: {
          if (status.isNotEmpty) 'status': status,
          if (query.trim().isNotEmpty) 'q': query.trim(),
        },
      );
  Future<Map<String, dynamic>> registerCard(String barcode) => api.function(
    'admin-cards',
    method: 'POST',
    body: {
      'action': 'register_card',
      'barcode_value': barcode.trim(),
      'plan_code': 'platinum',
    },
  );
  Future<Map<String, dynamic>> generateCards(int count) => api.function(
    'admin-cards',
    method: 'POST',
    body: {'action': 'generate_cards', 'count': count, 'plan_code': 'platinum'},
  );
  Future<Map<String, dynamic>> setCardStatus(String id, String status) =>
      api.function(
        'admin-cards',
        method: 'POST',
        body: {'action': 'set_card_status', 'card_id': id, 'status': status},
      );
  Future<Map<String, dynamic>> deleteCard(String id, {required bool claimed}) =>
      api.function(
        'admin-cards',
        method: 'POST',
        body: {
          'action': claimed ? 'delete_card' : 'delete_unclaimed_card',
          'card_id': id,
        },
      );

  Future<Map<String, dynamic>> grocerySection(
    String section, {
    String query = '',
  }) => api.function(
    'admin-grocery',
    query: {'section': section, if (query.trim().isNotEmpty) 'q': query.trim()},
  );
  Future<Map<String, dynamic>> groceryAction(
    String action,
    Map<String, dynamic> data,
  ) => api.function(
    'admin-grocery',
    method: 'POST',
    body: {'action': action, ...data},
  );
  Future<Map<String, dynamic>> groceryOverview() => grocerySection('overview');
  Future<Map<String, dynamic>> groceryProducts([String query = '']) =>
      grocerySection('products', query: query);
  Future<Map<String, dynamic>> groceryInventory() =>
      grocerySection('inventory');
  Future<Map<String, dynamic>> groceryWeeklyRegister({
    String? weekStart,
    String kind = 'all',
    int offset = 0,
  }) => api.function(
    'admin-grocery',
    query: {
      'section': 'weekly_register',
      'week_start': ?weekStart,
      'kind': kind,
      'offset': '$offset',
    },
  );
  Future<Map<String, dynamic>> grocerySuppliers() =>
      grocerySection('suppliers');
  Future<Map<String, dynamic>> groceryPurchases() =>
      grocerySection('purchases');
  Future<Map<String, dynamic>> groceryWaste() => grocerySection('waste');
  Future<Map<String, dynamic>> saveGroceryProduct(Map<String, dynamic> data) =>
      groceryAction('save_product', data);
  Future<Map<String, dynamic>> setGroceryPrice(Map<String, dynamic> data) =>
      groceryAction('set_price', data);
  Future<Map<String, dynamic>> saveGrocerySupplier(Map<String, dynamic> data) =>
      groceryAction('save_supplier', data);
  Future<Map<String, dynamic>> createGroceryPurchase(
    Map<String, dynamic> data,
  ) => groceryAction('create_purchase_order', data);
  Future<Map<String, dynamic>> receiveGroceryStock(Map<String, dynamic> data) =>
      groceryAction('receive_stock', data);
  Future<Map<String, dynamic>> recordGroceryWaste(Map<String, dynamic> data) =>
      groceryAction('record_waste', data);
  Future<Map<String, dynamic>> setGroceryStoreState(
    Map<String, dynamic> data,
  ) => groceryAction('set_store_state', data);
  Future<Map<String, dynamic>> setGroceryPickupAddress(
    Map<String, dynamic> data,
  ) => groceryAction('set_pickup_address', data);

  Future<Map<String, dynamic>> uploadGroceryProductImage(
    String productId,
    String imagePath,
  ) async {
    List<int> bytes;
    try {
      bytes = await File(imagePath).readAsBytes();
    } on FileSystemException {
      throw const AdminApiException('IMAGE_FILE_NOT_FOUND');
    }
    if (bytes.isEmpty) throw const AdminApiException('GROCERY_IMAGE_INVALID');
    if (bytes.length > 2 * 1024 * 1024) {
      throw const AdminApiException('GROCERY_IMAGE_TOO_LARGE');
    }
    return groceryAction('upload_product_image', {
      'product_id': productId,
      'image_base64': 'data:image/jpeg;base64,${base64Encode(bytes)}',
    });
  }

  Future<Map<String, dynamic>> deleteGroceryProductImage(String productId) =>
      groceryAction('delete_product_image', {'product_id': productId});

  Future<Map<String, dynamic>> groceryOrders({String status = ''}) =>
      api.function(
        'admin-grocery-orders',
        query: {
          'section': 'orders',
          'compact': '1',
          if (status.trim().isNotEmpty) 'status': status.trim(),
        },
      );
  Future<Map<String, dynamic>> groceryOrderOperations() => api.function(
    'admin-grocery-orders',
    query: const {'section': 'operations'},
  );
  Future<Map<String, dynamic>> groceryReplacementProducts() => api.function(
    'admin-grocery-orders',
    query: const {'section': 'replacement_products'},
  );
  Future<Map<String, dynamic>> groceryPicking() =>
      api.function('admin-grocery-orders', query: const {'section': 'picking'});
  Future<Map<String, dynamic>> groceryOrderAction(
    String action,
    Map<String, dynamic> data,
  ) => api.function(
    'admin-grocery-orders',
    method: 'POST',
    body: {'action': action, ...data},
  );
  Future<void> startGroceryPicking(String orderId) async =>
      groceryOrderAction('start_picking', {'order_id': orderId});
  Future<void> pickGroceryItem(
    String itemId,
    num actualQuantity, {
    String note = '',
  }) async => groceryOrderAction('pick_item', {
    'order_item_id': itemId,
    'actual_quantity': actualQuantity,
    'note': note,
  });
  Future<void> markGroceryItemUnavailable(
    String itemId, {
    String reason = '',
  }) async => groceryOrderAction('mark_unavailable', {
    'order_item_id': itemId,
    'reason': reason,
  });
  Future<void> proposeGrocerySubstitution(
    String itemId,
    String replacementProductId,
    num quantity, {
    String reason = '',
  }) async => groceryOrderAction('propose_substitution', {
    'order_item_id': itemId,
    'replacement_product_id': replacementProductId,
    'quantity': quantity,
    'reason': reason,
  });
  Future<void> packGroceryOrder(
    String orderId, {
    required int bagsCount,
    required bool qualityChecked,
    required bool coldChainChecked,
    required bool meatSeparated,
    String note = '',
  }) async => groceryOrderAction('pack_order', {
    'order_id': orderId,
    'bags_count': bagsCount,
    'quality_checked': qualityChecked,
    'cold_chain_checked': coldChainChecked,
    'meat_separated': meatSeparated,
    'note': note,
  });
  Future<void> markGroceryOrderReady(String orderId) async =>
      groceryOrderAction('mark_ready', {'order_id': orderId});
  Future<void> cancelGroceryOrder(String orderId, {String reason = ''}) async =>
      groceryOrderAction('cancel_order', {
        'order_id': orderId,
        'reason': reason,
      });

  Future<Map<String, dynamic>> store({String section = 'all'}) => api.function(
    'admin-store',
    query: {'store_section': section, 'catalog_only': '1'},
  );
  Future<Map<String, dynamic>> inventory({String section = 'all'}) =>
      api.function('admin-inventory', query: {'store_section': section});
  Future<void> setStock(String productId, int stock) async {
    await api.function(
      'admin-inventory',
      method: 'POST',
      body: {
        'action': 'set_stock',
        'product_id': productId,
        'stock_qty': stock,
      },
    );
  }

  Future<Map<String, dynamic>> orders({String section = 'all'}) => api.function(
    'admin-orders',
    query: {'compact': '1', if (section != 'all') 'store_section': section},
  );
  Future<Map<String, dynamic>> olderOrders(
    int offset, {
    String section = 'all',
  }) => api.function(
    'admin-orders',
    query: {
      'offset': '$offset',
      'compact': '1',
      if (section != 'all') 'store_section': section,
    },
  );
  Future<Map<String, dynamic>> orderStep(
    String id,
    String status, {
    String reason = '',
  }) => api.function(
    'admin-orders',
    method: 'POST',
    body: {
      'action': 'order_step',
      'suborder_id': id,
      'status': status,
      if (reason.isNotEmpty) 'reason': reason,
    },
  );
  Future<Map<String, dynamic>> orderArchive(String id) => api.function(
    'admin-orders',
    method: 'POST',
    body: {'action': 'archive_draft', 'suborder_id': id},
  );
  Future<void> setSuborderStatus(
    String id,
    String status, {
    String handoffCode = '',
  }) async {
    await api.function(
      'admin-orders',
      method: 'POST',
      body: {
        'action': 'set_suborder_status',
        'suborder_id': id,
        'status': status,
        if (handoffCode.trim().isNotEmpty) 'handoff_code': handoffCode.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> productReview() =>
      api.function('admin-product-review');
  Future<void> reviewProduct(
    String id,
    String action, {
    String note = '',
  }) async {
    await api.function(
      'admin-product-review',
      method: 'POST',
      body: {
        'action': action,
        'product_id': id,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> support({String status = ''}) => api.function(
    'support-admin',
    query: {if (status.isNotEmpty) 'status': status},
  );
  Future<Map<String, dynamic>> supportTicket(String id) =>
      api.function('support-admin', query: {'ticket_id': id});
  Future<void> supportAction(
    String action,
    String ticketId, {
    String body = '',
  }) async {
    await api.function(
      'support-admin',
      method: 'POST',
      body: {
        'action': action,
        'ticket_id': ticketId,
        if (body.trim().isNotEmpty) 'body': body.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> membershipRenewals({int offset = 0}) =>
      api.function(
        'membership-renewal',
        query: {'action': 'list', 'offset': '$offset'},
      );

  Future<Map<String, dynamic>> membershipRenewalHistory(
    String status, {
    int offset = 0,
  }) => api.function(
    'membership-renewal',
    query: {
      'action': status == 'approved' ? 'list_approved' : 'list_rejected',
      'offset': '$offset',
    },
  );

  Future<void> reviewMembershipRenewal(
    String requestId, {
    required bool approve,
    required bool paymentConfirmed,
    String note = '',
  }) async {
    await api.function(
      'membership-renewal',
      method: 'POST',
      body: {
        'action': approve ? 'approve' : 'reject',
        'request_id': requestId,
        'payment_confirmed': paymentConfirmed,
        'note': note,
      },
    );
  }

  Future<Map<String, dynamic>> membershipApplications({
    String status = 'pending',
  }) => api.function('admin-membership-review', query: {'status': status});

  Future<void> approveMembershipApplication(
    Map<String, dynamic> application,
  ) async {
    await api.function(
      'admin-membership-review',
      method: 'POST',
      body: {
        'action': 'approve',
        'application_id': s(application['id']),
        'request_type': s(application['request_type']),
        'user_id': s(application['user_id']),
        'plan_code': s(application['plan_code'], 'platinum'),
      },
    );
  }

  Future<void> rejectMembershipApplication(
    String applicationId,
    String note,
  ) async {
    await api.function(
      'admin-membership-review',
      method: 'POST',
      body: {
        'action': 'reject',
        'application_id': applicationId,
        'note': note.trim(),
      },
    );
  }

  Future<Map<String, dynamic>> accountDeletions({String status = 'pending'}) =>
      api.function('admin-account-deletions', query: {'status': status});

  Future<Map<String, dynamic>> saveJovxProduct({
    String? id,
    required String sellerId,
    required String publicCode,
    required String name,
    String category = 'منتجات',
    String description = '',
    String brand = '',
    int listPriceSyp = 0,
    int? memberPriceSyp,
    int stockQty = 0,
    String status = 'draft',
    String fulfillment = 'pickup',
    int? etaMinutes,
    bool featured = false,
    bool exclusive = false,
    bool rewardOnly = false,
    Map<String, dynamic> specs = const {},
    int? pointsPrice,
  }) => api.function(
    'admin-store',
    method: 'POST',
    body: {
      'action': 'upsert_product',
      if (id != null && id.isNotEmpty) 'id': id,
      'seller_id': sellerId,
      'public_code': publicCode.trim(),
      'name': name.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'brand': brand.trim().isEmpty ? null : brand.trim(),
      'list_price_syp': listPriceSyp,
      'member_price_syp': memberPriceSyp,
      'stock_qty': stockQty,
      'status': status,
      'fulfillment': fulfillment,
      'delivery_fee_syp': 0,
      'eta_minutes': etaMinutes,
      'featured': featured,
      'is_exclusive': exclusive,
      'specs': {...specs, 'reward_only': rewardOnly},
      'points_price': rewardOnly ? pointsPrice : null,
    },
  );

  Future<Map<String, dynamic>> deleteStoreProduct(String id) => api.function(
    'admin-store',
    method: 'POST',
    body: {'action': 'delete_product', 'id': id},
  );

  Future<Map<String, dynamic>> deleteStoreCategory({
    required String sellerId,
    required bool rewardOnly,
    required String category,
    required String targetCategory,
  }) => api.function(
    'admin-store',
    method: 'POST',
    body: {
      'action': 'delete_category',
      'seller_id': sellerId,
      'reward_only': rewardOnly,
      'category': category,
      'target_category': targetCategory,
    },
  );

  Future<void> setProductStatus(String productId, String status) async {
    await api.function(
      'admin-store',
      method: 'POST',
      body: {'action': 'set_product_status', 'id': productId, 'status': status},
    );
  }

  Future<Map<String, dynamic>> uploadJovxProductImage({
    required String productId,
    required String filePath,
    int sortOrder = 0,
  }) => api.multipartFunction(
    'store-image-upload',
    filePath: filePath,
    fields: {'product_id': productId, 'sort_order': '$sortOrder'},
  );

  Future<void> deleteStoreProductImage(String imageId) async {
    await api.function(
      'store-image-upload',
      method: 'DELETE',
      body: {'image_id': imageId},
    );
  }

  Future<void> reorderStoreProductImages({
    required String productId,
    required List<String> imageIds,
  }) async {
    await api.function(
      'store-image-upload',
      method: 'PATCH',
      body: {'product_id': productId, 'image_ids': imageIds},
    );
  }

  Future<Map<String, dynamic>> pointsOverview() =>
      api.function('admin-points', method: 'GET');

  Future<void> savePointsConfig({
    required int dailyLoginPoints,
    required bool enabled,
    required bool dailyLoginEnabled,
  }) async {
    await api.function(
      'admin-points',
      method: 'POST',
      body: {
        'action': 'save_config',
        'daily_login_points': dailyLoginPoints,
        'enabled': enabled,
        'daily_login_enabled': dailyLoginEnabled,
      },
    );
  }

  Future<void> setPointsRollout({
    required bool partnerPurchaseEnabled,
    required bool storePurchaseEnabled,
    required bool redemptionEnabled,
  }) async {
    await api.function(
      'admin-points',
      method: 'POST',
      body: {
        'action': 'set_rollout',
        'partner_purchase_enabled': partnerPurchaseEnabled,
        'store_purchase_enabled': storePurchaseEnabled,
        'redemption_enabled': redemptionEnabled,
        'acknowledge_economy_version': 2,
      },
    );
  }

  Future<Map<String, dynamic>> createPointsCampaign({
    required String name,
    required String scope,
    String? targetId,
    required double multiplier,
    required int fixedBonusPoints,
    required DateTime startsAt,
    required DateTime endsAt,
    int? maxBonusPoints,
    int? dailyMemberBonusCap,
    String? happyHourStart,
    String? happyHourEnd,
    String timezone = 'Asia/Baghdad',
    bool active = true,
  }) => api.function(
    'admin-points',
    method: 'POST',
    body: {
      'action': 'create_campaign',
      'name': name.trim(),
      'scope': scope,
      'target_id': targetId?.trim().isEmpty == true ? null : targetId?.trim(),
      'multiplier': multiplier,
      'fixed_bonus_points': fixedBonusPoints,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'max_bonus_points': maxBonusPoints,
      'daily_member_bonus_cap': dailyMemberBonusCap,
      'happy_hour_start': happyHourStart,
      'happy_hour_end': happyHourEnd,
      'timezone': timezone,
      'active': active,
    },
  );

  Future<Map<String, dynamic>> togglePointsCampaign(String id, bool active) =>
      api.function(
        'admin-points',
        method: 'POST',
        body: {'action': 'toggle_campaign', 'id': id, 'active': active},
      );

  Future<Map<String, dynamic>> pointsMissionsOverview() =>
      api.function('admin-points-missions', method: 'GET');

  Future<Map<String, dynamic>> createPointsMission({
    required String title,
    String description = '',
    required String metric,
    required int targetValue,
    required int rewardPoints,
    required DateTime startsAt,
    required DateTime endsAt,
    int? budgetPoints,
    bool active = true,
  }) => api.function(
    'admin-points-missions',
    method: 'POST',
    body: {
      'action': 'create_mission',
      'title': title.trim(),
      'description': description.trim(),
      'metric': metric,
      'target_value': targetValue,
      'reward_points': rewardPoints,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'budget_points': budgetPoints,
      'active': active,
    },
  );

  Future<Map<String, dynamic>> togglePointsMission(String id, bool active) =>
      api.function(
        'admin-points-missions',
        method: 'POST',
        body: {'action': 'toggle_mission', 'id': id, 'active': active},
      );

  Future<Map<String, dynamic>> dailyDelivery(String action, [Map<String,dynamic> body = const {}]) =>
      api.function('member-daily-rewards', method: 'POST', body: {...body, 'action': 'delivery', 'delivery_action': action});

  Future<Map<String, dynamic>> dailyRewardsOverview() =>
      api.function('admin-daily-rewards', method: 'GET');

  Future<Map<String, dynamic>> setDailyRewardsProgramEnabled(bool enabled) =>
      api.function(
        'admin-daily-rewards',
        method: 'POST',
        body: {'action': 'set_program_enabled', 'enabled': enabled},
      );

  Future<Map<String, dynamic>> createDailyRewardCampaign({
    required String name,
    required DateTime startsAt,
    required DateTime endsAt,
    int priority = 0,
    bool active = false,
  }) => api.function(
    'admin-daily-rewards',
    method: 'POST',
    body: {
      'action': 'create_campaign',
      'name': name,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'priority': priority,
      'active': active,
    },
  );

  Future<Map<String, dynamic>> toggleDailyRewardCampaign(
    String id,
    bool active,
  ) => api.function(
    'admin-daily-rewards',
    method: 'POST',
    body: {'action': 'toggle_campaign', 'id': id, 'active': active},
  );

  Future<Map<String, dynamic>> updateDailyRewardCampaign({
    required String id,
    required String name,
    required DateTime startsAt,
    required DateTime endsAt,
    int priority = 0,
  }) => api.function(
    'admin-daily-rewards',
    method: 'POST',
    body: {
      'action': 'update_campaign',
      'id': id,
      'name': name,
      'starts_at': startsAt.toUtc().toIso8601String(),
      'ends_at': endsAt.toUtc().toIso8601String(),
      'priority': priority,
    },
  );

  Future<Map<String, dynamic>> dailyPrizeProducts() => api.function('admin-daily-rewards', query: {'action': 'prize_products'});

  Future<Map<String, dynamic>> createDailyRewardItem({
    required String campaignId,
    required String name,
    required String rewardType,
    required int pointsValue,
    required int quantity,
    required double weight,
    required String rarity,
    bool active = true,
    bool unlimited = false,
    int? dailyLimit,
    bool isFallback = false,
    String imageUrl = '',
    String description = '',
    String? productId,
    int? voucherValueSyp,
    String? pickupPartnerId,
    String? pickupAddress,
    int pickupDays = 30,
  }) => api.function(
    'admin-daily-rewards',
    method: 'POST',
    body: {
      'action': 'create_reward',
      'campaign_id': campaignId,
      'name': name,
      'reward_type': rewardType,
      'points_value': pointsValue,
      'quantity': quantity,
      'weight': weight,
      'rarity': rarity,
      'unlimited': unlimited,
      'daily_limit': dailyLimit,
      'is_fallback': isFallback,
      'image_url': imageUrl,
      'description': description,
      'editor_version': 2,
      'product_id': productId,
      'voucher_value_syp': voucherValueSyp,
      'pickup_partner_id': pickupPartnerId,
      'pickup_address': pickupAddress,
      'pickup_days': pickupDays,
      'active': active,
    },
  );

  Future<Map<String, dynamic>> updateDailyRewardItem({
    required String id,
    required String name,
    required String rewardType,
    required int pointsValue,
    required int quantity,
    required double weight,
    required String rarity,
    required bool active,
    bool unlimited = false,
    int? dailyLimit,
    bool isFallback = false,
    String imageUrl = '',
    String description = '',
    String? productId,
    int? voucherValueSyp,
    String? pickupPartnerId,
    String? pickupAddress,
    int pickupDays = 30,
  }) => api.function(
    'admin-daily-rewards',
    method: 'POST',
    body: {
      'action': 'update_reward',
      'id': id,
      'name': name,
      'reward_type': rewardType,
      'points_value': pointsValue,
      'quantity': quantity,
      'weight': weight,
      'rarity': rarity,
      'active': active,
      'unlimited': unlimited,
      'daily_limit': dailyLimit,
      'is_fallback': isFallback,
      'image_url': imageUrl,
      'description': description,
      'editor_version': 2,
      'product_id': productId,
      'voucher_value_syp': voucherValueSyp,
      'pickup_partner_id': pickupPartnerId,
      'pickup_address': pickupAddress,
      'pickup_days': pickupDays,
    },
  );

  Future<Map<String, dynamic>> toggleDailyRewardItem(String id, bool active) =>
      api.function(
        'admin-daily-rewards',
        method: 'POST',
        body: {'action': 'toggle_reward', 'id': id, 'active': active},
      );

  Future<Map<String, dynamic>> adsOverview() =>
      api.function('admin-ads', method: 'GET');

  Future<Map<String, dynamic>> setAdsRuntime(bool enabled) => api.function(
    'admin-ads',
    method: 'POST',
    body: {'action': 'set_runtime', 'enabled': enabled},
  );

  Future<Map<String, dynamic>> setAdPaymentStatus(
    String campaignId,
    String paymentStatus,
  ) => api.function(
    'admin-ads',
    method: 'POST',
    body: {
      'action': 'set_payment_status',
      'campaign_id': campaignId,
      'payment_status': paymentStatus,
    },
  );

  Future<Map<String, dynamic>> createAdCampaign({
    String partnerId = '',
    String advertiserName = '',
    required String campaignType,
    required String placementCode,
    required String name,
    required String title,
    String subtitle = '',
    String offerText = '',
    String ctaLabel = 'اكتشف',
    String disclaimer = '',
    String destinationType = 'partner',
    String destinationId = '',
    double priorityWeight = 1,
    String city = '',
    String category = '',
    int frequencyCap = 2,
    int days = 7,
    int? price,
    int rewardPoints = 0,
    int? rewardTargetCompletions,
    int? videoDurationSeconds,
  }) {
    final now = DateTime.now().toUtc();
    return api.function(
      'admin-ads',
      method: 'POST',
      body: {
        'action': 'create_campaign_bundle',
        'partner_id': partnerId.isEmpty ? null : partnerId,
        'advertiser_name': advertiserName.trim().isEmpty
            ? null
            : advertiserName.trim(),
        'campaign_type': campaignType,
        'placement_code': placementCode,
        'name': name,
        'title': title,
        'subtitle': subtitle,
        'offer_text': offerText,
        'cta_label': ctaLabel,
        'disclaimer': disclaimer,
        'destination_type': destinationType,
        'destination_id': destinationId.isEmpty ? null : destinationId,
        'priority_weight': priorityWeight,
        'city': city.isEmpty ? null : city,
        'category': category.isEmpty ? null : category,
        'frequency_cap': frequencyCap,
        'start_at': now.toIso8601String(),
        'end_at': now.add(Duration(days: days)).toIso8601String(),
        'agreed_price': price,
        'reward_points': rewardPoints,
        'reward_target_completions': rewardTargetCompletions,
        'video_duration_seconds': videoDurationSeconds,
      },
    );
  }

  Future<Map<String, dynamic>> uploadAdMedia({
    required String campaignId,
    required String filePath,
  }) => api.multipartFunction(
    'admin-ad-image',
    filePath: filePath,
    fileField: 'file',
    fields: {'campaign_id': campaignId},
  );

  Future<Map<String, dynamic>> uploadAdImage({
    required String campaignId,
    required String filePath,
  }) => uploadAdMedia(campaignId: campaignId, filePath: filePath);

  Future<Map<String, dynamic>> updateAdCreative({
    required String creativeId,
    String? imagePath,
    String? videoPath,
    int? videoDurationSeconds,
  }) => api.function(
    'admin-ads',
    method: 'POST',
    body: {
      'action': 'update_creative',
      'creative_id': creativeId,
      'image_path': ?imagePath,
      'video_path': ?videoPath,
      'video_duration_seconds': ?videoDurationSeconds,
    },
  );

  Future<Map<String, dynamic>> setAdCampaignStatus(
    String campaignId,
    String status,
  ) => api.function(
    'admin-ads',
    method: 'POST',
    body: {'action': 'set_status', 'campaign_id': campaignId, 'status': status},
  );

  Future<Map<String, dynamic>> deleteAdCampaign(String campaignId) =>
      api.function(
        'admin-ads-delete-test',
        method: 'POST',
        body: {'campaign_id': campaignId},
      );

  Future<Map<String, dynamic>> transactions() => loadSection('transactions');
  Future<Map<String, dynamic>> audit() => loadSection('audit');
  Future<Map<String, dynamic>> rewardsOverview() =>
      api.function('admin-rewards', method: 'GET');
  Future<Map<String, dynamic>> createRewardCycle({
    required String title,
    required String code,
  }) => api.function(
    'admin-rewards',
    method: 'POST',
    body: {
      'action': 'create_cycle',
      'title': title.trim(),
      'code': code.trim(),
    },
  );
  Future<Map<String, dynamic>> createRewardDrawPackage({
    required String title,
    required String code,
    required List<Map<String, dynamic>> prizes,
  }) => api.function(
    'admin-rewards-package',
    method: 'POST',
    body: {'title': title.trim(), 'code': code.trim(), 'prizes': prizes},
  );
  Future<Map<String, dynamic>> createRewardPrize({
    required String cycleId,
    required String name,
    int quantity = 1,
    String pickupLocation = '',
    String imageUrl = '',
  }) => api.function(
    'admin-rewards',
    method: 'POST',
    body: {
      'action': 'create_prize',
      'cycle_id': cycleId,
      'name': name.trim(),
      'quantity': quantity,
      'pickup_location': pickupLocation.trim(),
      'image_url': imageUrl.trim(),
    },
  );
  Future<Map<String, dynamic>> drawReward(String prizeId) => api.function(
    'admin-rewards',
    method: 'POST',
    body: {'action': 'draw', 'prize_id': prizeId},
  );
  Future<Map<String, dynamic>> drawRewardCycleAll(String cycleId) =>
      api.function(
        'admin-rewards',
        method: 'POST',
        body: {'action': 'draw_cycle_all', 'cycle_id': cycleId},
      );
  Future<Map<String, dynamic>> setRewardCycleStatus(
    String cycleId,
    String status,
  ) => api.function(
    'admin-rewards',
    method: 'POST',
    body: {'action': 'set_cycle_status', 'cycle_id': cycleId, 'status': status},
  );
  Future<Map<String, dynamic>> claimReward(String token) => api.function(
    'admin-rewards',
    method: 'POST',
    body: {'action': 'claim', 'claim_token': token.trim()},
  );

  Future<Map<String,dynamic>> notificationPartners(int offset) => api.function('admin-notifications', method:'GET', query:{'mode':'partners','offset':'$offset'});

  Future<Map<String, dynamic>> notificationsOverview() =>
      api.function('admin-notifications', method: 'GET');

  Future<Map<String, dynamic>> createNotificationCampaign({
    required String name,
    required String title,
    required String body,
    required String category,
    required String audienceType,
    required String actionType,
    String actionValue = '',
    String priority = 'normal',
    String type = 'manual',
    Map<String, dynamic> audience = const {},
    String imageUrl = '',
    DateTime? scheduledAt,
    DateTime? expiresAt,
  }) => api.function(
    'admin-notifications',
    method: 'POST',
    body: {
      'action': 'create_campaign',
      'name': name.trim(),
      'title': title.trim(),
      'body': body.trim(),
      'category': category,
      'audience_type': audienceType,
      'audience': audience,
      'action_type': actionType,
      'action_value': actionValue.trim(),
      'priority': priority,
      'type': type,
      'image_url': imageUrl.trim(),
      'scheduled_at': scheduledAt?.toUtc().toIso8601String(),
      'expires_at': expiresAt?.toUtc().toIso8601String(),
    },
  );

  Future<Map<String, dynamic>> dispatchNotificationCampaign(
    String campaignId,
  ) => api.function(
    'admin-notifications',
    method: 'POST',
    body: {'action': 'dispatch', 'campaign_id': campaignId},
  );

  Future<Map<String, dynamic>> cancelNotificationCampaign(String campaignId) =>
      api.function(
        'admin-notifications',
        method: 'POST',
        body: {'action': 'cancel', 'campaign_id': campaignId},
      );
}
