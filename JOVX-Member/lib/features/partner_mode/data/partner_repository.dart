import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../../delivery/domain/delivery_models.dart';

import 'package:http/http.dart' as http;

import '../../../core/config/jovx_config.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/partner_models.dart';
import 'partner_draft_store.dart';
import '../domain/partner_profile_models.dart';
import '../domain/partner_store_order_models.dart';
import '../domain/smart_merchant_models.dart';

class PartnerRepository {
  final JovxApi api;
  String? _firstLoginSetupToken;
  final SessionStore sessions;

  PartnerRepository({JovxApi? api, SessionStore? sessions})
      : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  StoredSession _session(dynamic value) {
    if (value is! Map) throw JovxApiException('SESSION_MISSING');
    final session = StoredSession.fromJson(Map<String, dynamic>.from(value));
    if (session.accessToken.isEmpty || session.refreshToken.isEmpty) {
      throw JovxApiException('SESSION_MISSING');
    }
    return session;
  }

  Future<StoredSession> _requireSession() async {
    final session = await sessions.readPartner();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }

  Future<bool> login(String phone, String pin) async {
    final sessionGeneration = sessions.partnerGeneration;
    final data = await api.function(
      JovxEndpoints.internalPartnerLogin,
      body: {'phone': phone, 'pin': pin},
    );
    if (data['requires_pin_change'] == true) {
      final token = (data['setup_token'] ?? '').toString();
      if (token.isEmpty) throw JovxApiException('PIN_SETUP_TOKEN_MISSING');
      _firstLoginSetupToken = token;
      await sessions.clearPartner();
      return true;
    }
    _firstLoginSetupToken = null;
    final session = _session(data['session']);
    await sessions.writePartner(
      session,
      expectedGeneration: sessionGeneration,
    );
    if (sessions.partnerGeneration != sessionGeneration ||
        sessions.currentPartner?.accessToken != session.accessToken) {
      throw JovxApiException('SESSION_CHANGED');
    }
    return false;
  }

  /// Activates a newly invited partner account and stores the returned session.
  /// Returns false only when the server confirms activation but requires a
  /// normal login instead of returning a session.
  Future<bool> activate({
    required String fullName,
    required String phone,
    required String activationCode,
    required String pin,
  }) async {
    final sessionGeneration = sessions.partnerGeneration;
    final data = await api.function(
      JovxEndpoints.internalPartnerActivate,
      body: {
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'activation_code': activationCode.trim().toUpperCase(),
        'pin': pin,
      },
    );
    if (data['login_required'] == true || data['session'] is! Map) {
      await sessions.clearPartner();
      return false;
    }

    final session = _session(data['session']);
    await sessions.writePartner(
      session,
      expectedGeneration: sessionGeneration,
    );
    if (sessions.partnerGeneration != sessionGeneration ||
        sessions.currentPartner?.accessToken != session.accessToken) {
      throw JovxApiException('SESSION_CHANGED');
    }
    return true;
  }

  Future<bool> requiresPermanentPin() async =>
      _firstLoginSetupToken != null && _firstLoginSetupToken!.isNotEmpty;

  Future<void> setPermanentPin(String newPin) async {
    final token = _firstLoginSetupToken;
    if (token == null || token.isEmpty) {
      throw JovxApiException('PIN_SETUP_TOKEN_MISSING');
    }
    await api.function(
      JovxEndpoints.partnerFirstLoginPin,
      body: {'setup_token': token, 'new_pin': newPin},
    );
    _firstLoginSetupToken = null;
  }

  Future<PartnerDashboardData> dashboard({
    int transactionLimit = 12,
  }) async {
    final session = await _requireSession();
    final meData = await api.function(
      JovxEndpoints.partnerMe,
      method: 'GET', session: session, sessionRole: JovxSessionRole.partner,
      query: {'limit': '${transactionLimit.clamp(3, 50)}'},
    );
    final me = PartnerMe.fromJson(meData);
    if (!const {'owner','manager'}.contains(me.assignment.role)) return PartnerDashboardData(me: me, stats: const PartnerBusinessStats.empty(), statsAvailable: false);
    try {
      final statsData = await api.function(
        JovxEndpoints.partnerStats,
        method: 'GET', session: session, sessionRole: JovxSessionRole.partner,
      );
      return PartnerDashboardData(me: me, stats: PartnerBusinessStats.fromRows(statsData['rows'], me.assignment.partnerId));
    } catch (_) {
      return PartnerDashboardData(me: me, stats: const PartnerBusinessStats.empty(), statsAvailable: false);
    }
  }


