import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/features/dashboard/commerce_home_tasks.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';

void main() {
  test('both administrators retain all capabilities and combined task queues', () {
    for (final focus in [AdminFocus.administratorOne, AdminFocus.administratorTwo]) {
      final identity = AdminIdentity.fromOverview({'admin': {
        'user_id': 'fixture-${focus.username}', 'role': 'super_admin',
        'login_username': focus.username, 'focus_area': focus.wire,
      }});
      expect(identity.focus, focus);
      expect(identity.isAllowed, isTrue);
      expect(AdminCapability.values.every(AdminCapabilities.forRole(identity.role).allows), isTrue);
      expect(homeTaskSources(focus), CommerceTaskSource.values.toSet());
      expect(focus.routePayload, isEmpty);
    }
  });
}
