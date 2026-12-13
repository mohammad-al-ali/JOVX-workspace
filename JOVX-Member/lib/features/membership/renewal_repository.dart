import 'dart:math';
import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_error_bridge.dart';
import '../../core/network/api_providers.dart';
import '../../core/network/jovx_api.dart';
import '../../core/storage/session_store.dart';

/// The renewal request still goes to the legacy `membership-renewal` function
/// (moving it to Spring is the next change); the WhatsApp number comes from Spring.
class RenewalRepository {
  final JovxApi api;
  final SessionStore sessions;
  final spring.JovxApi? _springApi;
  RenewalRepository({JovxApi? api, SessionStore? sessions, spring.JovxApi? springApi})
      : api = api ?? JovxApi(), sessions = sessions ?? SessionStore(), _springApi = springApi;

  Future<Map<String, dynamic>> status() => _call('GET', const {});
  Future<Map<String, dynamic>> request(Map<String, dynamic> quote) async {
    final prefs = await SharedPreferences.getInstance();
    final storageKey = 'jovx_renewal_request_${quote['membership_id']}';
    var key = prefs.getString(storageKey);
    if (key == null) {
      final random = Random.secure();
      final bytes = List<int>.generate(16, (_) => random.nextInt(256));
      bytes[6] = (bytes[6] & 15) | 64;
      bytes[8] = (bytes[8] & 63) | 128;
      final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      key = '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
      if (!await prefs.setString(storageKey, key)) throw JovxApiException('REQUEST_KEY_SAVE_FAILED');
    }
    final result = await _call('POST', {
      'action': 'request', 'client_key': key,
      'membership_id': quote['membership_id'],
      'expected_expires_at': quote['expires_at'],
      'expected_price_syp': quote['price_syp'],
    });
    // A failed/ambiguous response retains the key across restarts.
    // A cleanup failure is not an operation failure: replay remains safe.
    try { if (prefs.getString(storageKey) == key) await prefs.remove(storageKey); } catch (_) {}
    return result;
  }
  /// The staff WhatsApp number for renewal (Spring `/member/renewal-contact`);
  /// null while administration has set none, and then the button is hidden.
  Future<String?> renewalContact() async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _springApi ?? appContainer.read(jovxApiProvider);
    try {
      final phone = (await client.renewalContactController.memberRenewalContact()).whatsappPhone?.trim();
      return phone == null || phone.isEmpty ? null : phone;
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  Future<Map<String, dynamic>> _call(String method, Map<String, dynamic> body) async {
    final session = await sessions.readMember();
    if (session == null) throw JovxApiException('AUTH_REQUIRED');
    return api.function('membership-renewal', method: method, session: session,
        body: method == 'POST' ? body : null);
  }
}

String renewalErrorText(String code) => switch (code) {
  'JOVX_PRIMARY_ONLY' => 'التجديد متاح لصاحب العضوية الأساسية فقط.',
  'JOVX_RENEWAL_NOT_ALLOWED' => 'لا يمكن تجديد العضوية بحالتها الحالية. تواصل مع الإدارة.',
  'JOVX_RENEWAL_QUOTE_CHANGED' => 'تغيّرت بيانات العضوية أو السعر. حدّث الصفحة وراجع التفاصيل مجددًا.',
  'JOVX_PLAN_UNAVAILABLE' => 'خطة التجديد غير متاحة حاليًا.',
  'AUTH_REQUIRED' || 'INVALID_SESSION' => 'سجّل الدخول مجددًا لمتابعة التجديد.',
  _ => 'تعذر تأكيد النتيجة. حدّث الصفحة قبل إعادة المحاولة؛ الطلب المكرر لا يضيف مدة جديدة.',
};
