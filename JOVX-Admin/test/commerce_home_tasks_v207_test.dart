import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/dashboard/commerce_home_tasks.dart';

class TasksRepo implements AdminRepository {
  bool reviewed = false, failVideos = false;
  int reviewReads = 0, inventoryReads = 0;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
  @override
  Future<Map<String, dynamic>> productReview() async {
    reviewReads++;
    return {'pending': reviewed ? [] : [{'id': 'shawarma', 'name': 'لفة شاورما', 'seller_name': 'مطعم كرم'}]};
  }
  @override
  Future<Map<String, dynamic>> inventory({String section = 'all'}) async {
    inventoryReads++;
    return {'products': [
      {'status': 'published', 'stock_qty': 0},
      {'status': 'draft', 'stock_qty': 0},
      {'status': 'published', 'stock_qty': 0, 'specs': {'reward_only': true}},
    ]};
  }
  @override
  Future<Map<String, dynamic>> adsOverview() async {
    if (failVideos) throw StateError('offline');
    return {'campaigns': [
      {'campaign_type': 'rewarded_video', 'status': 'draft'},
      {'campaign_type': 'rewarded_video', 'status': 'completed'},
      {'campaign_type': 'display', 'status': 'draft'},
    ]};
  }
  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async => {
    'program': {'enabled': true},
    'health': {'default_campaign_ready': true, 'fallback_ready': true, 'low_stock_rewards': 2},
  };
  @override
  Future<Map<String, dynamic>> rewardsOverview() async => {
    'cycles': [{'status': 'open'}, {'status': 'completed'}, {'status': 'cancelled'}],
  };
}
void main() {
  test('tasks are independent and exclude completed records and points stock', () async {
    final repo = TasksRepo()..failVideos = true;
    final c = CommerceTasksController(repo, AdminCapabilities.forRole('super_admin'));
    addTearDown(c.dispose);
    await c.refresh();
    expect(c.reviews.single['name'], 'لفة شاورما');
    expect(c.errors.containsKey(CommerceTaskSource.videos), isTrue);
    expect(c.emptyStock, 1);
    expect(c.openDraws, 1);
    expect(c.scratchSummary, contains('2'));
    await c.refresh();
    expect(repo.reviewReads, 1);
    expect(repo.inventoryReads, 1);
    repo.failVideos = false;
    await c.refresh(force: true);
    expect(repo.reviewReads, 2);
    expect(c.unfinishedVideos, 1);
    expect(c.errors, isEmpty);
  });
  testWidgets('pending partner product appears and refreshes after review route', (t) async {
    final repo = TasksRepo();
    AdminRouteIntent? opened;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: CommerceHomeTasks(
      repository: repo, capabilities: AdminCapabilities.forRole('super_admin'),
      onOpen: (intent) async { opened = intent; repo.reviewed = true; },
    )))));
    await t.pumpAndSettle();
    expect(find.text('لفة شاورما'), findsOneWidget);
    expect(find.text('مطعم كرم'), findsOneWidget);
    await t.tap(find.text('لفة شاورما'));
    await t.pumpAndSettle();
    expect(opened!.destination, AdminDestinationId.storeReview);
    expect(opened!.payload['store_section'], 'general');
    expect(find.text('لفة شاورما'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
