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
    expect(repository, contains("'partner_register_push_device_v1'"));
    expect(repository, contains("'partner_unregister_push_device_v1'"));
    expect(push, contains("scope == 'partner'"));
    expect(push, contains("kind == 'partner_new_order'"));
    expect(push, contains("action == 'partner_orders'"));
  });

  test('partner order screen refreshes on foreground push', () {
    final screen = File(
      'lib/features/partner_mode/presentation/partner_store_orders_screen.dart',
    ).readAsStringSync();
    expect(screen, contains('PartnerPushSignal.revision.addListener'));
    expect(screen, contains('PartnerPushSignal.revision.removeListener'));
    expect(screen, contains('load(silent: orders.isNotEmpty)'));
  });

  test('manual product creation inherits seller fulfillment settings', () {
    final editor = File(
      'lib/features/partner_mode/presentation/partner_product_editor_screen.dart',
    ).readAsStringSync();
    final store = File(
      'lib/features/partner_mode/presentation/partner_store_screen.dart',
    ).readAsStringSync();
    expect(editor, contains("defaultFulfillment => 'pickup'"));
    expect(editor, contains('defaultDeliveryFeeSyp'));
    expect(editor, contains('defaultEtaMinutes'));
    expect(store, contains('sellerSettings: sellerFor(targetSellerId)'));
  });
}

