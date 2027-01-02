import 'package:flutter/foundation.dart';

import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_contact_phone_repository.dart';

/// Why the contact phone could not be read or saved.
enum PartnerContactPhoneFailure {
  /// The server refused the number. It is the only failure the field shows.
  invalidPhone,

  /// The account is not the partner owner (also: an employee, never asked).
  forbidden,

  /// No partner session, or it ended.
  signedOut,
  network,
  other,
}

/// State of the partner's contact phone section: the stored number and the
/// load and save in progress. No rule lives here: the server validates and
/// normalises the number, and decides who may change it. [isOwner] only keeps
/// an employee from asking at all.
class PartnerContactPhoneController extends ChangeNotifier {
  PartnerContactPhoneController({required this.repository, required this.isOwner});

  final PartnerContactPhoneRepository repository;

  /// The signed-in account is the partner owner. An employee never reads or
  /// changes the number: nothing is sent.
  final bool isOwner;

  bool loading = false;

  /// The server answered a read or a save at least once.
  bool loaded = false;
  bool saving = false;

  /// The stored number (E.164), null while there is none.
  String? phone;

  /// Why the last read failed; null after a success.
  PartnerContactPhoneFailure? loadFailure;

  /// Why the last save failed; null after a success or a new attempt.
  PartnerContactPhoneFailure? saveFailure;

  bool _disposed = false;
  int _epoch = 0;

  bool get hasPhone => phone != null;

  /// Reads the stored number. Also the retry after a failure.
  Future<void> load() async {
    if (!isOwner || loading) return;
    loading = true;
    loadFailure = null;
    _notify();
    final epoch = ++_epoch;
    try {
      final stored = await repository.load();
      if (epoch == _epoch) {
        phone = stored;
        loaded = true;
      }
    } catch (error) {
      if (epoch == _epoch) loadFailure = failureOf(error);
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Saves [input] as typed (trimmed). A blank input clears the number.
  /// Returns true when the server stored it; on false see [saveFailure].
  Future<bool> save(String input) async {
    if (saving) return false;
    if (!isOwner) {
      saveFailure = PartnerContactPhoneFailure.forbidden;
      _notify();
      return false;
    }
    final text = input.trim();
    if (text.isNotEmpty && !JovxFieldRules.isPhone(text)) {
      saveFailure = PartnerContactPhoneFailure.invalidPhone;
      _notify();
      return false;
    }
    saving = true;
    saveFailure = null;
    _notify();
    final epoch = ++_epoch;
    try {
      final stored = await repository.save(text.isEmpty ? null : text);
      if (epoch == _epoch) {
        phone = stored;
        loaded = true;
        loadFailure = null;
      }
      return true;
    } catch (error) {
      saveFailure = failureOf(error);
      return false;
    } finally {
      saving = false;
      _notify();
    }
  }

  /// Removes the number: customers no longer see the WhatsApp button.
  Future<bool> clear() => save('');

  /// Forgets a save failure, when the person edits again.
  void dismissSaveFailure() {
    if (saveFailure == null) return;
    saveFailure = null;
    _notify();
  }

  @visibleForTesting
  static PartnerContactPhoneFailure failureOf(Object error) {
    if (error is! JovxApiException) return PartnerContactPhoneFailure.other;
    if (error.code == 'AUTH_REQUIRED' || error.status == 401) return PartnerContactPhoneFailure.signedOut;
    if (error.status == 403) return PartnerContactPhoneFailure.forbidden;
    return switch (error.code) {
      'INVALID_PHONE_NUMBER' || 'INVALID_REQUEST' => PartnerContactPhoneFailure.invalidPhone,
      'NETWORK_ERROR' || 'NETWORK_TIMEOUT' => PartnerContactPhoneFailure.network,
      _ => PartnerContactPhoneFailure.other,
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
