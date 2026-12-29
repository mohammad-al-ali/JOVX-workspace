import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_ratings/partner_ratings_providers.dart';
import 'package:jovx_admin_flutter/features/partner_tiers/domain/partner_tiers.dart';
import 'package:jovx_admin_flutter/features/partner_tiers/presentation/partner_tiers_screen.dart';

import '../partner_ratings/partner_ratings_fakes.dart';

class _Tiers implements PartnerTierRepository {
  _Tiers(this.rows);
  List<TierPartner> rows;
  final saved = <(String, PartnerTierLevel, DateTime?)>[];
  TierChangeFailure? refuse;

  @override
  Future<List<TierPartner>> partners() async => rows;

  @override
  Future<void> setTier(
    String partnerId,
    PartnerTierLevel tier, {
    DateTime? expiresOn,
  }) async {
    if (refuse != null) throw TierChangeException(refuse!);
    saved.add((partnerId, tier, expiresOn));
  }
}

final _today = DateTime(2026, 12, 4);

Future<_Tiers> _pump(
  WidgetTester tester,
  List<TierPartner> rows, {
  FakePartnerRatingsRepository? ratings,
}) async {
  final repository = _Tiers(rows);
  tester.view.physicalSize = const Size(375, 812);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        partnerTierRepositoryProvider.overrideWithValue(repository),
        adminPartnerRatingsRepositoryProvider.overrideWithValue(
          ratings ?? FakePartnerRatingsRepository(),
        ),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: PartnerTiersScreen(today: _today)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

const _regular = TierPartner(
  id: 'r1',
  name: 'متجر جوفكس',
  tier: PartnerTierLevel.regular,
  storeCount: 2,
);

void main() {
  testWidgets('partners are grouped gold, silver, bronze, then regular', (
    tester,
  ) async {
    await _pump(tester, [
      _regular,
      TierPartner(
        id: 'g1',
        name: 'مطعم التقوى',
        tier: PartnerTierLevel.gold,
        expiresOn: DateTime(2027, 3, 31),
      ),
      TierPartner(
        id: 'b1',
        name: 'خبر',
        tier: PartnerTierLevel.bronze,
        expiresOn: DateTime(2026, 12, 6),
      ),
    ]);
    expect(find.text('ذهبي (1)'), findsOneWidget);
    expect(find.text('فضي (0)'), findsOneWidget);
    expect(find.text('برونزي (1)'), findsOneWidget);
    expect(find.text('عادي (1)'), findsOneWidget);
    expect(find.text('لا أحد'), findsOneWidget);
    expect(find.text('تنتهي بعد يومين · 2026-12-06'), findsOneWidget);
    expect(find.text('فرعان'), findsOneWidget);
    final gold = tester.getTopLeft(find.text('مطعم التقوى')).dy;
    final bronze = tester.getTopLeft(find.text('خبر')).dy;
    final regular = tester.getTopLeft(find.text('متجر جوفكس')).dy;
    expect(gold < bronze && bronze < regular, isTrue);
  });

  testWidgets('search narrows the list by name', (tester) async {
    await _pump(tester, [
      _regular,
      const TierPartner(id: 'r2', name: 'Test Store', tier: PartnerTierLevel.regular),
    ]);
    await tester.enterText(find.byKey(const Key('partner-tiers-search')), 'test');
    await tester.pump();
    expect(find.text('Test Store'), findsOneWidget);
    expect(find.text('متجر جوفكس'), findsNothing);
  });

  testWidgets('a tier needs its last day; a shortcut sets it and it is saved', (
    tester,
  ) async {
    final repository = await _pump(tester, [_regular]);
    await tester.tap(find.text('متجر جوفكس'));
    await tester.pumpAndSettle();
    expect(find.text('الآن: عادي'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tier-option-GOLD')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tier-save')));
    await tester.pump();
    expect(find.text('اختر آخر يوم للرتبة.'), findsOneWidget);
    expect(repository.saved, isEmpty);

    await tester.tap(find.byKey(const ValueKey('tier-shortcut-3')));
    await tester.pump();
    expect(find.text('2027-03-04'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tier-save')));
    await tester.pumpAndSettle();
    expect(repository.saved.single, ('r1', PartnerTierLevel.gold, DateTime(2027, 3, 4)));
    expect(find.text('حُفظت رتبة «متجر جوفكس».'), findsOneWidget);
  });

  testWidgets('making a partner regular sends no date', (tester) async {
    final repository = await _pump(tester, [
      TierPartner(
        id: 's1',
        name: 'خبر',
        tier: PartnerTierLevel.silver,
        expiresOn: DateTime(2027, 1, 31),
      ),
    ]);
    await tester.tap(find.text('خبر'));
    await tester.pumpAndSettle();
    expect(find.text('الآن: فضي حتى 2027-01-31'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tier-option-REGULAR')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tier-save')));
    await tester.pumpAndSettle();
    expect(repository.saved.single, ('s1', PartnerTierLevel.regular, null));
  });

  testWidgets('a server refusal stays on the page and says why', (tester) async {
    final repository = await _pump(tester, [_regular]);
    repository.refuse = TierChangeFailure.forbidden;
    await tester.tap(find.text('متجر جوفكس'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tier-option-BRONZE')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('tier-shortcut-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tier-save')));
    await tester.pumpAndSettle();
    expect(find.text('هذا الحساب لا يملك صلاحية إدارة الرتب.'), findsOneWidget);
    expect(find.byKey(const Key('tier-save')), findsOneWidget);
  });

  testWidgets('an empty server says so', (tester) async {
    await _pump(tester, const []);
    expect(find.text('لا يوجد شركاء بعد.'), findsOneWidget);
  });

  testWidgets('the tier page opens the ratings of this partner', (tester) async {
    final ratings = FakePartnerRatingsRepository();
    await _pump(tester, [_regular], ratings: ratings);
    await tester.tap(find.text('متجر جوفكس'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tier-partner-ratings')));
    await tester.pumpAndSettle();
    expect(find.text('تقييمات متجر جوفكس'), findsOneWidget);
    expect(ratings.calls.first, startsWith('list partner=r1 '));
  });

  testWidgets('each partner row has a ratings button that opens its ratings', (
    tester,
  ) async {
    final ratings = FakePartnerRatingsRepository()
      ..ratings = [fakeRating(1, partnerId: 'r1'), fakeRating(2, partnerId: 'r1', hidden: true)];
    await _pump(tester, [
      _regular,
      const TierPartner(id: 'r2', name: 'Test Store', tier: PartnerTierLevel.regular),
    ], ratings: ratings);
    expect(find.text('التقييمات'), findsNWidgets(2));

    await tester.tap(find.byKey(const ValueKey('partner-tier-ratings-r1')));
    await tester.pumpAndSettle();
    expect(find.text('تقييمات متجر جوفكس'), findsOneWidget);
    expect(find.text('الآن: عادي'), findsNothing);
    expect(ratings.calls, ['list partner=r1 status=null offset=0 limit=30']);

    // The status filter keeps the partner.
    await tester.tap(find.byKey(const Key('search-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rating-filter-hidden')));
    await tester.pumpAndSettle();
    expect(ratings.calls.last, 'list partner=r1 status=hidden offset=0 limit=30');
    expect(find.text('تقييمات متجر جوفكس'), findsOneWidget);
  });

  testWidgets('an ended partnership still opens its ratings', (tester) async {
    final ratings = FakePartnerRatingsRepository();
    await _pump(tester, [
      const TierPartner(
        id: 't1',
        name: 'خبر',
        tier: PartnerTierLevel.regular,
        terminated: true,
      ),
    ], ratings: ratings);
    await tester.tap(find.byKey(const ValueKey('partner-tier-ratings-t1')));
    await tester.pumpAndSettle();
    expect(find.text('تقييمات خبر'), findsOneWidget);
    expect(ratings.calls.single, startsWith('list partner=t1 '));
  });
}
