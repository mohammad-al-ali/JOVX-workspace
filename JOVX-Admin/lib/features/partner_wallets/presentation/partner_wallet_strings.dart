import '../../../core/utils/admin_utils.dart';
import '../domain/partner_wallets.dart';
import 'wallet_list_controller.dart';

/// Arabic texts of the partner wallet screens (admin is Arabic-only, no
/// localization layer).
abstract final class PartnerWalletStrings {
  static const back = 'رجوع';
  static const unnamedPartner = 'شريك بدون اسم';

  static String points(int value) => '${number(value)} نقطة';
  static String stale(String error) =>
      'تعذر التحديث؛ المعروض آخر بيانات محمّلة. $error';

  static String method(WalletPaymentMethod method) => switch (method) {
    WalletPaymentMethod.cash => 'نقداً',
    WalletPaymentMethod.transfer => 'حوالة',
    WalletPaymentMethod.shamCash => 'شام كاش',
    WalletPaymentMethod.other => 'طريقة أخرى',
  };

  static String partnerStatus(WalletPartnerStatus status) => switch (status) {
    WalletPartnerStatus.active => 'فعّال',
    WalletPartnerStatus.suspended => 'موقوف',
    WalletPartnerStatus.pending => 'بانتظار التفعيل',
    WalletPartnerStatus.unknown => 'حالة غير معروفة',
  };

  // The waiting requests.
  static String requestsTitle(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'طلبات شحن المحافظ',
    WalletRequestKind.refund => 'طلبات استرجاع النقاط',
  };

  static String requestsIntro(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup =>
      'يرسل الشريك طلب الشحن من تطبيقه ويُدفع المبلغ خارج النظام. اعتمد الطلب بعد استلام قيمته فقط.',
    WalletRequestKind.refund =>
      'نقاط كل طلب محجوزة من رصيد الشريك منذ إرساله: الاعتماد يُخرجها من المحفظة، والرفض يعيدها إلى رصيده.',
  };

  static String requestsEmpty(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'لا توجد طلبات شحن بانتظار المراجعة.',
    WalletRequestKind.refund => 'لا توجد طلبات استرجاع بانتظار المراجعة.',
  };

  static String requestKind(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'طلب شحن',
    WalletRequestKind.refund => 'طلب استرجاع',
  };

  static String requestStatus(WalletRequestStatus status) => switch (status) {
    WalletRequestStatus.pending => 'بانتظار المراجعة',
    WalletRequestStatus.approved => 'مقبول',
    WalletRequestStatus.rejected => 'مرفوض',
    WalletRequestStatus.unknown => 'حالة غير معروفة',
  };

  static String requestedAt(String date) => 'أُرسل: $date';
  static String decidedAt(String date) => 'تاريخ القرار: $date';
  static String requestMethod(WalletRequestKind kind, String method) =>
      switch (kind) {
        WalletRequestKind.topup => 'طريقة الدفع: $method',
        WalletRequestKind.refund => 'طريقة استلام المبلغ: $method',
      };
  static String reference(String text) => 'المرجع: $text';
  static String note(String text) => 'ملاحظة: $text';
  static String decisionReason(String text) => 'سبب الرفض: $text';
  static String payout(String method) => 'دُفع للشريك: $method';
  static String payoutReference(String text) => 'مرجع الدفع: $text';

  static String approve(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'اعتماد الشحن',
    WalletRequestKind.refund => 'اعتماد الاسترجاع',
  };
  static const reject = 'رفض';
  static const openWallet = 'محفظة الشريك';

  // Deciding a request.
  static String approveTitle(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'اعتماد شحن المحفظة؟',
    WalletRequestKind.refund => 'اعتماد استرجاع النقاط؟',
  };

  static String approveBody(WalletRequest request, String partner) =>
      switch (request.kind) {
        WalletRequestKind.topup =>
          'ستُضاف ${points(request.amount)} إلى محفظة «$partner» ويصله إشعار بذلك. اعتمد بعد استلام قيمتها فقط.',
        WalletRequestKind.refund =>
          'ستخرج ${points(request.amount)} المحجوزة من محفظة «$partner» نهائياً ويصله إشعار بذلك. سجّل كيف دُفع له المبلغ.',
      };

