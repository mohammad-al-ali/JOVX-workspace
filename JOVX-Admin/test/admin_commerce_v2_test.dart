import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_destination_page_factory.dart';

void main() {
  group('Partners & Commerce V2 presentation contract', () {
    test('destination factory passes the requested partner status', () {
      final page = AdminDestinationPageFactory.build(
        intent: const AdminRouteIntent(
          AdminDestinationId.partners,
          payload: {'initial_status': 'pending_approval'},
        ),
        repository: AdminRepository(),
        role: 'admin',
        capabilities: AdminCapabilities.forRole('admin'),
      ) as Scaffold;
      final body = page.body! as PartnersScreen;

      expect(body.initialStatus, 'pending_approval');
    });
  });

}