  Future<PartnerScanSession> verify(String token) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerVerifyScan,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'scan_token': token},
    );
    return PartnerScanSession.fromJson(data);
  }

  Future<PartnerQuote> quote({
    required String scanSessionId,
    required int grossSyp,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerQuote,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'scan_session_id': scanSessionId,
        'gross_syp': grossSyp,
      },
    );
    return PartnerQuote.fromJson(data);
  }

  Future<PartnerTransactionReceipt> confirm({
    required String scanSessionId,
    required int grossSyp,
    required String idempotencyKey,
  }) async {
    final session = await _requireSession();
    const pendingStore = PartnerDraftStore();
    await pendingStore.write(sessions, 'pending-transaction', {
      'scan_session_id': scanSessionId, 'gross_syp': grossSyp,
      'idempotency_key': idempotencyKey,
    });
    final data = await api.function(
      JovxEndpoints.partnerTransaction,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'scan_session_id': scanSessionId,
        'gross_syp': grossSyp,
        'idempotency_key': idempotencyKey,
        'device_ref': 'jovx-flutter-partner',
      },
    );
    final receipt = PartnerTransactionReceipt.fromJson(data);
    if (receipt.transactionId.isEmpty) throw JovxApiException('TRANSACTION_RESPONSE_INVALID');
    await pendingStore.write(sessions, 'pending-transaction', null);
    return receipt;
  }

  Future<Map<String, dynamic>?> pendingTransaction() => const PartnerDraftStore().read(sessions, 'pending-transaction');

  Future<Map<String, dynamic>> pendingTransactionStatus(Map<String, dynamic> pending) async {
    final session = await _requireSession();
    return api.function(JovxEndpoints.partnerStore, session: session, sessionRole: JovxSessionRole.partner,
      body: {'action': 'transaction_status', 'scan_session_id': pending['scan_session_id']});
  }

  Future<void> clearPendingTransaction() => const PartnerDraftStore().write(sessions, 'pending-transaction', null);

  Future<void> reverse({
    required String transactionId,
    required String reason,
  }) async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.partnerReversal,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'transaction_id': transactionId,
        'reason': reason.trim(),
      },
    );
  }

  Future<PartnerProfileData> profile() async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
    return PartnerProfileData.fromJson(data);
  }

  Future<PartnerProfileData> updateProfile({
    required String description,
    required String phone,
    required String whatsapp,
    required String instagramUrl,
    required String facebookUrl,
    required String websiteUrl,
    required String city,
    required String address,
    Map<String, dynamic>? openingHours,
  }) async {
    final session = await _requireSession();
    final body = <String, dynamic>{
      'action': 'update_profile',
      'description': description,
      'phone': phone,
      'whatsapp': whatsapp,
      'instagram_url': instagramUrl,
      'facebook_url': facebookUrl,
      'website_url': websiteUrl,
      'city': city,
      'address': address,
    };
    if (openingHours != null) {
      body['opening_hours'] = openingHours;
    }
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: body,
    );
    return PartnerProfileData.fromJson(data);
  }

  Future<String> uploadProfileImage(String jpegDataUri) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'upload_image',
        'image_base64': jpegDataUri,
      },
    );
    return (data['image_url'] ?? '').toString();
  }

  Future<void> deleteProfileImage() async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.partnerProfile,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: const {'action': 'delete_image'},
    );
  }

  Future<PartnerProfileBranch> updateLocation({
    required double latitude,
    required double longitude,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerLocation,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return PartnerProfileBranch.fromJson(data['branch']);
  }

  Future<SmartMerchantSnapshot> smartMerchantSnapshot() async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.smartMerchant,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
    return SmartMerchantSnapshot.fromJson(data);
  }

  Future<Map<String, dynamic>> smartMerchantBarcodeLookup(
    String barcode,
  ) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchant,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'barcode_lookup',
        'barcode': barcode,
      },
    );
  }

  Future<SmartBarcodeDraftResult> createSmartBarcodeDraft({
    required String barcode,
    String? sellerId,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.smartMerchant,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'create_barcode_draft',
        'barcode': barcode,
        if (sellerId != null && sellerId.isNotEmpty)
          'seller_id': sellerId,
      },
    );
    return SmartBarcodeDraftResult.fromJson(data);
  }

  Future<Map<String, dynamic>> applySmartMerchantFix(
    String actionType,
    List<Map<String, dynamic>> items,
  ) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantFix,
      method: 'POST',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'apply', 'action_type': actionType, 'items': items},
    );
  }

  Future<Map<String, dynamic>> smartMerchantFixPreview(String actionType) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantFix,
      method: 'POST',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'preview', 'action_type': actionType},
    );
  }

  Future<Map<String, dynamic>> smartMerchantHome() async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantHome,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
  }

  Future<Map<String, dynamic>> smartMerchantImportCapabilities() async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantImport,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
  }

  Future<Map<String, dynamic>> importSmartMerchantImage({
    required String sourceType,
    required String jpegDataUri,
    String? sellerId,
  }) async {
    final session = await _requireSession();
    final longApi = JovxApi(
      sessions: sessions,
      requestTimeout: const Duration(seconds: 60),
    );
    return longApi.function(
      JovxEndpoints.smartMerchantImport,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'source_type': sourceType,
        'image_base64': jpegDataUri,
        if (sellerId != null && sellerId.isNotEmpty) 'seller_id': sellerId,
      },
    );
  }

  Future<List<Map<String, dynamic>>> smartMerchantDrafts() async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.smartMerchantReview,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
    return (data['drafts'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> updateSmartMerchantDraft({
    required String id,
    required String name,
    required String category,
    required String description,
    required String brand,
    required int? listPriceSyp,
    required int? memberPriceSyp,
    required int? stockQty,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.smartMerchantReview,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'update',
        'id': id,
        'name': name,
        'category': category,
        'description': description,
        'brand': brand,
        'list_price_syp': listPriceSyp,
        'member_price_syp': memberPriceSyp,
        'stock_qty': stockQty,
      },
    );
    return Map<String, dynamic>.from(data['draft'] as Map? ?? const {});
  }

  Future<Map<String, dynamic>> checkSmartMerchantDuplicate(String id) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantReview,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'check_duplicate', 'id': id},
    );
  }

  Future<Map<String, dynamic>> bulkAcceptSmartMerchantReviewed(
    List<String> ids,
  ) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantReview,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'bulk_accept_reviewed', 'ids': ids},
    );
  }


  Future<Map<String, dynamic>> acceptSmartMerchantDraft({
    required String id,
    bool force = false,
  }) async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.smartMerchantReview,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'accept', 'id': id, 'force': force},
    );
  }

  Future<void> rejectSmartMerchantDraft(String id) async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.smartMerchantReview,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'reject', 'id': id},
    );
  }

  Future<Map<String, dynamic>> weeklyActivity() async {
    final session = await _requireSession();
    final result = await api.function(JovxEndpoints.partnerStore,
      query: const {'sales':'1','activity':'1'}, method: 'GET',
      session: session, sessionRole: JovxSessionRole.partner);
    return Map<String, dynamic>.from(result['activity'] as Map);
  }

  Future<Map<String, dynamic>> productSalesSnapshot() async {
    final session = await _requireSession();
    return api.function(JovxEndpoints.partnerStore, query: const {'sales':'1'}, method: 'GET', session: session, sessionRole: JovxSessionRole.partner);
  }
  Future<Map<String, dynamic>> requestWalletTopup(Map<String, dynamic> body) => confirmProductSale(body);

  Future<Map<String, dynamic>> confirmProductSale(Map<String, dynamic> body) async {
    final session = await _requireSession();
    return api.function(JovxEndpoints.partnerStore, query: const {'sales':'1'}, session: session, sessionRole: JovxSessionRole.partner, body: body);
  }

  Future<Map<String, dynamic>> storeSnapshot() async {
    final session = await _requireSession();
    return api.function(
      JovxEndpoints.partnerStore,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
  }

  Future<JovxDeliverySnapshot> fulfillmentSnapshot() async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerFulfillment,
      method: 'GET',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );
    final fulfillments = (data['fulfillments'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => JovxFulfillment.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final jobs = (data['jobs'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => JovxDeliveryJob.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return JovxDeliverySnapshot(fulfillments: fulfillments, jobs: jobs);
  }

  Future<List<PartnerStoreOrder>> storeOrders() async {
    final session = await _requireSession();

    final data = await api.rpc(
      'partner_store_orders_v1',
      session: session,
      sessionRole: JovxSessionRole.partner,
    );

    return (data['rows'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) => PartnerStoreOrder.fromJson(
            Map<String, dynamic>.from(e),
          ),
        )
        .toList();
  }

  Future<void> setStoreOrderStatus({
    required String suborderId,
    required String status,
    String handoffCode = '',
  }) async {
    final session = await _requireSession();

    final data = await api.rpc(
      'partner_store_set_status_v2',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'p_suborder_id': suborderId,
        'p_new_status': status,
        'p_handoff_code': handoffCode.trim().isEmpty ? null : handoffCode.trim(),
      },
    );
    if (data['ok'] == false) {
      throw JovxApiException(
        (data['error'] ?? 'PARTNER_STORE_STATUS_FAILED').toString(),
        data: data,
      );
    }
  }

  Future<void> deleteStoreProduct(String productId) async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.partnerStore,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'delete_product',
        'id': productId,
      },
    );
  }

  Future<void> setProductStock(Map<String, dynamic> product, int quantity) async {
    final session = await _requireSession();
    await api.function(JovxEndpoints.partnerStore, session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'action': 'set_product_stock', 'id': product['id'],
        'stock_qty': quantity, 'expected_updated_at': product['updated_at']},
    );
  }

  Future<Map<String, dynamic>> createStoreProduct({
    required String sellerId,
    required String name,
    required String category,
    required String description,
    required int listPriceSyp,
    required int? memberPriceSyp,
    int rewardPoints = 0,
    required int stockQty,
    required String fulfillment,
    required int deliveryFeeSyp,
    required int? etaMinutes,
    String? pricingMode,
    String? inventoryMode,
    String? requestId,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerStore,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'create_product',
        'seller_id': sellerId,
        'name': name,
        'category': category,
        'description': description,
        'list_price_syp': listPriceSyp,
        'member_price_syp': memberPriceSyp,
        'stock_qty': stockQty,
        'reward_points': rewardPoints,
        'fulfillment': fulfillment,
        'delivery_fee_syp': deliveryFeeSyp,
        'eta_minutes': etaMinutes,
        if (pricingMode != null) 'pricing_mode': pricingMode,
        if (inventoryMode != null) 'inventory_mode': inventoryMode,
        if (requestId != null) 'request_id': requestId,

      },
    );
    return Map<String, dynamic>.from(
      data['product'] as Map? ?? const {},
    );
  }

  Future<Map<String, dynamic>> updateStoreProduct({
    required String productId,
    required String name,
    required String category,
    required String description,
    required int listPriceSyp,
    required int? memberPriceSyp,
    int rewardPoints = 0,
    required int stockQty,
    required String fulfillment,
    required int deliveryFeeSyp,
    required int? etaMinutes,
    String? pricingMode,
    String? inventoryMode,
    String? expectedUpdatedAt,
  }) async {
    final session = await _requireSession();
    final data = await api.function(
      JovxEndpoints.partnerStore,
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'action': 'update_product',
        'id': productId,
        'name': name,
        'category': category,
        'description': description,
        'list_price_syp': listPriceSyp,
        'member_price_syp': memberPriceSyp,
        'stock_qty': stockQty,
        'reward_points': rewardPoints,
        'fulfillment': fulfillment,
        'delivery_fee_syp': deliveryFeeSyp,
        'eta_minutes': etaMinutes,
        if (pricingMode != null) 'pricing_mode': pricingMode,
        if (inventoryMode != null) 'inventory_mode': inventoryMode,
        if (expectedUpdatedAt != null) 'expected_updated_at': expectedUpdatedAt,

      },
    );
    return Map<String, dynamic>.from(
      data['product'] as Map? ?? const {},
    );
  }

  Future<Map<String, dynamic>> uploadStoreProductImage({
    required String productId,
    required String filePath,
    required int sortOrder,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw JovxApiException('IMAGE_FILE_MISSING');
    }

    final length = await file.length();
    if (length < 16 || length > 10 * 1000 * 1000) {
      throw JovxApiException('IMAGE_SIZE_INVALID');
    }

    final session = await _requireSession();

    return _uploadStoreProductImageWithSession(
      productId: productId,
      filePath: filePath,
      sortOrder: sortOrder,
      session: session,
      retry401: true,
    );
  }

  Future<Map<String, dynamic>> _uploadStoreProductImageWithSession({
    required String productId,
    required String filePath,
    required int sortOrder,
    required StoredSession session,
    required bool retry401,
  }) async {
    final uri = Uri.parse(
      '${JovxConfig.supabaseUrl}/functions/v1/'
      '${JovxEndpoints.storeImageUpload}',
    );

    late final http.MultipartFile source;
    try {
      source = await http.MultipartFile.fromPath('source', filePath);
    } on FileSystemException catch (error) {
      throw JovxApiException(
        'IMAGE_FILE_READ_FAILED',
        data: {'message': error.message},
      );
    } catch (error) {
      throw JovxApiException(
        'IMAGE_MULTIPART_FAILED',
        data: {'message': error.toString()},
      );
    }

    final request = http.MultipartRequest('POST', uri)
      ..headers['apikey'] = JovxConfig.supabaseAnonKey
      ..headers['Authorization'] =
          'Bearer ${session.accessToken}'
      ..fields['product_id'] = productId
      ..fields['sort_order'] = '$sortOrder'
      ..files.add(source);

    final stopwatch = Stopwatch()..start();
    http.StreamedResponse streamed;
    http.Response response;
    try {
      streamed = await request
          .send()
          .timeout(const Duration(seconds: 75));
      response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 75));
    } on TimeoutException {
      JovxNetworkTelemetry.record(
        kind: 'MULTIPART',
        target: JovxEndpoints.storeImageUpload,
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: 'NETWORK_TIMEOUT',
      );
      throw JovxApiException('NETWORK_TIMEOUT');
    } on http.ClientException catch (error) {
      JovxNetworkTelemetry.record(
        kind: 'MULTIPART',
        target: JovxEndpoints.storeImageUpload,
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: 'NETWORK_ERROR',
      );
      throw JovxApiException(
        'NETWORK_ERROR',
        data: {'message': error.message},
      );
    } on SocketException catch (error) {
      JovxNetworkTelemetry.record(
        kind: 'MULTIPART',
        target: JovxEndpoints.storeImageUpload,
        durationMs: stopwatch.elapsedMilliseconds,
        errorCode: 'NETWORK_ERROR',
      );
      throw JovxApiException(
        'NETWORK_ERROR',
        data: {'message': error.message},
      );
    }

    final data = _decodeJson(response.body);
    JovxNetworkTelemetry.record(
      kind: 'MULTIPART',
      target: JovxEndpoints.storeImageUpload,
      status: response.statusCode,
      durationMs: stopwatch.elapsedMilliseconds,
      errorCode: response.statusCode >= 200 && response.statusCode < 300
          ? ''
          : (data['error'] ?? data['code'] ?? 'HTTP_${response.statusCode}')
              .toString(),
    );

    if (response.statusCode >= 200 &&
        response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401 && retry401) {
      try {
        final fresh = await api.refresh(
          session,
          role: JovxSessionRole.partner,
        );
        return await _uploadStoreProductImageWithSession(
          productId: productId,
          filePath: filePath,
          sortOrder: sortOrder,
          session: fresh,
          retry401: false,
        );
      } on JovxApiException catch (error) {
        if (error.code == 'SESSION_REFRESH_FAILED') {
          await sessions.clearPartner();
        }
        rethrow;
      }
    }

    throw JovxApiException(
      (data['error'] ??
              data['code'] ??
              'HTTP_${response.statusCode}')
          .toString(),
      status: response.statusCode,
      data: data,
    );
  }

  Future<void> deleteStoreProductImage(String imageId) async {
    final session = await _requireSession();
    await api.function(
      JovxEndpoints.storeImageUpload,
      method: 'DELETE',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'image_id': imageId,
      },
    );
  }

  Future<void> setPrimaryStoreProductImage({
    required String productId,
    required List<String> imageIds,
    required String primaryImageId,
  }) async {
    if (!imageIds.contains(primaryImageId)) {
      throw JovxApiException('IMAGE_ORDER_INVALID');
    }

    final ordered = <String>[
      primaryImageId,
      ...imageIds.where((id) => id != primaryImageId),
    ];

    final session = await _requireSession();
    await api.function(
      JovxEndpoints.storeImageUpload,
      method: 'PATCH',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'product_id': productId,
        'image_ids': ordered,
      },
    );
  }

  Map<String, dynamic> _decodeJson(String raw) {
    if (raw.trim().isEmpty) {
      return <String, dynamic>{};
    }
    try {
      final value = jsonDecode(raw);
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return {'data': value};
    } catch (_) {
      return {'raw': raw};
    }
  }

  String newIdempotencyKey() {
    final random = Random.secure().nextInt(0x7fffffff).toRadixString(16);
    return 'POS-${DateTime.now().microsecondsSinceEpoch}-$random';
  }

  Future<void> registerPushDevice({
    required String token,
    required String platform,
    required String appVersion,
    String locale = 'ar',
  }) async {
    final session = await _requireSession();
    await api.rpc(
      'partner_register_push_device_v1',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {
        'p_token': token,
        'p_platform': platform,
        'p_app_version': appVersion,
        'p_locale': locale,
      },
    );
  }

  Future<void> unregisterPushDevice({required String token}) async {
    if (token.trim().isEmpty) return;
    final session = await _requireSession();
    await api.rpc(
      'partner_unregister_push_device_v1',
      session: session,
      sessionRole: JovxSessionRole.partner,
      body: {'p_token': token},
    );
  }

  Future<void> logout() => sessions.clearPartner();
}
