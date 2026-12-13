import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/dashboard/commerce_home_tasks.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/domain/renewal_request.dart';
import 'support/fake_renewal_requests.dart';

class ProfileTasksRepo implements AdminRepository {
  final calls = <String>[];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async {
    calls.add('inventory:$section');
    return {'products': [{'status': 'published', 'stock_qty': 0, 'specs': {'reward_only': true}}]};
  }
  @override
  Future<Map<String, dynamic>> adsOverview() async { calls.add('videos'); return {}; }
  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async { calls.add('scratch'); return {}; }
  @override
  Future<Map<String, dynamic>> rewardsOverview() async { calls.add('draws'); return {}; }
  @override
  Future<Map<String, dynamic>> groceryOverview() async { calls.add('grocery'); return {'store': {'accepts_orders': true}}; }
  @override
  Future<Map<String, dynamic>> groceryProducts([String query = '']) async { calls.add('products'); return {'rows': [{'id': 'p'}]}; }
  @override
  Future<Map<String, dynamic>> groceryInventory() async { calls.add('stock'); return {'lots': [
    {'expiry_date': '2000-01-01', 'on_hand_quantity': 2},
    {'expiry_date': '2000-01-01', 'on_hand_quantity': 0},
    {'expiry_date': '2100-01-01', 'on_hand_quantity': 2},
  ]}; }
  @override
  Future<Map<String, dynamic>> membershipApplications({String status = 'pending'}) async { calls.add('applications:$status'); return {'rows': [{'member_name': 'عضو'}]}; }
  @override
  @override
  Future<Map<String, dynamic>> cards({String status = '', String query = ''}) async { calls.add('cards'); return {'rows': []}; }
}
void main() {
  test('shared rewards belong to both commerce and points; reviews only commerce', () {
    for (final focus in [AdminFocus.commerce, AdminFocus.pointsStore]) {
      expect(homeTaskSources(focus), containsAll([CommerceTaskSource.videos, CommerceTaskSource.scratch, CommerceTaskSource.draws]));
    }
    expect(homeTaskSources(AdminFocus.commerce), contains(CommerceTaskSource.review));
    expect(homeTaskSources(AdminFocus.pointsStore), isNot(contains(CommerceTaskSource.review)));
  });
  test('MN2 reads points stock, not partner reviews or general stock', () async {
    final repo = ProfileTasksRepo();
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'), focus: AdminFocus.pointsStore);
    addTearDown(c.dispose);
    await c.refresh();
    expect(repo.calls.toSet(), {'inventory:points', 'videos', 'scratch', 'draws'});
    expect(c.emptyStock, 1);
  });
  test('DH1 reads only grocery sources and excludes depleted expired lots', () async {
    final repo = ProfileTasksRepo();
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'), focus: AdminFocus.grocery);
    addTearDown(c.dispose);
    await c.refresh();
    expect(repo.calls.toSet(), {'grocery', 'products', 'stock'});
    expect(c.expiredLots, 1);
    expect(c.countRows(CommerceTaskSource.groceryProducts), 1);
  });
  test('SC4 loads pending work without downloading the cards directory', () async {
    final repo = ProfileTasksRepo();
    final renewals = FakeRenewalRequests(pending: [renewalRow()]);
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'), focus: AdminFocus.membershipSupport,
        renewals: () => renewals);
    addTearDown(c.dispose);
    await c.refresh();
    expect(repo.calls.toSet(), {'applications:pending'});
    expect(renewals.lists, 1);
    expect(renewals.lastStatus, RenewalRequestStatus.pending);
    expect(c.countRows(CommerceTaskSource.applications), 1);
    expect(c.countRows(CommerceTaskSource.renewals), 1);
    repo.calls.clear();
    await c.afterVisit(AdminDestinationId.membershipRenewals);
    expect(renewals.lists, 2);
    await c.afterVisit(AdminDestinationId.cards);
    expect(renewals.lists, 2);
    expect(repo.calls, isEmpty);
  });
}