  static const payoutMethod = 'طريقة دفع المبلغ للشريك';
  static const payoutReferenceField = 'مرجع الدفع (اختياري)';

  static String rejectTitle(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'رفض طلب الشحن؟',
    WalletRequestKind.refund => 'رفض طلب الاسترجاع؟',
  };

  static String rejectBody(WalletRequest request) => switch (request.kind) {
    WalletRequestKind.topup => 'لن تُضاف أي نقاط. يصل السبب إلى الشريك.',
    WalletRequestKind.refund =>
      'تعود ${points(request.amount)} المحجوزة إلى رصيد الشريك. يصل السبب إلى الشريك.',
  };

  static const rejectReason = 'سبب الرفض';
  static const rejectConfirm = 'رفض الطلب';

  static String approved(WalletRequestKind kind) => switch (kind) {
    WalletRequestKind.topup => 'تم شحن المحفظة.',
    WalletRequestKind.refund => 'تم اعتماد الاسترجاع.',
  };
  static const rejected = 'تم رفض الطلب.';

  /// A decision whose answer did not arrive: the server may have done it.
  static const decisionUnconfirmed =
      'تعذر تأكيد النتيجة. حدّث القائمة قبل إعادة الإجراء؛ الطلب لا يُنفَّذ مرتين.';

  // The wallets list.
  static const listTitle = 'أرصدة محافظ الشركاء';
  static const search = 'ابحث عن شريك';
  static const clearSearch = 'مسح البحث';
  static const filterTooltip = 'تصفية';
  static const filterTitle = 'تصفية المحافظ';
  static const noMatch = 'لا يوجد شريك بهذا الاسم.';
  static const stoppedNote =
      'حساب الشريك المتوقف يحتفظ برصيده، ولا تُشحن محفظته حتى يُفعَّل من جديد.';
  static const lowNote = 'محافظ رصيدها أقل من حد تنبيه الرصيد المنخفض.';

  static String filter(WalletListFilter filter, int count) => switch (filter) {
    WalletListFilter.stopped => 'متوقفة ($count)',
    WalletListFilter.low => 'رصيد منخفض ($count)',
    WalletListFilter.all => 'الكل ($count)',
  };

  static String listEmpty(WalletListFilter filter) => switch (filter) {
    WalletListFilter.stopped => 'لا توجد محافظ لحسابات متوقفة.',
    WalletListFilter.low => 'لا توجد محافظ رصيدها منخفض.',
    WalletListFilter.all => 'لا توجد محافظ شركاء بعد.',
  };

  static String balance(int value) => 'الرصيد: ${points(value)}';
  static String held(int value) => 'محجوز: ${points(value)}';
  static String waitingRequests(int count) => 'طلبات بانتظار المراجعة: $count';
  static const lowChip = 'رصيد منخفض';

  // One partner's wallet.
  static const walletTitle = 'محفظة الشريك';
  static const balanceLabel = 'الرصيد المتاح';
  static const heldLabel = 'محجوز لطلبات الاسترجاع';
  static const frozenNote =
      'حساب الشريك غير فعّال: رصيده محفوظ، ولا تُشحن محفظته حتى يُفعَّل الحساب.';
  static String lowBanner(int threshold) =>
      'الرصيد أقل من حد التنبيه (${points(threshold)}).';
  static const topUp = 'شحن المحفظة';
  static const waitingTitle = 'طلبات بانتظار المراجعة';
  static const sectionLedger = 'الحركات';
  static const sectionRequests = 'الطلبات السابقة';
  static const ledgerEmpty = 'لا توجد حركات على هذه المحفظة بعد.';
  static const requestsHistoryEmpty = 'لا توجد طلبات سابقة.';
  static String balanceAfter(int value) => 'الرصيد بعدها: ${points(value)}';

  static String ledgerKind(WalletLedgerKind kind) => switch (kind) {
    WalletLedgerKind.topupApproved => 'شحن بطلب من الشريك',
    WalletLedgerKind.directTopup => 'شحن من الإدارة',
    WalletLedgerKind.refundHeld => 'حجز نقاط لطلب استرجاع',
    WalletLedgerKind.refundReleased => 'إعادة نقاط طلب استرجاع مرفوض',
    WalletLedgerKind.salePoints => 'نقاط مُنحت لعضو في عملية بيع',
    WalletLedgerKind.salePointsReturned => 'نقاط عادت من بيع ملغى',
    WalletLedgerKind.unknown => 'حركة أخرى',
  };

