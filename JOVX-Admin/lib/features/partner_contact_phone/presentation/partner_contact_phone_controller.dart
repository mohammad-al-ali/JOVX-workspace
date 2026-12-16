import 'package:flutter/foundation.dart';

import '../domain/partner_contact_phone.dart';

/// One partner's WhatsApp contact number: read it, save it, clear it.
class PartnerContactPhoneController extends ChangeNotifier {
  PartnerContactPhoneController(this.repository, this.partnerId);

  final PartnerContactPhoneRepository repository;
  final String partnerId;

  /// The stored number (E.164), null while none is set.
  String? phone;
  bool loading = false;
  PartnerContactPhoneFailure? loadFailure;
  bool saving = false;
  bool _disposed = false;

  Future<void> load() async {
    loading = true;
    loadFailure = null;
    _notify();
    try {
      phone = await repository.current(partnerId);
    } on PartnerContactPhoneException catch (error) {
      loadFailure = error.reason;
    } catch (_) {
      loadFailure = PartnerContactPhoneFailure.unknown;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Saves [text] as typed; blank clears the number. Returns the refusal, or
  /// null when saved ([phone] then holds what the server stored).
  Future<PartnerContactPhoneFailure?> save(String text) async {
    if (saving) return null;
    saving = true;
    _notify();
    try {
      phone = await repository.save(partnerId, text);
      return null;
    } on PartnerContactPhoneException catch (error) {
      return error.reason;
    } catch (_) {
      return PartnerContactPhoneFailure.unknown;
    } finally {
      saving = false;
      _notify();
    }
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
