import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/navigation/admin_destination.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/more/more_screen.dart';
import 'package:jovx_admin_flutter/features/more/programs_v2_model.dart';

void main() {
  const points = <String, dynamic>{
    'config': <String, dynamic>{'enabled': true},
    'campaigns': <Map<String, dynamic>>[
      {'id': 'points-1', 'active': true},
      {'id': 'points-2', 'active': false},
    ],
  };
  const dailyRewards = <String, dynamic>{
    'program': <String, dynamic>{'enabled': true},
    'health': <String, dynamic>{
      'default_campaign_ready': true,
      'fallback_ready': false,
    },
  };
  const rewards = <String, dynamic>{
    'cycles': <Map<String, dynamic>>[
      {'id': 'draw-1', 'status': 'open'},
      {'id': 'draw-2', 'status': 'completed'},
    ],
  };
  const notifications = <String, dynamic>{
    'campaigns': <Map<String, dynamic>>[
      {'id': 'notice-1', 'status': 'draft'},
      {'id': 'notice-2', 'status': 'sent'},
    ],
  };
  const ads = <String, dynamic>{
    'runtime_enabled': true,
    'campaigns': <Map<String, dynamic>>[
      {
        'id': 'ad-1',
        'status': 'active',
        'agreed_price': 10000,
        'billing': <Map<String, dynamic>>[
          {'payment_status': 'unpaid'},
        ],
      },
      {
        'id': 'ad-2',
        'status': 'draft',
        'agreed_price': 20000,
        'billing': <Map<String, dynamic>>[
          {'payment_status': 'unpaid'},
        ],
      },
    ],
  };

  ProgramsV2Model buildModel({
    String role = 'admin',
    bool loading = false,
    bool hasLoaded = true,
    int failedScopes = 0,
    int requestedScopes = 5,
  }) =>
      ProgramsV2Model.fromResponses(
        points: points,
        dailyRewards: dailyRewards,
        rewards: rewards,
        notifications: notifications,
        ads: ads,
        capabilities: AdminCapabilities.forRole(role),
        loading: loading,
        hasLoaded: hasLoaded,
        failedScopes: failedScopes,
        requestedScopes: requestedScopes,
      );

  group('Programs & Marketing V2 presentation contract', () {
    test('admin receives direct permission-aware program destinations', () {
      final model = buildModel();

      expect(model.health, ProgramsHubHealth.synced);
      expect(model.items.map((item) => item.destination), [
        AdminDestinationId.dailyRewards,
        AdminDestinationId.ads,
        AdminDestinationId.points,
        AdminDestinationId.rewards,
        AdminDestinationId.notifications,
      ]);
      expect(model.attentionCount, 3);
      expect(model.activePrograms, 5);
      expect(model.primaryItem?.destination, AdminDestinationId.dailyRewards);
      expect(model.itemsFor(ProgramsHubGroup.loyalty).length, 3);
      expect(model.itemsFor(ProgramsHubGroup.marketing).length, 2);
    });

    test('support receives no program tools or hidden program metrics', () {
      final model = buildModel(
        role: 'support',
        requestedScopes: 0,
      );

      expect(model.items, isEmpty);
      expect(model.attentionCount, 0);
      expect(model.activePrograms, 0);
      expect(model.primaryItem, isNull);
    });

    test('partial, stale, and unavailable loads stay distinguishable', () {
      expect(buildModel(failedScopes: 1).health, ProgramsHubHealth.partial);
      expect(buildModel(failedScopes: 5).health, ProgramsHubHealth.stale);
      expect(
        buildModel(hasLoaded: false, failedScopes: 5).health,
        ProgramsHubHealth.unavailable,
      );
      expect(
        buildModel(loading: true).health,
        ProgramsHubHealth.loading,
      );
    });
  });

  testWidgets('primary action opens the exact urgent program', (tester) async {
    AdminRouteIntent? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoreScreen(
            repository: _ProgramsRepository(),
            capabilities: AdminCapabilities.forRole('admin'),
            onOpenDestination: (intent) async {
              opened = intent;
            },
            onLogout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3 عناصر تحتاج قرارك'), findsOneWidget);
    expect(find.text('بيانات البرامج متزامنة'), findsOneWidget);
    await tester.tap(find.text('فتح الأولوية الآن'));
    await tester.pumpAndSettle();

    expect(opened?.destination, AdminDestinationId.dailyRewards);
  });

  testWidgets('support does not request hidden program endpoints', (tester) async {
    final repository = _ProgramsRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoreScreen(
            repository: repository,
            capabilities: AdminCapabilities.forRole('support'),
            onOpenDestination: (_) async {},
            onLogout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.programOverviewCalls, 0);
    expect(repository.oversightOverviewCalls, 2);
    expect(find.text('PROGRAMS V2'), findsNothing);
    expect(find.text('الرقابة والسجلات'), findsOneWidget);
  });
}

class _ProgramsRepository extends Fake implements AdminRepository {
  int programOverviewCalls = 0;
  int oversightOverviewCalls = 0;

  @override
  Future<Map<String, dynamic>> pointsOverview() async {
    programOverviewCalls++;
    return const {
      'config': <String, dynamic>{'enabled': true},
      'campaigns': <Map<String, dynamic>>[
        {'active': true},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> dailyRewardsOverview() async {
    programOverviewCalls++;
    return const {
      'program': <String, dynamic>{'enabled': true},
      'health': <String, dynamic>{
        'default_campaign_ready': true,
        'fallback_ready': false,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> rewardsOverview() async {
    programOverviewCalls++;
    return const {
      'cycles': <Map<String, dynamic>>[
        {'status': 'open'},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> notificationsOverview() async {
    programOverviewCalls++;
    return const {
      'campaigns': <Map<String, dynamic>>[
        {'status': 'scheduled'},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> adsOverview() async {
    programOverviewCalls++;
    return const {
      'runtime_enabled': true,
      'campaigns': <Map<String, dynamic>>[
        {
          'status': 'active',
          'agreed_price': 10000,
          'billing': <Map<String, dynamic>>[
            {'payment_status': 'unpaid'},
          ],
        },
        {
          'status': 'draft',
          'agreed_price': 20000,
          'billing': <Map<String, dynamic>>[
            {'payment_status': 'unpaid'},
          ],
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> transactions() async {
    oversightOverviewCalls++;
    return const {'rows': <Map<String, dynamic>>[]};
  }

  @override
  Future<Map<String, dynamic>> audit() async {
    oversightOverviewCalls++;
    return const {'rows': <Map<String, dynamic>>[]};
  }

  @override
  Future<Map<String, dynamic>> accountDeletions({
    String status = 'pending',
  }) async {
    oversightOverviewCalls++;
    return const {'rows': <Map<String, dynamic>>[]};
  }
}
