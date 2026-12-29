import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/admin_config.dart';
import '../diagnostics/admin_performance_telemetry.dart';
import '../storage/admin_session_store.dart';

class AdminApiException implements Exception {
  final String code;
  final int? status;
  final Map<String, dynamic> data;

  const AdminApiException(this.code, {this.status, this.data = const {}});

  @override
  String toString() => 'AdminApiException($code, status=$status)';
}

class AdminApi {
  final http.Client client;
  final AdminSessionStore sessions;
  Future<AdminSession>? _refreshing;

  AdminApi({http.Client? client, AdminSessionStore? sessions})
    : client = client ?? http.Client(),
      sessions = sessions ?? AdminSessionStore();

  Future<Map<String, dynamic>> function(
    String name, {
    String method = 'GET',
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool retry401 = true,
  }) async {
    final performanceStopwatch = Stopwatch()..start();
    AdminSession? session;
    if (auth) {
      session = await sessions.read();
      if (session == null)
        throw const AdminApiException('AUTH_REQUIRED', status: 401);
      if (session.expiringSoon) session = await refresh(session);
    }

    final uri = Uri.parse(
      '${AdminConfig.functionBase}/$name',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);

    final headers = <String, String>{
      'apikey': AdminConfig.publishableKey,
      'Content-Type': 'application/json',
    };
    if (auth && session != null) {
      headers['Authorization'] = 'Bearer ${session.accessToken}';
    }

    http.Response response;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      response = switch (method.toUpperCase()) {
        'GET' =>
          await client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15)),
        'POST' =>
          await client
              .post(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 15)),
        'PATCH' =>
          await client
              .patch(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 15)),
        'DELETE' =>
          await client
              .delete(uri, headers: headers, body: encoded)
              .timeout(const Duration(seconds: 15)),
        _ => throw AdminApiException(
          'METHOD_UNSUPPORTED',
          data: {'method': method},
        ),
      };
      AdminPerformanceTelemetry.recordNetwork(
        method: method,
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        status: response.statusCode,
      );
    } on TimeoutException {
      AdminPerformanceTelemetry.recordNetwork(
        method: method,
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        error: 'NETWORK_TIMEOUT',
      );
      throw const AdminApiException('NETWORK_TIMEOUT');
    } on http.ClientException catch (error) {
      AdminPerformanceTelemetry.recordNetwork(
        method: method,
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        error: 'NETWORK_ERROR',
      );
      throw AdminApiException(
        'NETWORK_ERROR',
        data: {'message': error.message},
      );
    }

    final data = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) return data;

    if (auth && response.statusCode == 401 && retry401 && session != null) {
      try {
        await refresh(session);
      } on AdminApiException catch (error) {
        if (_refreshFailureInvalidatesSession(error)) {
          await sessions.clearIfCurrent(session);
        }
        rethrow;
      }
      return function(
        name,
        method: method,
        body: body,
        query: query,
        auth: auth,
        retry401: false,
      );
    }

    throw AdminApiException(
      (data['error'] ?? data['code'] ?? 'HTTP_${response.statusCode}')
          .toString(),
      status: response.statusCode,
      data: data,
    );
  }

  Future<Map<String, dynamic>> multipartFunction(
    String name, {
    required String filePath,
    required Map<String, String> fields,
    String fileField = 'source',
    bool retry401 = true,
  }) async {
    final performanceStopwatch = Stopwatch()..start();
    var session = await sessions.read();
    if (session == null) {
      throw const AdminApiException('AUTH_REQUIRED', status: 401);
    }
    if (session.expiringSoon) {
      session = await refresh(session);
    }

    final file = File(filePath);
    if (!await file.exists()) {
      throw const AdminApiException('IMAGE_FILE_NOT_FOUND');
    }

    final uri = Uri.parse('${AdminConfig.functionBase}/$name');
    final request = http.MultipartRequest('POST', uri)
      ..headers['apikey'] = AdminConfig.publishableKey
      ..headers['Authorization'] = 'Bearer ${session.accessToken}'
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath(fileField, file.path));

    http.StreamedResponse streamed;
    try {
      streamed = await client
          .send(request)
          .timeout(const Duration(seconds: 40));
      AdminPerformanceTelemetry.recordNetwork(
        method: 'POST_MULTIPART',
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        status: streamed.statusCode,
      );
    } on TimeoutException {
      AdminPerformanceTelemetry.recordNetwork(
        method: 'POST_MULTIPART',
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        error: 'NETWORK_TIMEOUT',
      );
      throw const AdminApiException('NETWORK_TIMEOUT');
    } on http.ClientException catch (error) {
      AdminPerformanceTelemetry.recordNetwork(
        method: 'POST_MULTIPART',
        target: name,
        durationMs: performanceStopwatch.elapsedMilliseconds,
        error: 'NETWORK_ERROR',
      );
      throw AdminApiException(
        'NETWORK_ERROR',
        data: {'message': error.message},
      );
    }

    final raw = await streamed.stream.bytesToString();
    final data = _decode(raw);

    if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
      return data;
    }

    if (streamed.statusCode == 401 && retry401) {
      try {
        await refresh(session);
      } on AdminApiException catch (error) {
        if (_refreshFailureInvalidatesSession(error)) {
          await sessions.clearIfCurrent(session);
        }
        rethrow;
      }
      return multipartFunction(
        name,
        filePath: filePath,
        fields: fields,
        fileField: fileField,
        retry401: false,
      );
    }

    throw AdminApiException(
      (data['error'] ?? data['code'] ?? 'HTTP_${streamed.statusCode}')
          .toString(),
      status: streamed.statusCode,
      data: data,
    );
  }

  Future<AdminSession> refresh(AdminSession current) async {
    final latest = sessions.current;
    if (latest == null) throw const AdminApiException('AUTH_REQUIRED', status: 401);
    if (!identical(latest, current)) return latest;
    final running = _refreshing;
    if (running != null) return running;
    final future = _refreshNow(current);
    _refreshing = future;
    try {
      return await future;
    } on AdminApiException catch (error) {
      if (isDefinitiveSessionFailure(error)) await sessions.clearIfCurrent(current);
      rethrow;
    } finally {
      _refreshing = null;
    }
  }

  Future<AdminSession> _refreshNow(AdminSession current) async {
    final uri = Uri.parse(
      '${AdminConfig.supabaseUrl}/auth/v1/token',
    ).replace(queryParameters: {'grant_type': 'refresh_token'});
    http.Response response;
    try {
      response = await client
          .post(
            uri,
            headers: {
              'apikey': AdminConfig.publishableKey,
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'refresh_token': current.refreshToken}),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AdminApiException('NETWORK_TIMEOUT');
    }

    final data = _decode(response.body);
    if (!sessions.isCurrent(current)) {
      throw const AdminApiException('SESSION_CHANGED');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AdminApiException(
        (data['error_code'] ?? data['error'] ?? 'SESSION_REFRESH_FAILED')
            .toString(),
        status: response.statusCode,
        data: data,
      );
    }

    final session = AdminSession.fromJson(data);
    if (!session.isValid)
      throw const AdminApiException('SESSION_REFRESH_INVALID');
    if (!await sessions.replaceIfCurrent(current, session)) {
      throw const AdminApiException('SESSION_CHANGED');
    }
    return session;
  }

  bool _refreshFailureInvalidatesSession(AdminApiException error) =>
      isDefinitiveSessionFailure(error);

  Map<String, dynamic> _decode(String raw) {
    if (raw.trim().isEmpty) return <String, dynamic>{};
    try {
      final value = jsonDecode(raw);
      if (value is Map) return Map<String, dynamic>.from(value);
      return {'data': value};
    } catch (_) {
      return {'raw': raw};
    }
  }
}

