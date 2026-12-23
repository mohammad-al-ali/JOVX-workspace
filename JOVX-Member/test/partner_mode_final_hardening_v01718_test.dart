import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner push is an isolated fourth app scope', () {
    final migration = File(
      'backend_migrations/20260828_partner_push_scope_and_order_queue_v1.sql',
    ).readAsStringSync();
    final repository = File(
      'lib/features/partner_mode/data/partner_repository.dart',
    ).readAsStringSync();
    final push = File(
      'lib/features/notifications/services/notification_push_service.dart',
    ).readAsStringSync();

    expect(migration, contains("'partner'::text"));
    expect(migration, contains('partner_register_push_device_v1'));
    expect(migration, contains('partner_unregister_push_device_v1'));
    expect(migration, contains('queue_partner_store_order_push_v1'));
    expect(migration, contains("and o.app_scope='partner'"));
    expect(migration, contains("'kind','partner_new_order'"));
    // The phone's token now goes to the Spring API with the partner's session, not to Supabase.
    expect(repository, contains('partner: true'));
    expect(repository, isNot(contains('partner_register_push_device_v1')));
    expect(repository, isNot(contains('api.rpc(')));
    expect(push, contains("scope == 'partner'"));
    expect(push, contains("kind == 'partner_new_order'"));
    expect(push, contains("action == 'partner_orders'"));
  });
}

