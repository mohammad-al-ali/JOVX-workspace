import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';

void main() {
  bool manage(AdminCapabilities c) => c.allows(AdminCapability.pointsStoreManage);
  bool handover(AdminCapabilities c) => c.allows(AdminCapability.pointsStoreHandover);

  test('a super admin has both, whatever the authorities', () {
    final c = AdminCapabilities.forRole('super_admin', authorities: const {});
    expect([manage(c), handover(c)], [true, true]);
  });

  test('an admin has what the server granted', () {
    final both = AdminCapabilities.forRole('admin', authorities: {'rewards.manage', 'rewards.handover'});
    expect([manage(both), handover(both)], [true, true]);
    final scanOnly = AdminCapabilities.forRole('admin', authorities: {'rewards.handover'});
    expect([manage(scanOnly), handover(scanOnly)], [false, true]);
    expect(scanOnly.hasCommerceTools, isTrue);
    final none = AdminCapabilities.forRole('admin', authorities: {'ROLE_ADMIN'});
    expect([manage(none), handover(none)], [false, false]);
  });

  test('unknown authorities give an admin neither capability, and say so', () {
    final c = AdminCapabilities.forRole('admin');
    expect([manage(c), handover(c)], [false, false]);
    expect(c.pointsStoreAuthoritiesUnknown, isTrue);
    // Role based capabilities are unchanged.
    expect(c.allows(AdminCapability.partners), isTrue);
  });

  test('a super admin never depends on authorities', () {
    final c = AdminCapabilities.forRole('super_admin');
    expect([manage(c), handover(c)], [true, true]);
    expect(c.pointsStoreAuthoritiesUnknown, isFalse);
  });

  test('known authorities granting nothing are not the unknown state', () {
    final c = AdminCapabilities.forRole('admin', authorities: {'ROLE_ADMIN'});
    expect(c.pointsStoreAuthoritiesUnknown, isFalse);
  });

  test('support never sees the points store', () {
    final c = AdminCapabilities.forRole('support');
    expect([manage(c), handover(c)], [false, false]);
  });
}
