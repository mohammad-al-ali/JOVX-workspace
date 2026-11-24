import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('partner orders use one atomic fulfillment snapshot', () {
    final model = File(
      'lib/features/partner_mode/domain/partner_store_order_models.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/features/partner_mode/presentation/partner_store_orders_screen.dart',
    ).readAsStringSync();
    final migration = File(
      'backend_migrations/20260828_partner_store_orders_atomic_fulfillment_v1.sql',
    ).readAsStringSync();

    expect(model, contains("json['fulfillment'] is Map"));
    expect(model, contains("json['delivery_job'] is Map"));
    expect(screen, isNot(contains('fulfillmentSnapshot.forSuborder')));
    expect(screen, isNot(contains('widget.repository.fulfillmentSnapshot()')));
    expect(migration, contains("'fulfillment',case when f.id is null"));
    expect(migration, contains("'delivery_job',case when j.id is null"));
  });

}

