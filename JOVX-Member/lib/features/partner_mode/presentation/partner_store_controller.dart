import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/partner_store_repository.dart';
import 'partner_home_controller.dart';

/// The Arabic sentence for what the server (or the network) answered to a store change.
String partnerStoreErrorText(Object error) {
  if (error is JovxApiException) {
    final known = JovxPartnerStoreStrings.errors[error.code];
    if (known != null) return known;
    if (error.status == 403) return JovxPartnerStoreStrings.errors['FORBIDDEN']!;
  }
  return JovxPartnerStoreStrings.unknownError;
}

/// State of «متجري»: the stores as the server last returned them. Every change is sent,
/// then the stores are read again, so the screen only ever shows the server's answer.
class PartnerStoreController extends ChangeNotifier {
  PartnerStoreController({required this.repository});

  final PartnerStoreRepository repository;

  PartnerSection<List<PartnerStore>> stores = const PartnerSection.loading();
  bool _disposed = false;

  Future<void> load() async {
    stores = PartnerSection.loading(stores.value);
    _notify();
    try {
      stores = PartnerSection.ready(await repository.stores());
    } catch (error) {
      stores = PartnerSection.failed(partnerHomeFailureOf(error), stores.value);
    }
    _notify();
  }

  /// Throws the server's refusal so the form can show it.
  Future<void> save(String storeId, PartnerStoreDraft draft) async {
    await repository.save(storeId, draft);
    await load();
  }

  /// Sends a new logo, then reads the stores again. Throws the server's refusal.
  Future<void> uploadLogo(String storeId, String filePath) async {
    await repository.uploadLogo(storeId, filePath);
    await load();
  }

  /// Removes one step of the logo (see [PartnerStoreRepository.removeLogo]), then reads again.
  Future<void> removeLogo(String storeId) async {
    await repository.removeLogo(storeId);
    await load();
  }

  Future<void> saveHours(String storeId, List<PartnerDayHours> days) async {
    await repository.saveHours(storeId, days);
    await load();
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
