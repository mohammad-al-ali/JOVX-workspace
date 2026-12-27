/// Texts of the member's answer to a cancellation request (Arabic, RTL).
abstract final class JovxCancellationStrings {
  static const title = 'طلب إلغاء عملية';
  static const explanation =
      'طلب البائع إلغاء هذه العملية. إذا وافقت تُلغى وتُسحب نقاطها وتوفيرها، وإذا رفضت أو لم ترد تبقى كما هي.';
  static const reason = 'السبب';
  static const seller = 'البائع';
  static const buyer = 'المشتري';
  static const date = 'تاريخ العملية';
  static const paid = 'المبلغ المدفوع';
  static const saving = 'توفيرك من العملية';
  static const points = 'نقاط العملية';
  static String hoursLeft(int hours) => 'أمامك $hours ساعة تقريباً للرد';
  static const lessThanHour = 'أمامك أقل من ساعة للرد';

  static const accept = 'موافق على الإلغاء';
  static const reject = 'رفض';
  static const acceptTitle = 'إلغاء العملية؟';
  static const acceptBody = 'ستُلغى العملية وتُسحب نقاطها وتوفيرها منك. لا يمكن التراجع.';
  static const rejectTitle = 'رفض طلب الإلغاء؟';
  static const rejectBody = 'ستبقى العملية كما هي. لا يمكن التراجع.';
  static const accepted = 'تم إلغاء العملية.';
  static const rejected = 'رفضت طلب الإلغاء، والعملية باقية.';
  static const retry = 'إعادة المحاولة';
  static const currency = 'ل.س';

  static const errors = <String, String>{
    'CANCEL_REQUEST_NOT_FOUND': 'هذا الطلب لم يعد موجوداً.',
    'CANCEL_REQUEST_CLOSED': 'تم الرد على هذا الطلب من قبل.',
    'CANCEL_REQUEST_EXPIRED': 'انتهت مهلة الرد على هذا الطلب، والعملية باقية.',
    'INSUFFICIENT_MEMBER_POINTS': 'لا يمكن الإلغاء لأن نقاط هذه العملية استُخدمت.',
    'AUTH_REQUIRED': 'انتهت الجلسة. سجّل الدخول من جديد.',
    'NETWORK_ERROR': 'تعذر الوصول إلى JOVX الآن. تحقق من الإنترنت وأعد المحاولة.',
  };
  static const unknownError = 'تعذر تنفيذ الطلب الآن. حاول مرة أخرى.';
}
