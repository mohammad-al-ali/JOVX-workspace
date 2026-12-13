import '../../../core/localization/jovx_partner_auth_strings.dart';
import '../../../core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';

int _asInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _asString(dynamic value, [String fallback = '']) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

DateTime? _asDate(dynamic value) => DateTime.tryParse(value?.toString() ?? '');

String formatSyp(int value) => JovxCurrency.formatWithUnit(value);

String formatDiscountBps(int bps) {
  final percent = bps / 100;
  return percent == percent.roundToDouble()
      ? '${percent.toInt()}%'
      : '${percent.toStringAsFixed(2)}%';
}

class PartnerAssignment {
  final String staffId;
  final String role;
  final String partnerId;
  final String partnerName;
  final int defaultDiscountBps;
  final String branchId;
  final String branchName;

  const PartnerAssignment({
    required this.staffId,
    required this.role,
    required this.partnerId,
    required this.partnerName,
    required this.defaultDiscountBps,
    required this.branchId,
    required this.branchName,
  });

  factory PartnerAssignment.fromJson(Map<String, dynamic> json) {
    final partner = _asMap(json['partner']);
    final branch = _asMap(json['branch']);
    return PartnerAssignment(
      staffId: _asString(json['staff_id']),
      role: _asString(json['role'], 'staff'),
      partnerId: _asString(partner['id']),
      partnerName: _asString(partner['name'], 'شريك JOVX'),
      defaultDiscountBps: _asInt(partner['default_discount_bps']),
      branchId: _asString(branch['id']),
      branchName: _asString(branch['name'], 'الفرع'),
    );
  }
}

class PartnerTransaction {
  final String id;
  final String memberName;
  final String memberNumber;
  final String branchName;
  final String status;
  final int grossSyp;
  final int discountSyp;
  final int netSyp;
  final int discountBps;
  final DateTime? confirmedAt;

  const PartnerTransaction({
    required this.id,
    required this.memberName,
    required this.memberNumber,
    required this.branchName,
    required this.status,
    required this.grossSyp,
    required this.discountSyp,
    required this.netSyp,
    required this.discountBps,
    required this.confirmedAt,
  });

  bool get isReversed => status == 'reversed';

  factory PartnerTransaction.fromJson(Map<String, dynamic> json) {
    return PartnerTransaction(
      id: _asString(json['id']),
      memberName: _asString(json['member_name'], 'عضو JOVX'),
      memberNumber: _asString(json['member_number']),
      branchName: _asString(json['branch_name']),
      status: _asString(json['status'], 'confirmed'),
      grossSyp: _asInt(json['gross_syp']),
      discountSyp: _asInt(json['discount_syp']),
      netSyp: _asInt(json['net_syp']),
      discountBps: _asInt(json['discount_bps']),
      confirmedAt: _asDate(json['confirmed_at']),
    );
  }
}

class PartnerMe {
  final PartnerAssignment assignment;
  final List<PartnerTransaction> recentTransactions;

  const PartnerMe({
    required this.assignment,
    required this.recentTransactions,
  });

