import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_providers.dart';
import '../domain/get_card_contact.dart';

/// The staff number on the Spring API (`GET /public/card-contact`): public, so
/// a visitor reads it without a session.
class SpringCardContactRepository implements CardContactRepository {
  SpringCardContactRepository({spring.JovxApi? api}) : _api = api;

  final spring.JovxApi? _api;

  @override
  Future<String?> whatsappPhone() async {
    final spring.JovxApi client = _api ?? appContainer.read(jovxApiProvider);
    final phone =
        (await client.renewalContactController.publicCardContact())
            .whatsappPhone
            ?.trim();
    return phone == null || phone.isEmpty ? null : phone;
  }
}