bool isDefinitiveSessionFailure(AdminApiException error) => const {
  'refresh_token_not_found', 'refresh_token_already_used',
  'session_not_found', 'session_expired', 'user_banned', 'user_not_found',
  'ADMIN_ACCESS_DENIED', 'ADMIN_IDENTITY_MISMATCH',
}.contains(error.code);

/// A screen that still asks the old server, where nobody is signed in any more.
const adminScreenNotMovedText = 'هذه الشاشة لم تُنقل إلى الخادم الجديد بعد.';

String adminErrorText(AdminApiException error) {
  return switch (error.code) {
    'invalid_credentials' ||
    'INVALID_CREDENTIALS' => 'بيانات الدخول غير صحيحة.',
    'FAMILY_ONLY_PRIMARY_CAN_MANAGE' =>
      'إضافة العائلة متاحة للعضوية الأساسية الفعالة فقط.',
    'FAMILY_SLOTS_FULL' => 'اكتمل عدد أفراد العائلة المتاح لهذه العضوية.',
    'FAMILY_INVITE_BUSY' => 'يجري تفعيل دعوة هذا الفرد. حاول لاحقًا.',
    'FAMILY_INVITE_EXISTS' => 'هذا الفرد مرتبط بالعائلة بالفعل.',
    'FAMILY_PHONE_ALREADY_REGISTERED' =>
      'رقم الهاتف مسجل مسبقًا. استخدم رقم الفرد الصحيح.',
    'FAMILY_INVITE_FIELDS_REQUIRED' =>
      'تحقق من الاسم ورقم الهاتف وصلة القرابة.',
    'MEMBERS_OPERATION_FAILED' => 'تعذر إكمال عملية العضوية. حاول مرة أخرى.',
    'INVALID_FILTER' => 'تحقق من البحث أو التصفية.',
    'account_locked' ||
    'ACCOUNT_LOCKED' => 'الحساب مقفل مؤقتًا بسبب محاولات دخول متكررة.',
    'ADMIN_ACCESS_DENIED' ||
    'ADMIN_ROLE_FORBIDDEN' ||
    'FORBIDDEN' => 'هذا الحساب لا يملك الصلاحية المطلوبة.',
    'SUPER_ADMIN_REQUIRED' ||
    'JOVX_SUPER_ADMIN_REQUIRED' => 'تفعيل قنوات النقاط متاح للمدير الأعلى فقط.',
    'JOVX_POINTS_V2_ACK_REQUIRED' =>
      'يجب تأكيد اعتماد اقتصاد النقاط V2 قبل التفعيل.',
    'JOVX_POINTS_ECONOMY_DISABLED' =>
      'فعّل نظام النقاط العام واحفظه قبل تشغيل أي قناة.',
    'JOVX_STORE_HANDOFF_GATE_REQUIRED' =>
      'لا يمكن تفعيل نقاط المتجر قبل اجتياز بوابة إثبات التسليم.',
    'JOVX_POINTS_REWARD_INVENTORY_REQUIRED' =>
      'أضف منتج مكافأة منشورًا ومتوفر المخزون قبل تفعيل الاستبدال.',
    'POINTS_PROMOTIONS_DEFERRED' =>
      'الحملات والمهمات مؤجلة حتى ترحيلها إلى وحدة V2.',
    'INVALID_SESSION' => 'انتهت جلسة الإدارة. سجّل الدخول من جديد.',
    // Sign-in moved to the Spring server (2026-12-04): a legacy function has
    // no session any more until its screen migrates.
    'AUTH_REQUIRED' => adminScreenNotMovedText,
    'NETWORK_TIMEOUT' => 'انتهت مهلة الاتصال. حاول مرة أخرى.',
    'NETWORK_ERROR' => 'تعذر الاتصال بالشبكة.',
    'JOVX_HANDOFF_CODE_REQUIRED' || 'JOVX_HANDOFF_PROOF_REQUIRED' =>
      'اطلب رمز التسليم من العضو قبل إكمال الطلب.',
    'JOVX_HANDOFF_CODE_INVALID' => 'رمز التسليم غير صحيح.',
    'JOVX_HANDOFF_CODE_EXPIRED' =>
      'انتهت صلاحية رمز التسليم. اطلب من العضو إنشاء رمز جديد.',
    'JOVX_HANDOFF_CODE_LOCKED' =>
      'تم إيقاف الرمز بعد محاولات خاطئة. اطلب رمزًا جديدًا.',
    'JOVX_HANDOFF_CODE_CONSUMED' => 'استُخدم رمز التسليم مسبقًا.',
    'JOVX_DELIVERY_MANAGED_BY_COURIER' =>
      'هذا طلب سابق تديره خدمة خارج لوحة الإدارة الحالية.',
    'GROCERY_PICKUP_ADDRESS_INVALID' =>
      'تحقق من عنوان وهاتف وإحداثيات نقطة استلام دكان الحارة.',
    'GROCERY_PICKUP_ADDRESS_SAVE_FAILED' => 'تعذر حفظ نقطة استلام دكان الحارة.',
    'CAMPAIGN_INVALID' => 'تحقق من اسم الحملة وتاريخ البداية والنهاية.',
    'CAMPAIGN_NOT_FOUND' => 'الحملة غير موجودة أو تم تعديلها من جهاز آخر.',
    'DEFAULT_CAMPAIGN_USE_PROGRAM_TOGGLE' =>
      'الجوائز اليومية تتحكم بها من مفتاح تشغيل النظام.',
    'REWARD_INVALID' => 'تحقق من بيانات الجائزة والكمية وفرصة الفوز.',
    'FALLBACK_MUST_BE_UNLIMITED_POINTS' =>
      'الجائزة الاحتياطية يجب أن تكون نقاطًا غير محدودة.',
    'QUANTITY_BELOW_ALLOCATED' =>
      'لا يمكن جعل الكمية أقل من الجوائز التي تم توزيعها.',
    'CAMPAIGN_NEEDS_ACTIVE_REWARD' =>
      'أضف جائزة مفعلة واحدة على الأقل قبل تشغيل الحملة.',
    'PROGRAM_NOT_READY' => 'جهّز الجائزة الاحتياطية أولًا قبل تشغيل النظام.',
    'FALLBACK_PROTECTED' => 'لا يمكن إيقاف الجائزة الاحتياطية قبل اختيار بديل.',
    'FALLBACK_REPLACEMENT_REQUIRED' =>
      'اختر جائزة احتياطية بديلة قبل إزالة الحالية.',
    'DEFAULT_CAMPAIGN_LOCKED' =>
      'الجوائز اليومية الأساسية تُدار من شاشة الجوائز.',
    'JOVX_MEMBERSHIP_EXPIRED' =>
      'انتهت العضوية. استخدم طلب التجديد لإضافة مدة.',
    'JOVX_RENEWAL_QUOTE_CHANGED' =>
      'تغيّرت بيانات العضوية. ارفض الطلب القديم واطلب من العضو تحديث طلبه.',
    'JOVX_RENEWAL_NOT_ALLOWED' => 'لا يمكن التجديد بحالة العضوية الحالية.',
    'JOVX_RENEWAL_ALREADY_REVIEWED' => 'تمت مراجعة الطلب مسبقًا. حدّث القائمة.',
    'JOVX_PAYMENT_CONFIRMATION_REQUIRED' =>
      'أكد تحصيل القيمة قبل اعتماد التجديد.',
    'JOVX_REVIEW_REASON_REQUIRED' => 'اكتب سبب رفض الطلب.',
    'JOVX_MEMBERSHIP_TRANSITION_INVALID' =>
      'هذا التغيير غير متاح. التفعيل والتجديد وفك الإيقاف إجراءات منفصلة.',
    'JOVX_RENEWAL_OR_STATUS_ACTION_REQUIRED' =>
      'العضوية موجودة. استخدم التجديد أو فك الإيقاف حسب حالتها.',
    'MEMBERSHIP_STATUS_FAILED' ||
    'JOVX_RENEWAL_FAILED' ||
    'JOVX_RENEWAL_UNAVAILABLE' =>
      'تعذر تأكيد العملية. حدّث الحالة قبل إعادة المحاولة.',
    'MEMBERSHIP_EXPIRED' => 'لا يمكن إعادة تفعيل عضوية منتهية.',
    'INVALID_PHONE' => 'أدخل رقم هاتف صحيح للشريك.',
    'TEMP_PIN_MUST_BE_6_DIGITS' => 'الرمز السري المؤقت يجب أن يكون 6 أرقام.',
    'TEMP_PIN_TOO_WEAK' =>
      'اختر رمزًا سريًا مؤقتًا أقوى وتجنب الأرقام المتكررة أو المتسلسلة.',
    'PHONE_ALREADY_HAS_ACCOUNT' => 'رقم الهاتف مرتبط بحساب موجود مسبقًا.',
    'PARTNER_CREATE_FAILED' => 'تعذر إنشاء الشريك.',
    'PARTNER_CREATE_PERMISSION_REQUIRED' =>
      'إنشاء شريك جديد يحتاج صلاحية مدير أو مدير عام.',
    'PARTNER_EDIT_PERMISSION_REQUIRED' => 'لا تملك صلاحية تعديل بيانات الشريك.',
    'PARTNER_STATUS_PERMISSION_REQUIRED' =>
      'تغيير حالة الشريك يحتاج صلاحية مدير أو مدير عام.',
    'PARTNER_TERMINATION_SUPER_ADMIN_REQUIRED' =>
      'إنهاء الشراكة أو إعادة فتح شريك منتهي متاح للمدير العام فقط.',
    'PARTNER_BRANCH_PERMISSION_REQUIRED' => 'لا تملك صلاحية إدارة فروع الشريك.',
    'PARTNER_OFFER_PERMISSION_REQUIRED' => 'لا تملك صلاحية إدارة عروض الشريك.',
    'PARTNER_STAFF_INVITE_PERMISSION_REQUIRED' =>
      'لا تملك صلاحية إنشاء أو إلغاء دعوات موظفي الشريك.',
    'PARTNER_OWNER_INVITE_PERMISSION_REQUIRED' =>
      'دعوة مالك جديد تحتاج صلاحية مدير أو مدير عام.',
    'PARTNER_STAFF_MANAGEMENT_PERMISSION_REQUIRED' =>
      'تعديل أدوار أو حالة أو هاتف موظفي الشريك يحتاج صلاحية مدير أو مدير عام.',
    'PARTNER_STORE_PERMISSION_REQUIRED' =>
      'لا تملك صلاحية تعديل إعدادات متجر الشريك.',
    'INVALID_NAME' || 'NAME_REQUIRED' => 'أدخل اسم شريك صحيح.',
    'INVALID_DISCOUNT' => 'الخصم يجب أن يكون بين 0 و100%.',
    'INVALID_WHATSAPP' => 'أدخل رقم واتساب صحيح.',
    'INVALID_URL' => 'تحقق من رابط التواصل أو الموقع الإلكتروني.',
    'INVALID_STATUS' => 'حالة الشريك أو الفرع غير صالحة.',
    'INVALID_BRANCH' => 'تحقق من بيانات الفرع.',
    'INVALID_LATITUDE' || 'INVALID_LONGITUDE' => 'إحداثيات الموقع غير صالحة.',
    'PARTNER_UPDATE_FAILED' ||
    'PARTNER_PROFILE_UPDATE_FAILED' => 'تعذر حفظ بيانات الشريك.',
    'PARTNER_RELATIONS_QUERY_FAILED' =>
      'تعذر تحميل تفاصيل الشركاء المرتبطة. حاول التحديث.',
    'PARTNER_METRICS_QUERY_FAILED' => 'تعذر تحميل إحصائيات الشريك.',
    'PARTNER_ACTIVITY_QUERY_FAILED' => 'تعذر تحميل سجل نشاط الشريك.',
    'PARTNER_TERMINATION_ADMIN_REQUIRED' =>
      'إنهاء الشراكة أو إعادة فتح شريك منتهي متاح للمدير فقط.',
    'PARTNER_NOT_FOUND' => 'الشريك غير موجود أو تم حذفه من مصدر آخر.',
    'INVALID_BENEFIT_TYPE' => 'نوع ميزة الشريك غير صالح.',
    'BENEFIT_DESCRIPTION_REQUIRED' => 'اكتب وصف الميزة الخاصة بالشريك.',
    'INVALID_SORT_ORDER' => 'ترتيب ظهور الشريك غير صالح.',
    'BRANCH_REQUIRED' => 'الفرع المطلوب غير محدد.',
    'BRANCH_UPDATE_FAILED' ||
    'PARTNER_BRANCH_UPDATE_FAILED' => 'تعذر حفظ بيانات الفرع.',
    'PARTNER_IMAGE_TOO_LARGE' => 'الصورة أكبر من الحد المسموح. اختر صورة أصغر.',
    'PARTNER_IMAGE_JPEG_REQUIRED' ||
    'PARTNER_IMAGE_INVALID' ||
    'PARTNER_IMAGE_INVALID_BASE64' => 'تعذر تجهيز الصورة. اختر صورة أخرى.',
    'PARTNER_IMAGE_UPLOAD_FAILED' ||
    'PARTNER_IMAGE_UPDATE_FAILED' ||
    'PARTNER_IMAGE_URL_FAILED' => 'تعذر رفع صورة الشريك.',
    'BRANCH_CREATE_FAILED' => 'تعذر إنشاء الفرع الأول.',
    'AUTH_CREATE_FAILED' ||
    'AUTH_ACCOUNT_CREATE_FAILED' => 'تعذر إنشاء حساب دخول الشريك.',
    'STAFF_ASSIGN_FAILED' => 'تم إنشاء الشريك لكن تعذر ربط حساب المالك.',
    'STAFF_NOT_FOUND' => 'حساب موظف الشريك غير موجود.',
    'INVALID_ROLE' => 'دور الموظف غير صالح.',
    'LAST_ACTIVE_OWNER' =>
      'لا يمكن إزالة أو تعطيل آخر مالك فعال للشريك. أضف مالكًا آخر أولًا.',
    'STAFF_UPDATE_FAILED' => 'تعذر تحديث بيانات موظف الشريك.',
    'STAFF_AUTH_ACCOUNT_NOT_FOUND' => 'تعذر العثور على حساب دخول الموظف.',
    'STAFF_PHONE_UPDATE_FAILED' => 'تعذر تغيير رقم دخول الموظف.',
    'STAFF_PIN_RESET_FAILED' => 'تعذر إعادة تعيين الرمز السري للموظف.',
    'STAFF_PIN_RESET_ADMIN_REQUIRED' ||
    'STAFF_PIN_RESET_SUPER_ADMIN_REQUIRED' =>
      'إعادة تعيين الرمز السري لموظفي الشريك متاحة للمدير العام فقط.',
    'STAFF_INVITE_NOT_FOUND' => 'دعوة الموظف غير موجودة.',
    'STAFF_INVITE_NOT_ACTIVE' => 'هذه الدعوة لم تعد فعالة.',
    'STAFF_INVITE_REVOKE_FAILED' => 'تعذر إلغاء دعوة الموظف.',
    'STAFF_INVITE_FAILED' => 'تعذر إنشاء دعوة الموظف.',
    'INVALID_OFFER' => 'تحقق من بيانات العرض.',
    'OFFER_NOT_FOUND' => 'العرض غير موجود أو تم حذفه.',
    'OFFER_VERSION_CONFLICT' =>
      'تم تعديل العرض من جهاز آخر. حدّث الصفحة وحاول مجددًا.',
    'OFFER_CREATE_FAILED' => 'تعذر إنشاء العرض.',
    'OFFER_UPDATE_FAILED' => 'تعذر حفظ تعديلات العرض.',
    'INVALID_USAGE_LIMIT' => 'عدد مرات استخدام العرض غير صالح.',
    'INVALID_OFFER_DATE' ||
    'INVALID_OFFER_DATE_RANGE' => 'تحقق من تاريخ بداية ونهاية العرض.',
    'INVALID_PLAN_CODE' => 'خطة العضوية المحددة للعرض غير صالحة.',
    'PARTNER_STORE_NOT_FOUND' => 'لا يوجد متجر مربوط بهذا الشريك.',
    'PARTNER_STORE_CREATE_FAILED' => 'تعذر تفعيل متجر الشريك.',
    'PARTNER_STORE_UPDATE_FAILED' => 'تعذر حفظ إعدادات متجر الشريك.',
    'PARTNER_STORE_FEE_INVALID' => 'إعدادات تسليم المتجر غير صالحة.',
    'PARTNER_STORE_ETA_INVALID' => 'مدة التجهيز غير صالحة.',
    'CARD_REQUEST_NOT_FOUND' => 'الطلب غير موجود. حدّث القائمة.',
    'CARD_REQUEST_NOT_PENDING' => 'تمت مراجعة هذا الطلب مسبقًا. حدّث القائمة.',
    'CARD_UNAVAILABLE' => 'البطاقة موقوفة أو مرتبطة بحساب آخر؛ لا يمكن اعتماد الطلب.',
    'CARD_ALREADY_CLAIMED' => 'البطاقة مرتبطة بعضوية بالفعل. حدّث القائمة.',
    'CARD_REQUESTS_QUERY_FAILED' => 'تعذر تحميل طلبات البطاقات. أعد المحاولة.',
    'CARD_REGISTRATION_ADMIN_ONLY' => 'سجّل البطاقة مباشرة من قسم البطاقات؛ مسار طلب الدخول القديم متوقف.',
    'CARD_BARCODE_INVALID' => 'هذا الرمز لا يصلح كبطاقة دائمة. امسح الباركود المطبوع على البطاقة.',
    'CARD_BARCODE_REQUIRED' => 'امسح باركود البطاقة أو أدخل الكود.',
    'CARD_BARCODE_TOO_SHORT' => 'الباركود أقصر من الحد المقبول.',
    'PLAN_UNAVAILABLE' => 'الخطة غير متاحة.',
    'REVIEW_REASON_REQUIRED' => 'اكتب سبب الرفض بوضوح.',
    'APPLICATION_NOT_PENDING' => 'طلب العضوية لم يعد بانتظار المراجعة.',
    'APPLICATION_ID_AND_NOTE_REQUIRED' => 'اكتب سبب الرفض بوضوح.',
    'PRODUCT_FIELDS_REQUIRED' => 'أكمل اسم المنتج والكود والسعر والبائع.',
    'POINTS_PRICE_REQUIRED' => 'أدخل سعرًا صحيحًا بالنقاط لمنتج المكافأة.',
    'POINTS_REWARD_FULFILLMENT_INVALID' =>
      'مكافآت النقاط تدعم الاستلام أو التسليم الرقمي فقط في هذا الإصدار.',
    'PRODUCT_CODE_INVALID' => 'كود المنتج غير صالح.',
    'PRODUCT_FULFILLMENT_INVALID' => 'طريقة التسليم غير صالحة.',
    'GROCERY_STORE_NOT_FOUND' => 'تعذر العثور على دكان الحارة في النظام.',
    'GROCERY_LAUNCH_NOT_READY' =>
      'دكان الحارة غير جاهز لاستقبال الطلبات بعد. أكمل قائمة الجاهزية أولًا.',
    'GROCERY_PRODUCT_STATUS_INVALID' => 'حالة المنتج غير صالحة.',
    'GROCERY_UNIT_INVALID' => 'وحدة قياس المنتج غير صالحة لطريقة البيع.',
    'GROCERY_CATEGORY_INVALID' => 'التصنيف غير صالح أو لا يتبع دكان الحارة.',
    'GROCERY_PRODUCT_FIELDS_REQUIRED' => 'أكمل اسم المنتج وSKU والتصنيف.',
    'GROCERY_PRODUCT_SAVE_FAILED' => 'تعذر حفظ منتج دكان الحارة.',
    'GROCERY_ACTIVE_PRODUCT_PRICE_REQUIRED' =>
      'لا يمكن تفعيل المنتج قبل إضافة سعر بيع عادي أكبر من صفر.',
    'GROCERY_PRODUCT_NOT_FOUND' => 'تعذر العثور على المنتج داخل دكان الحارة.',
    'GROCERY_IMAGE_INVALID' =>
      'الصورة غير صالحة. اختر صورة جديدة وحاول مجددًا.',
    'GROCERY_IMAGE_TOO_LARGE' =>
      'حجم الصورة أكبر من الحد المسموح. أعد قصها ثم حاول مجددًا.',
    'GROCERY_IMAGE_UPLOAD_FAILED' => 'تعذر رفع صورة المنتج.',
    'GROCERY_IMAGE_SAVE_FAILED' =>
      'تم رفع الصورة لكن تعذر ربطها بالمنتج. لم يتم اعتماد التغيير.',
    'GROCERY_IMAGE_DELETE_FAILED' => 'تعذر حذف صورة المنتج.',
    'GROCERY_PRICE_INVALID' =>
      'السعر العادي يجب أن يكون أكبر من صفر، وسعر العضو لا يجوز أن يتجاوزه.',
    'GROCERY_PRICE_SAVE_FAILED' => 'تعذر حفظ السعر.',
    'GROCERY_SUPPLIER_NAME_REQUIRED' => 'أدخل اسم المورد.',
    'GROCERY_SUPPLIER_SAVE_FAILED' => 'تعذر حفظ المورد.',
    'GROCERY_PURCHASE_FIELDS_REQUIRED' ||
    'GROCERY_PURCHASE_ITEMS_REQUIRED' => 'أكمل المورد وأصناف أمر الشراء.',
    'GROCERY_PURCHASE_CREATE_FAILED' ||
    'GROCERY_PURCHASE_ITEMS_FAILED' => 'تعذر إنشاء أمر الشراء.',
    'GROCERY_RECEIVE_FIELDS_INVALID' =>
      'تحقق من المنتج والكمية وتكلفة الاستلام.',
    'GROCERY_RECEIVE_FAILED' =>
      'تعذر إدخال البضاعة إلى المخزون. تحقق من الصلاحية والكمية.',
    'GROCERY_WASTE_FIELDS_INVALID' => 'تحقق من المنتج والكمية وسبب الهدر.',
    'GROCERY_WASTE_SAVE_FAILED' =>
      'تعذر تسجيل الهدر. تأكد أن الكمية متاحة بالمخزون.',
    'GROCERY_WASTE_EXCEEDS_AVAILABLE' => 'كمية الهدر أكبر من المخزون المتاح.',
    'PRODUCT_CODE_EXISTS' =>
      'كود المنتج مستخدم. اختر كوداً آخر أو اتركه فارغاً لتوليده تلقائياً.',
    'PRODUCT_STOCK_NOT_ZERO' =>
      'لا يمكن حذف المنتج وله مخزون. راجع الكمية من المخزون والسجل أولاً.',
    'PRODUCT_OPEN_ORDERS' => 'لا يمكن حذف المنتج قبل إنهاء طلباته الحالية.',
    'PRODUCT_REMOVED' => 'حُذف هذا المنتج. حدّث قائمة المنتجات.',
    'CATEGORY_TARGET_REQUIRED' =>
      'اختر تصنيفاً بديلاً مختلفاً لنقل المنتجات إليه.',
    'CATALOG_DELETE_FAILED' => 'تعذر الحذف. حدّث الصفحة وحاول مجدداً.',
    'PRODUCT_SAVE_FAILED' => 'تعذر حفظ المنتج.',
    'IMAGE_FILE_NOT_FOUND' => 'ملف الصورة غير موجود.',
    'IMAGE_CONTENT_INVALID' => 'صيغة الصورة غير مدعومة.',
    'IMAGE_LIMIT_REACHED' => 'الحد الأقصى 6 صور لكل منتج.',
    'IMAGE_UPLOAD_FAILED' => 'فشل رفع الصورة.',
    'JOVX_PARTNER_ADMIN_INTERVENTION_REASON_REQUIRED' =>
      'هذا طلب شريك. التنفيذ من حساب الشريك، أو استخدم التدخل الإداري مع تسجيل السبب.',
    'IMAGE_NOT_AUTHORIZED' => 'لا تملك صلاحية تعديل هذه الصورة.',
    'ADS_CREATE_RESPONSE_INVALID' => 'استجابة إنشاء الفيديو غير مكتملة. حدّث القائمة قبل المحاولة مجددًا.',
    'MEDIA_UPLOAD_FAILED' => 'تعذر رفع الملف. أعد المحاولة من بطاقة المسودة.',
    'MEDIA_CONTENT_INVALID' => 'اختر فيديو MP4 حتى 20 MB أو صورة بصيغة مدعومة.',
    'ADS_VIDEO_REQUIRED' || 'ADS_REWARDED_VIDEO_REQUIRED' => 'أكمل رفع الفيديو قبل تشغيله.',
    'ADS_ADVERTISER_REQUIRED' => 'أدخل اسم المعلن.',
    'ADS_FIELDS_INVALID' => 'أكمل بيانات الحملة المطلوبة.',
    'ADS_PLACEMENT_DISABLED' => 'هذه المساحة الإعلانية متوقفة حاليًا.',
    'ADS_CAMPAIGN_NOT_FOUND' => 'الحملة الإعلانية غير موجودة.',
    'ADS_CREATIVE_REQUIRED' => 'أضف مادة إعلانية قبل تشغيل الحملة.',
    'ADS_IMAGE_REQUIRED' => 'هذا النوع من الحملات يحتاج صورة قبل التشغيل.',
    'ADS_CAMPAIGN_EXPIRED' => 'انتهت مدة الحملة ولا يمكن تشغيلها.',
    'ADS_SPOTLIGHT_CONFLICT' =>
      'يوجد Home Spotlight نشط ومتداخل مع هذه الفترة.',
    'ADS_PLACEMENT_TYPE_MISMATCH' =>
      'نوع الحملة لا يتوافق مع المساحة الإعلانية.',
    'ADS_DATE_INVALID' => 'تاريخ بداية أو نهاية الحملة غير صالح.',
    'ADS_PRICE_INVALID' => 'سعر الحملة غير صالح.',
    'ADS_PAYMENT_REQUIRED' => 'يجب تأكيد تحصيل قيمة الحملة قبل تشغيلها.',
    'ADS_PAYMENT_ADMIN_REQUIRED' => 'تأكيد الدفع يحتاج صلاحية إدارة.',
    'ADS_PAYMENT_STATUS_INVALID' => 'حالة الدفع غير صالحة.',
    'ADS_PAYMENT_NOT_REQUIRED' => 'هذه الحملة لا تحتاج تحصيلًا ماليًا.',
    'ADS_PAYMENT_SAVE_FAILED' => 'تعذر تحديث حالة دفع الحملة.',
    'ADS_PLACEMENT_CAP_REACHED' =>
      'المساحة الإعلانية ممتلئة خلال هذه الفترة. غيّر المدة أو أوقف حملة متداخلة.',
    'ADS_RUNTIME_ADMIN_REQUIRED' =>
      'تشغيل أو إيقاف JOVX Ads يحتاج صلاحية إدارة.',
    'ADS_RUNTIME_SAVE_FAILED' => 'تعذر تغيير حالة تشغيل JOVX Ads.',
    'ADVERTISER_NOT_ACTIVE' => 'حساب المعلن غير فعال.',
    'PARTNER_NOT_ACTIVE' => 'لا يمكن الإعلان لشريك غير فعال.',
    'PRODUCT_NOT_PENDING_REVIEW' => 'المنتج لم يعد بانتظار المراجعة.',
    'PRODUCT_NOT_DRAFT' => 'المنتج لم يعد مسودة قابلة للمراجعة.',
    'SELLER_NOT_ACTIVE' => 'متجر الشريك غير فعال حاليًا.',
    'PRODUCT_REVIEW_FIELDS_INCOMPLETE' => 'بيانات المنتج ناقصة ولا يمكن نشره.',
    'MEMBER_PRICE_ABOVE_LIST' =>
      'سعر عضو JOVX لا يمكن أن يكون أعلى من السعر العام.',
    'SELLER_DELIVERY_DISABLED' =>
      'طريقة التسليم السابقة لهذا المنتج غير متاحة.',
    'SELLER_PICKUP_DISABLED' =>
      'المنتج يطلب الاستلام لكن الاستلام غير مفعّل لهذا المتجر.',
    'TICKET_CLOSED' => 'التذكرة مغلقة.',
    _ => error.code.replaceAll('_', ' '),
  };
}
