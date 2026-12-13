import 'dart:math';
import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/jovx_renewal_strings.dart';
import '../../core/network/api_error_bridge.dart';
import '../../core/network/api_providers.dart';
import '../../core/network/jovx_api.dart';
import '../../core/storage/session_store.dart';
import 'renewal_models.dart';

/// The card holder's renewal on the Spring API (`/member/renewal`,
/// `/member/renewal-requests`, `/member/renewal-contact`). Failures arrive as
/// [JovxApiException] with the server's code.
class RenewalRepository {
  final SessionStore sessions;
  final spring.JovxApi? _springApi;
  RenewalRepository({SessionStore? sessions, spring.JovxApi? springApi})
      : sessions = sessions ?? SessionStore(), _springApi = springApi;

  Future<RenewalQuote> status() => _call((client) async => _quote(await client.renewalRequestController.memberRenewalQuote()));

  /// Asks for the renewal shown in [quote]. The client key survives restarts
  /// until the server answers, so a retry after a lost answer returns the
  /// same request instead of a second one.
  Future<RenewalRequestInfo> request(RenewalQuote quote) async {
    final prefs = await SharedPreferences.getInstance();
    final storageKey = 'jovx_renewal_request_${quote.expiresAt.toUtc().toIso8601String()}';
    var key = prefs.getString(storageKey);
    if (key == null) {
      key = _uuid();
      if (!await prefs.setString(storageKey, key)) throw JovxApiException('REQUEST_KEY_SAVE_FAILED');
    }
    final clientKey = key;
    final result = await _call((client) async => _request(await client.renewalRequestController.createRenewalRequest(
          body: spring.CreateRenewalRequest(
            clientKey: clientKey,
            expectedExpiresAt: quote.expiresAt.toUtc(),
            expectedPriceAmount: quote.priceAmount,
          ),
        )));
    // A cleanup failure is not an operation failure: replay remains safe.
    try { if (prefs.getString(storageKey) == key) await prefs.remove(storageKey); } catch (_) {}
    return result;
  }

  /// The staff WhatsApp number for renewal; null while administration has set
  /// none, and then the button is hidden.
  Future<String?> renewalContact() => _call((client) async {
        final phone = (await client.renewalContactController.memberRenewalContact()).whatsappPhone?.trim();
        return phone == null || phone.isEmpty ? null : phone;
      });

  Future<T> _call<T>(Future<T> Function(spring.JovxApi client) request) async {
    if (await sessions.readMember() == null) throw JovxApiException('AUTH_REQUIRED');
    final spring.JovxApi client = _springApi ?? appContainer.read(jovxApiProvider);
    try {
      return await request(client);
    } on DioException catch (error) {
      throw legacyApiException(error);
    }
  }

  static RenewalQuote _quote(spring.RenewalQuote q) => RenewalQuote(
        planName: q.planName ?? '',
        priceAmount: q.priceAmount ?? 0,
        currency: q.currency ?? '',
        durationMonths: q.durationMonths ?? 0,
        expiresAt: q.expiresAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        previewExpiresAt: q.previewExpiresAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        canRequest: q.canRequest ?? false,
        request: q.request == null ? null : _request(q.request!),
      );

  static RenewalRequestInfo _request(spring.RenewalRequestView r) => RenewalRequestInfo(
        id: r.id ?? '',
        status: switch (r.status?.toJson()) {
          'PENDING' => RenewalRequestStatus.pending,
          'APPROVED' => RenewalRequestStatus.approved,
          'REJECTED' => RenewalRequestStatus.rejected,
          'CANCELLED' => RenewalRequestStatus.cancelled,
          _ => RenewalRequestStatus.unknown,
        },
        priceAmount: r.priceAmount ?? 0,
        currency: r.currency ?? '',
        newExpiresAt: r.newExpiresAt,
        reviewNote: r.reviewNote ?? '',
      );

  static String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

String renewalErrorText(String code) => JovxRenewalStrings.error(code);
