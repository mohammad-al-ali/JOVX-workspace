import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../core/config/jovx_config.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/storage/member_session_identity.dart';
import '../domain/partner_auth_repository.dart';
import '../domain/partner_workspace_repository.dart';
import 'api_partner_auth_repository.dart';
import 'api_partner_workspace_repository.dart';
import '../domain/partner_profile_models.dart';

class PartnerRepository {
  final JovxApi api;
  final SessionStore sessions;
  final PartnerAuthRepository? _auth;
  final PartnerWorkspaceRepository? _workspace;

  /// Sign-in, sign-out and the dashboard run on the Spring API; everything else
  /// here still calls the legacy functions with a legacy session.
  PartnerRepository({
    JovxApi? api,
    SessionStore? sessions,
    PartnerAuthRepository? auth,
    PartnerWorkspaceRepository? workspace,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore(),
        _auth = auth,
        _workspace = workspace;

  PartnerAuthRepository get auth => _auth ?? ApiPartnerAuthRepository(sessions: sessions);

  PartnerWorkspaceRepository get workspace => _workspace ?? ApiPartnerWorkspaceRepository();

  Future<StoredSession> _requireSession() async {
    final session = await sessions.readPartner();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    // A Spring partner session is never sent to the legacy functions: this call
    // belongs to a screen that has not moved to the Spring API yet.
    if (isSpringSession(session)) throw JovxApiException('FEATURE_NOT_MIGRATED');
    return session;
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

  Future<Map<String, dynamic>> weeklyActivity() async {
    final session = await _requireSession();
    final result = await api.function(JovxEndpoints.partnerStore,
      query: const {'sales':'1','activity':'1'}, method: 'GET',
      session: session, sessionRole: JovxSessionRole.partner);
    return Map<String, dynamic>.from(result['activity'] as Map);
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

  Future<void> logout() => auth.logout();
}