  factory PartnerMe.fromJson(Map<String, dynamic> json) {
    final rawAssignment = _asMap(
      json['active_assignment'] ??
          ((json['assignments'] is List && (json['assignments'] as List).isNotEmpty)
              ? (json['assignments'] as List).first
              : null),
    );
    if (rawAssignment.isEmpty) {
      throw JovxApiException('PARTNER_ACCESS_NOT_ASSIGNED');
    }
    final rawTransactions = json['recent_transactions'] is List
        ? json['recent_transactions'] as List
        : const [];
    return PartnerMe(
      assignment: PartnerAssignment.fromJson(rawAssignment),
      recentTransactions: rawTransactions
          .whereType<Map>()
          .map((e) => PartnerTransaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }
}

class PartnerBusinessStats {
  final int visitsCount;
  final int uniqueMembers;
  final int grossTotalSyp;
  final int savingsTotalSyp;
  final int monthVisitsCount;
  final int monthUniqueMembers;
  final int monthGrossSyp;
  final int monthSavingsSyp;

  const PartnerBusinessStats({
    required this.visitsCount,
    required this.uniqueMembers,
    required this.grossTotalSyp,
    required this.savingsTotalSyp,
    required this.monthVisitsCount,
    required this.monthUniqueMembers,
    required this.monthGrossSyp,
    required this.monthSavingsSyp,
  });

  const PartnerBusinessStats.empty()
      : visitsCount = 0,
        uniqueMembers = 0,
        grossTotalSyp = 0,
        savingsTotalSyp = 0,
        monthVisitsCount = 0,
        monthUniqueMembers = 0,
        monthGrossSyp = 0,
        monthSavingsSyp = 0;

  factory PartnerBusinessStats.fromRows(dynamic rows, String partnerId) {
    if (rows is! List || rows.isEmpty || partnerId.isEmpty) {
      return const PartnerBusinessStats.empty();
    }
    Map<String, dynamic>? selected;
    for (final row in rows) {
      if (row is! Map) continue;
      final mapped = Map<String, dynamic>.from(row);
      if (_asString(mapped['partner_id']) == partnerId) {
        selected = mapped;
        break;
      }
    }
    if (selected == null) return const PartnerBusinessStats.empty();
    return PartnerBusinessStats(
      visitsCount: _asInt(selected['visits_count']),
      uniqueMembers: _asInt(selected['unique_members']),
      grossTotalSyp: _asInt(selected['gross_total_syp']),
      savingsTotalSyp: _asInt(selected['savings_total_syp']),
      monthVisitsCount: _asInt(selected['month_visits_count']),
      monthUniqueMembers: _asInt(selected['month_unique_members']),
      monthGrossSyp: _asInt(selected['month_gross_syp']),
      monthSavingsSyp: _asInt(selected['month_savings_syp']),
    );
  }
}

class PartnerDashboardData {
  final PartnerMe me;
  final PartnerBusinessStats stats;

  final bool statsAvailable;

  const PartnerDashboardData({required this.me, required this.stats, this.statsAvailable = true});
}

class ScannedMember {
  final String fullName;
  final String memberNumber;
  final String planCode;
  final String membershipStatus;
  final DateTime? membershipExpiresAt;

  const ScannedMember({
    required this.fullName,
    required this.memberNumber,
    required this.planCode,
    required this.membershipStatus,
    required this.membershipExpiresAt,
  });

  factory ScannedMember.fromJson(Map<String, dynamic> json) {
    return ScannedMember(
      fullName: _asString(json['full_name'], 'عضو JOVX'),
      memberNumber: _asString(json['member_number']),
      planCode: _asString(json['plan_code'], 'JOVX'),
      membershipStatus: _asString(json['membership_status'], 'active'),
      membershipExpiresAt: _asDate(json['membership_expires_at']),
    );
  }
}

class PartnerScanSession {
  final String scanSessionId;
  final DateTime? expiresAt;
  final String source;
  final ScannedMember member;

  const PartnerScanSession({
    required this.scanSessionId,
    required this.expiresAt,
    required this.source,
    required this.member,
  });

  bool get isExpired => expiresAt != null && !DateTime.now().isBefore(expiresAt!);

  factory PartnerScanSession.fromJson(Map<String, dynamic> json) {
    final id = _asString(json['scan_session_id']);
    if (id.isEmpty) throw JovxApiException('SCAN_SESSION_CREATE_FAILED');
    return PartnerScanSession(
      scanSessionId: id,
      expiresAt: _asDate(json['scan_session_expires_at']),
      source: _asString(json['scan_source']),
      member: ScannedMember.fromJson(_asMap(json['member'])),
    );
  }
}

class PartnerQuote {
  final String scanSessionId;
  final int grossSyp;
  final int discountSyp;
  final int netSyp;
  final int discountBps;
  final int pointsEarned;
  final String offerName;
  final DateTime? expiresAt;

  const PartnerQuote({
    required this.scanSessionId,
    required this.grossSyp,
    required this.discountSyp,
    required this.netSyp,
    required this.discountBps,
    required this.pointsEarned,
    required this.offerName,
    required this.expiresAt,
  });

  factory PartnerQuote.fromJson(Map<String, dynamic> json) {
    return PartnerQuote(
      scanSessionId: _asString(json['scan_session_id']),
      grossSyp: _asInt(json['gross_syp']),
      discountSyp: _asInt(json['discount_syp']),
      netSyp: _asInt(json['net_syp']),
      discountBps: _asInt(json['discount_bps']),
      pointsEarned: _asInt(json['points_earned']),
      offerName: _asString(json['offer_name']),
      expiresAt: _asDate(json['quote_expires_at']),
    );
  }
}

class PartnerTransactionReceipt {
  final String transactionId;
  final String status;
  final bool duplicate;
  final int grossSyp;
  final int discountSyp;
  final int netSyp;
  final int discountBps;
  final int pointsEarned;
  final DateTime? confirmedAt;

  const PartnerTransactionReceipt({
    required this.transactionId,
    required this.status,
    required this.duplicate,
    required this.grossSyp,
    required this.discountSyp,
    required this.netSyp,
    required this.discountBps,
    required this.pointsEarned,
    required this.confirmedAt,
  });

  factory PartnerTransactionReceipt.fromJson(Map<String, dynamic> json) {
    return PartnerTransactionReceipt(
      transactionId: _asString(json['transaction_id']),
      status: _asString(json['status'], 'confirmed'),
      duplicate: json['duplicate'] == true,
      grossSyp: _asInt(json['gross_syp']),
      discountSyp: _asInt(json['discount_syp']),
      netSyp: _asInt(json['net_syp']),
      discountBps: _asInt(json['discount_bps']),
      pointsEarned: _asInt(json['points_earned']),
      confirmedAt: _asDate(json['confirmed_at']),
    );
  }
}

enum PartnerTransactionExit { completed, rescan }

String partnerErrorText(Object error) {
  if (error is JovxApiException) {
    if (error.code == 'PRODUCT_CHANGED_RELOAD') return 'تغيّر المنتج منذ فتحه. ارجع للقائمة وحدّثها قبل الحفظ؛ مسودتك محفوظة.';
    if (error.code == 'MEMBER_DISCOUNT_BELOW_PARTNER') return 'سعر العضو يجب أن يحقق خصم الشريك المتفق عليه أو خصمًا أكبر.';
  }

  final code = error is JovxApiException ? error.code : error.toString();
  const messages = <String, String>{
    'FEATURE_NOT_MIGRATED': JovxPartnerAuthStrings.featureNotMigrated,
    'PARTNER_MANAGER_REQUIRED': 'هذه العملية متاحة لمالك المتجر أو مديره فقط.',
    'JOVX_CASHIER_PRODUCT_SALE_REQUIRED': 'استخدم تأكيد شراء منتج من قائمة المنتجات.',
    'PARTNER_WALLET_INSUFFICIENT': 'رصيد محفظة الشريك غير كافٍ. اطلب من المالك شحن النقاط ثم أعد المحاولة.',
    'PRODUCT_NOT_APPROVED': 'المنتج بانتظار موافقة الإدارة.',
    'REWARD_POINTS_INVALID': 'أدخل عدد نقاط صحيحاً للقطعة.',
    'POINTS_CREDIT_FAILED': 'لم تُضف النقاط؛ لم تُسجّل عملية البيع. حاول لاحقاً.',
    'INVALID_CREDENTIALS': 'رقم الهاتف أو PIN غير صحيح.',
    'ACTIVATION_FAILED': 'تعذر تفعيل الحساب. تحقق من البيانات أو اطلب دعوة جديدة.',
    'ACTIVATION_CODE_INVALID': 'كود التفعيل غير صالح.',
    'FULL_NAME_INVALID': 'أدخل الاسم الكامل بشكل صحيح.',
    'PHONE_INVALID': 'أدخل رقم هاتف سوري صحيح.',
    'PARTNER_ACCESS_NOT_ASSIGNED': 'هذا الحساب غير مرتبط بأي شريك في JOVX.',
    'PARTNER_NOT_ACTIVE': 'حساب الشريك أو الفرع غير فعّال حاليًا.',
    'PIN_MUST_BE_6_DIGITS': 'PIN الدائم يجب أن يكون 6 أرقام.',
    'PIN_TOO_WEAK': 'اختر PIN أقوى وتجنب الأرقام المتكررة أو المتسلسلة.',
    'PIN_CHANGE_NOT_REQUIRED': 'تم إعداد PIN الدائم لهذا الحساب مسبقًا.',
    'PIN_UPDATE_FAILED': 'تعذر حفظ PIN الدائم الآن. حاول مرة أخرى.',
    'ACCOUNT_UNAVAILABLE': 'الحساب غير متاح.',
    'ACCOUNT_LOCKED': 'تم قفل الدخول مؤقتًا بسبب محاولات خاطئة.',
    'TOO_MANY_ATTEMPTS': 'محاولات كثيرة. حاول لاحقًا.',
    'AUTH_REQUIRED': 'جلسة الشريك غير موجودة. سجّل الدخول من جديد.',
    'INVALID_SESSION': 'انتهت جلسة الشريك. سجّل الدخول من جديد.',
    'SESSION_REFRESH_FAILED': 'تعذر تجديد جلسة الشريك. سجّل الدخول من جديد.',
    'PARTNER_LOOKUP_FAILED': 'تعذر تحميل ربط حساب الشريك.',
    'PARTNER_TRANSACTIONS_FAILED': 'تعذر تحميل عمليات الشريك.',
    'PARTNER_STATS_FAILED': 'تعذر تحميل إحصائيات الشريك.',
    'NETWORK_TIMEOUT': 'الاتصال بطيء أو انقطع. لم يتم تسجيل خروجك؛ أعد المحاولة.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
    'SCAN_VALUE_REQUIRED': 'امسح البطاقة أو أدخل الرمز أولًا.',
    'SCAN_TOKEN_INVALID': 'رمز المسح غير صالح.',
    'JOVX_SCAN_TOKEN_INVALID': 'رمز المسح غير صالح.',
    'JOVX_SCAN_TOKEN_USED': 'تم استخدام هذا الرمز مسبقًا.',
    'JOVX_SCAN_TOKEN_REVOKED': 'تم إلغاء هذا الرمز لأن العضو أنشأ رمزًا أحدث.',
    'JOVX_SCAN_TOKEN_EXPIRED': 'انتهت صلاحية الرمز. اطلب من العضو إظهار رمز جديد.',
    'JOVX_PARTNER_STAFF_NOT_AUTHORIZED': 'حسابك غير مخول لهذه العملية.',
    'JOVX_PARTNER_NOT_ACTIVE': 'الشريك غير فعّال.',
    'JOVX_MEMBERSHIP_NOT_ACTIVE': 'عضوية العميل غير فعّالة.',
    'JOVX_MEMBERSHIP_NOT_STARTED': 'عضوية العميل لم تبدأ بعد.',
    'JOVX_MEMBERSHIP_EXPIRED': 'عضوية العميل منتهية.',
    'JOVX_MEMBER_NOT_FOUND': 'تعذر العثور على العضوية.',
    'JOVX_MEMBER_ACCOUNT_UNAVAILABLE': 'حساب العضو غير متاح.',
    'JOVX_PHYSICAL_CARD_INVALID': 'بطاقة JOVX غير معروفة أو لا تطابق بطاقة مفعلة.',
    'JOVX_PHYSICAL_CARD_INACTIVE': 'بطاقة JOVX موقوفة.',
    'JOVX_PHYSICAL_CARD_EXPIRED': 'بطاقة JOVX منتهية.',
    'SCAN_SESSION_CREATE_FAILED': 'تم التعرف على العضو لكن تعذر بدء جلسة العملية.',
    'JOVX_SCAN_SESSION_INVALID': 'جلسة المسح غير صالحة. أعد مسح العضو.',
    'JOVX_SCAN_SESSION_USED': 'تم استخدام جلسة المسح مسبقًا. أعد مسح العضو.',
    'JOVX_SCAN_SESSION_EXPIRED': 'انتهت جلسة المسح. أعد مسح العضو.',
    'JOVX_SCAN_SESSION_NOT_AUTHORIZED': 'جلسة المسح لا تخص هذا الموظف.',
    'JOVX_PARTNER_BRANCH_REQUIRED': 'حساب الشريك يحتاج فرعًا فعالًا قبل تسجيل العملية.',
    'JOVX_BRANCH_NOT_ACTIVE': 'فرع الشريك غير فعّال.',
    'JOVX_GROSS_AMOUNT_INVALID': 'أدخل قيمة عملية صحيحة.',
    'GROSS_AMOUNT_INVALID': 'أدخل قيمة عملية صحيحة.',
    'JOVX_IDEMPOTENCY_CONFLICT': 'تعارض في رقم العملية. أعد مسح العضو.',
    'IDEMPOTENCY_KEY_INVALID': 'تعذر إنشاء رقم آمن للعملية. أعد المسح.',
    'JOVX_IDEMPOTENCY_KEY_INVALID': 'تعذر إنشاء رقم آمن للعملية. أعد المسح.',
    'QUOTE_FAILED': 'تعذر حساب الخصم من السيرفر. أعد المحاولة.',
    'TRANSACTION_FAILED': 'تعذر تسجيل العملية. أعد المحاولة بنفس العملية.',
    'REVERSAL_FAILED': 'تعذر عكس العملية. أعد المحاولة.',
    'JOVX_TRANSACTION_NOT_FOUND': 'العملية غير موجودة.',
    'JOVX_TRANSACTION_NOT_REVERSIBLE': 'العملية معكوسة أو غير قابلة للعكس.',
    'JOVX_REVERSAL_NOT_AUTHORIZED': 'ليس لديك صلاحية لعكس هذه العملية.',
    'JOVX_REVERSAL_REASON_REQUIRED': 'اكتب سببًا واضحًا من 4 أحرف على الأقل.',
    'PARTNER_MANAGE_NOT_AUTHORIZED': 'إدارة منتجات المتجر متاحة للمالك أو المدير فقط.',
    'PRODUCT_ID_INVALID': 'معرّف المنتج غير صالح.',
    'PRODUCT_NOT_AUTHORIZED': 'لا تملك صلاحية إدارة هذا المنتج.',
    'PRODUCT_NOT_FOUND': 'المنتج غير موجود أو تم حذفه.',
    'PRODUCT_DELETE_FAILED': 'تعذر حذف المنتج من المتجر.',
    'PRODUCT_FIELDS_INVALID': 'تحقق من بيانات المنتج والأسعار والمخزون.',
    'MEMBER_PRICE_ABOVE_LIST': 'سعر العضو لا يمكن أن يكون أعلى من السعر العام.',
    'PRODUCT_NAME_INVALID': 'اسم المنتج غير صالح.',
    'PRODUCT_CATEGORY_INVALID': 'تصنيف المنتج غير صالح.',
    'PRODUCT_FULFILLMENT_INVALID': 'طريقة الاستلام غير صالحة.',
    'PRODUCT_NUMBER_INVALID': 'تحقق من السعر أو المخزون أو وقت التجهيز.',
    'DRAFT_FIELDS_INCOMPLETE': 'أكمل اسم المنتج والتصنيف والسعر والمخزون قبل الاعتماد.',
    'DRAFT_FINALIZED': 'تم إنهاء هذه المسودة مسبقًا.',
    'DRAFT_REJECTED': 'هذه المسودة مرفوضة ولا يمكن اعتمادها.',
    'DRAFT_ALREADY_ACCEPTED': 'تم اعتماد هذه المسودة مسبقًا.',
    'DRAFT_NOT_AUTHORIZED': 'لا تملك صلاحية إدارة هذه المسودة.',
    'DUPLICATE_PRODUCT': 'يوجد منتج مطابق أو مشابه في متجرك.',
    'PARTNER_STORE_INACTIVE': 'متجر الشريك غير فعال حاليًا.',
    'PARTNER_STORE_FULFILLMENT_DISABLED': 'فعّل الاستلام من إعدادات المتجر قبل إنشاء المنتج.',
    'PRODUCT_CREATE_FAILED': 'تعذر إنشاء المنتج.',
    'PRODUCT_UPDATE_FAILED': 'تعذر حفظ تعديلات المنتج.',
    'STORE_IMAGE_ACCESS_DENIED': 'لا تملك صلاحية إدارة صور المنتجات.',
    'MULTIPART_REQUIRED': 'لم تصل الصورة إلى خدمة الرفع بصيغة صحيحة.',
    'IMAGE_FIELDS_INVALID': 'بيانات رفع الصورة غير مكتملة.',
    'IMAGE_FILE_MISSING': 'تعذر قراءة الصورة المختارة.',
    'IMAGE_FILE_READ_FAILED': 'تعذر فتح ملف الصورة المختارة.',
    'IMAGE_MULTIPART_FAILED': 'تعذر تجهيز ملف الصورة للإرسال.',
    'IMAGE_SIZE_INVALID': 'حجم الصورة غير مقبول. الحد الأقصى 10 ميغابايت.',
    'IMAGE_CONTENT_INVALID': 'اختر صورة JPG أو PNG أو WebP صحيحة.',
    'IMAGE_LIMIT_REACHED': 'الحد الأقصى 6 صور لكل منتج.',
    'IMAGE_ID_INVALID': 'معرّف الصورة غير صالح.',
    'IMAGE_QUERY_FAILED': 'تعذر التحقق من صور المنتج.',
    'IMAGE_UPLOAD_FAILED': 'تعذر رفع الصورة.',
    'THUMB_UPLOAD_FAILED': 'رُفعت الصورة الأصلية لكن تعذر إنشاء الصورة المصغرة.',
    'IMAGE_RECORD_FAILED': 'تعذر حفظ الصورة بعد رفعها.',
    'IMAGE_NOT_FOUND': 'الصورة لم تعد موجودة.',
    'IMAGE_NOT_AUTHORIZED': 'لا تملك صلاحية حذف هذه الصورة.',
    'IMAGE_STORAGE_DELETE_FAILED': 'تعذر حذف ملف الصورة.',
    'IMAGE_RECORD_DELETE_FAILED': 'تعذر حذف سجل الصورة.',
    'IMAGE_ORDER_INVALID': 'ترتيب الصور غير صالح.',
    'IMAGE_ORDER_SET_MISMATCH': 'تغيرت قائمة الصور. حدّث الصفحة وحاول مرة أخرى.',
    'IMAGE_ORDER_SAVE_FAILED': 'تعذر حفظ الصورة الرئيسية.',
    'JOVX_STORE_STATUS_NOT_AUTHORIZED': 'لا تملك صلاحية تحديث هذا الطلب.',
    'JOVX_STORE_SUBORDER_NOT_FOUND': 'الطلب لم يعد موجودًا.',
    'JOVX_STORE_STATUS_INVALID': 'حالة الطلب غير صالحة.',
    'JOVX_STORE_STATUS_TRANSITION_INVALID': 'لا يمكن الانتقال إلى هذه الحالة مباشرة.',
    'JOVX_STORE_SUBORDER_FINAL': 'هذا الطلب منتهٍ ولا يمكن تعديله.',
    'JOVX_STORE_PAYMENT_NOT_CONFIRMED': 'الدفع لم يتأكد بعد.',
    'JOVX_DELIVERY_MANAGED_BY_COURIER': 'هذا الطلب السابق يحتاج متابعة من الإدارة.',
    'JOVX_PARTNER_NOT_AUTHORIZED': 'حساب الشريك غير مخول لعرض طلبات المتجر.',
    'PARTNER_OWNER_REQUIRED': 'تعديل الملف العام متاح لمالك حساب الشريك فقط.',
    'PARTNER_REQUIRED': 'تعذر تحديد الشريك لهذا الحساب.',
    'PARTNER_NOT_FOUND': 'ملف الشريك غير موجود.',
    'PARTNER_PROFILE_UPDATE_FAILED': 'تعذر حفظ ملف الشريك.',
    'PARTNER_BRANCH_UPDATE_FAILED': 'تعذر حفظ عنوان الفرع.',
    'PARTNER_BRANCH_CREATE_FAILED': 'تعذر إنشاء الفرع الرئيسي.',
    'INVALID_PHONE': 'رقم الهاتف غير صالح.',
    'INVALID_WHATSAPP': 'رقم واتساب غير صالح.',
    'INVALID_URL': 'تحقق من رابط الموقع أو حساب التواصل.',
    'PARTNER_IMAGE_JPEG_REQUIRED': 'تعذر تجهيز الصورة بصيغة مناسبة.',
    'PARTNER_IMAGE_TOO_LARGE': 'الصورة كبيرة جدًا. اختر صورة أخرى.',
    'PARTNER_IMAGE_INVALID_BASE64': 'تعذر قراءة الصورة المختارة.',
    'PARTNER_IMAGE_UPLOAD_FAILED': 'تعذر رفع صورة الشريك.',
    'PARTNER_IMAGE_UPDATE_FAILED': 'تعذر حفظ صورة الشريك.',
    'PARTNER_IMAGE_URL_FAILED': 'تعذر إنشاء رابط الصورة.',
    'INVALID_COORDINATES': 'إحداثيات الموقع غير صالحة.',
    'PARTNER_LOCATION_UPDATE_FAILED': 'تعذر حفظ موقع الشريك.',
    'PARTNER_LOCATION_CREATE_FAILED': 'تعذر إنشاء موقع الفرع.',
  };
  return messages[code] ?? 'تعذر إكمال الطلب من JOVX. حاول مرة أخرى.';
}

String partnerUploadErrorText(JovxApiException error) {
  final base = partnerErrorText(error);
  final status = error.status == null ? '' : ' / HTTP ${error.status}';
  final reference = '${error.code}$status';
  if (_sensitivePartnerErrorCodes.contains(error.code)) {
    return '$base\nالمرجع: $reference';
  }

  final detail = _safePartnerErrorDetail(
    error.data['detail'] ?? error.data['message'],
  );
  return detail.isEmpty
      ? '$base\nالمرجع: $reference'
      : '$base\n$detail\nالمرجع: $reference';
}

const _sensitivePartnerErrorCodes = <String>{
  'AUTH_REQUIRED',
  'INVALID_SESSION',
  'SESSION_REFRESH_FAILED',
  'STORE_IMAGE_ACCESS_DENIED',
  'PRODUCT_NOT_AUTHORIZED',
};

String _safePartnerErrorDetail(Object? value) {
  var detail = value?.toString().trim() ?? '';
  if (detail.isEmpty) return '';
  detail = detail.replaceAll(RegExp(r'[\r\n\t]+'), ' ');
  detail = detail.replaceAll(
    RegExp(r'Bearer\s+\S+', caseSensitive: false),
    '[redacted]',
  );
  detail = detail.replaceAll(
    RegExp(r'eyJ[A-Za-z0-9_-]{20,}(?:\.[A-Za-z0-9_-]{10,})+'),
    '[redacted]',
  );
  if (detail.length > 160) detail = '${detail.substring(0, 157)}...';
  return detail;
}

bool partnerErrorRequiresRescan(Object error) {
  if (error is! JovxApiException) return false;
  return const {
    'JOVX_SCAN_SESSION_INVALID',
    'JOVX_SCAN_SESSION_USED',
    'JOVX_SCAN_SESSION_EXPIRED',
    'JOVX_IDEMPOTENCY_CONFLICT',
  }.contains(error.code);
}