  /// The change with its sign, the way a statement shows it.
  static String delta(int value) =>
      value > 0 ? '+${number(value)}' : number(value);

  // The administration's own top-up.
  static const topUpTitle = 'شحن محفظة الشريك';
  static const topUpIntro =
      'تُضاف النقاط إلى المحفظة فور التأكيد. سجّل الشحن بعد استلام قيمته خارج النظام.';
  static const amountField = 'عدد النقاط';
  static String limits(int min, int max) =>
      'من ${number(min)} إلى ${number(max)} نقطة في العملية الواحدة';
  static const amountInvalid = 'أدخل عدد نقاط صحيحاً أكبر من صفر.';
  static const paymentMethod = 'طريقة الدفع';
  static const methodRequired = 'اختر طريقة الدفع.';
  static const referenceField = 'مرجع الدفع (اختياري)';
  static const noteField = 'ملاحظة (اختياري)';
  static const topUpSubmit = 'شحن المحفظة';
  static const topUpSending = 'جارٍ الشحن…';
  static const topUpRetry = 'إعادة إرسال الشحن نفسه';
  static const topUpConfirmTitle = 'تأكيد شحن المحفظة';
  static String topUpConfirmBody(int amount, String partner) =>
      'ستُضاف ${points(amount)} إلى محفظة «$partner» فوراً. هل استُلمت قيمتها؟';
  static const topUpConfirm = 'تم الاستلام، اشحن';
  static String toppedUp(int amount) => 'شُحنت المحفظة بـ ${points(amount)}.';

  /// A top-up whose answer did not arrive: the same form can be sent again.
  static const topUpUnconfirmed =
      'تعذر تأكيد الشحن. أعد الإرسال من هذه الصفحة نفسها؛ لن تُشحن المحفظة مرتين.';

  static String failure(PartnerWalletFailure failure) => switch (failure) {
    PartnerWalletFailure.requestNotFound => 'الطلب غير موجود. حُدّثت القائمة.',
    PartnerWalletFailure.requestDecided =>
      'سبق البتّ في هذا الطلب. حُدّثت القائمة.',
    PartnerWalletFailure.partnerNotFound => 'الشريك غير موجود.',
    PartnerWalletFailure.partnerNotActive =>
      'حساب الشريك غير فعّال، ولا تُشحن محفظته قبل تفعيله.',
    PartnerWalletFailure.topupOutOfLimits =>
      'عدد النقاط خارج حدود الشحن المسموح بها.',
    PartnerWalletFailure.payoutMethodRequired =>
      'اختر طريقة دفع المبلغ للشريك.',
    PartnerWalletFailure.requestIdReused =>
      'سُجّلت هذه العملية من قبل ببيانات مختلفة. أغلق الصفحة وتحقق من حركات المحفظة قبل المحاولة من جديد.',
    PartnerWalletFailure.invalidRequest =>
      'البيانات المدخلة غير مقبولة. راجعها ثم حاول مجدداً.',
    PartnerWalletFailure.sessionEnded => 'انتهت الجلسة. سجّل الدخول من جديد.',
    PartnerWalletFailure.forbidden => 'ليست لديك صلاحية إدارة محافظ الشركاء.',
    PartnerWalletFailure.network =>
      'تعذر الاتصال بالخادم. تحقق من الشبكة ثم حاول مجدداً.',
    PartnerWalletFailure.unknown => 'تعذر إتمام العملية. حاول مجدداً.',
  };

  /// A refused decision: an answer that never arrived is told apart from a
  /// refusal, because the server may have decided the request.
  static String decisionFailure(PartnerWalletFailure failure) =>
      switch (failure) {
        PartnerWalletFailure.network ||
        PartnerWalletFailure.unknown => decisionUnconfirmed,
        _ => PartnerWalletStrings.failure(failure),
      };

  /// A refused top-up, with the same distinction.
  static String topUpFailure(PartnerWalletFailure failure) => switch (failure) {
    PartnerWalletFailure.network ||
    PartnerWalletFailure.unknown => topUpUnconfirmed,
    _ => PartnerWalletStrings.failure(failure),
  };
}
