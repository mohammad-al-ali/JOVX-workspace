import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/auth/presentation/login_screen.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/core/widgets/holder_only_sheet.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_security_screen.dart';
import 'package:jovx_flutter_clean/features/card/presentation/card_screen.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_reward_home_card.dart';
import 'package:jovx_flutter_clean/features/family/domain/family_repository.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_buy_card_sheet.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_screen.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/points/data/points_repository.dart';
import 'package:jovx_flutter_clean/features/points/domain/points_models.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _token(String role) =>
    'h.${base64Url.encode(utf8.encode(jsonEncode({'iss': 'jovx', 'sub': 's-1', 'role': role}))).replaceAll('=', '')}.s';

class _Sessions extends SessionStore {
  StoredSession? stored;
  @override
  StoredSession? get currentMember => stored;
  @override
  int get memberGeneration => 0;
  @override
  String? get memberIdentity => stored?.accessToken;
  @override
  Future<StoredSession?> readMember() async => stored;
  @override
  Future<void> writeMember(
    StoredSession session, {
    int? expectedGeneration,
  }) async => stored = session;
  @override
  Future<void> clearPartner() async {}
  @override
  Future<void> clearMember() async => stored = null;
}

class _Cache extends AppCache {
  @override
  Future<void> saveMember(MemberSnapshot member) async {}
  @override
  Future<void> clearMember() async {}
}

class _Home extends HomeBootstrapRepository {
  @override
  Future<HomeBootstrapSnapshot> load() async =>
      throw JovxApiException('NETWORK_ERROR');
}

class _Members extends MemberRepository {
  _Members({required this.family, this.expired = false, this.holderName = ''});
  final bool family;
  final bool expired;
  final String holderName;

  @override
  Future<MemberSnapshot> me() async => MemberSnapshot(
    name: family ? 'ابن العضو' : 'صاحب البطاقة',
    phone: '+963911111111',
    memberNumber: 'JVX-000042',
    status: expired ? 'expired' : 'active',
    planNameAr: 'ذهبية',
    expiresAt: expired
        ? DateTime(2020)
        : DateTime.now().add(const Duration(days: 30)),
    familySlots: family ? 0 : 3,
    daysRemaining: expired ? 0 : 30,
    savings: 0,
    points: 0,
    avatarUrl: '',
    membershipKind: family ? 'family' : 'primary',
    primaryMembershipId: '',
    recentTransactions: const [],
    holderName: holderName,
  );
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions, _Members members)
    : super(
        sessions: sessions,
        cache: _Cache(),
        memberRepo: members,
        homeBootstrapRepo: _Home(),
      );
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

Future<JovxController> _signedIn({
  required bool family,
  bool expired = false,
  String holderName = '',
}) async {
  SharedPreferences.setMockInitialValues({});
  final controller = _Controller(
    _Sessions(),
    _Members(family: family, expired: expired, holderName: holderName),
  );
  await controller.acceptMemberSession(
    StoredSession(
      accessToken: _token(family ? 'FAMILY_MEMBER' : 'MEMBER'),
      refreshToken: 'r1.${'A' * 43}',
    ),
  );
  await controller.refreshMember();
  return controller;
}

Widget _app(Widget home, {double scale = 1}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: Directionality(textDirection: TextDirection.rtl, child: child!),
  ),
  home: home,
);

void _size(WidgetTester t, {double width = 400, double height = 4000}) {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

/// The points repository of a family member's page: the balance only. Any
/// ledger request fails the test.
class _BalanceOnlyPoints extends PointsRepository {
  int balanceReads = 0;
  int ledgerReads = 0;

  @override
  Future<PointsSnapshot> loadBalanceOnly() async {
    balanceReads++;
    return PointsSnapshot.fromJson({
      'balance': 1234,
      'available_balance': 1234,
      'frozen_balance': 0,
      'membership_active': true,
      'wallet_status': 'active',
      'rows': const [],
      'has_more': false,
    });
  }

  @override
  Future<PointsSnapshot> load() async {
    ledgerReads++;
    throw StateError('a family member must not read the ledger');
  }

  @override
  Future<PointsSnapshot> loadHistory({
    String filter = 'all',
    Map<String, dynamic>? cursor,
  }) async {
    ledgerReads++;
    throw StateError('a family member must not read the history');
  }
}

/// The holder's family on the card tab: two members, one with points and one
/// from an older server that does not say.
class _CardFamily implements FamilyRepository {
  _CardFamily({this.accounts = const []});
  final List<FamilyAccount> accounts;

  @override
  Future<FamilyOverview> loadOverview() async =>
      FamilyOverview(slots: 3, used: accounts.length, accounts: accounts);
  @override
  Future<FamilyWallet> loadWallet() async =>
      const FamilyWallet(familySavings: 0, personalSavings: 0, points: 0);
  @override
  Future<FamilyAccount> create({
    required String requestId,
    required String name,
    required String phone,
    required String pin,
  }) => throw UnimplementedError();
  @override
  Future<void> resetPin(String accountId, String pin) async {}
  @override
  Future<void> remove(String accountId) async {}
}

/// The holder's points page: the balance and nothing to load besides.
class _HolderPoints extends PointsRepository {
  @override
  Future<PointsSnapshot> load() async => PointsSnapshot.fromJson({
    'balance': 1234,
    'available_balance': 1234,
    'frozen_balance': 0,
    'membership_active': true,
    'wallet_status': 'active',
    'rows': const [],
    'has_more': false,
  });
}

/// Lets the card tab's own 15 s scan-token timeout run out, then closes it.
Future<void> _endCard(WidgetTester t) async {
  await t.pump(const Duration(seconds: 16));
  await t.pumpWidget(const SizedBox());
}

void main() {
  group('holder-only sheet', () {
    testWidgets('shows the title, one sentence and a single close button', (
      t,
    ) async {
      _size(t, width: 320, height: 700);
      await t.pumpWidget(
        _app(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showHolderOnlySheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('gate-sheet-title')), findsOneWidget);
      expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
      expect(find.text(JovxFamilyStrings.holderOnlyBody), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
      await t.tap(find.byKey(const Key('holder-only-close')));
      await t.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsNothing);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('does not overflow at 320 px, text scale $scale, RTL', (
        t,
      ) async {
        _size(t, width: 320, height: 700);
        await t.pumpWidget(
          _app(
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showFamilyBuyCardSheet(
                    context,
                    controller: JovxController(),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
            scale: scale,
          ),
        );
        await t.tap(find.text('open'));
        await t.pumpAndSettle();
        expect(find.byKey(const Key('family-buy-card')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });

  group('profile', () {
    testWidgets('a family member sees no family row; the holder does', (
      t,
    ) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: family)));
      await t.pump();
      expect(find.byKey(const Key('profile-family-row')), findsNothing);
      expect(find.text('العائلة'), findsNothing);

      final holder = await _signedIn(family: false);
      addTearDown(holder.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: holder)));
      await t.pump();
      expect(find.byKey(const Key('profile-family-row')), findsOneWidget);
    });

    testWidgets('the points figure is the family balance, never «my points»', (
      t,
    ) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: family)));
      await t.pump();
      expect(find.text(JovxFamilyStrings.holderBalanceLabel), findsOneWidget);
      expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsOneWidget);
      expect(find.text('نقاطك'), findsNothing);
      expect(find.text('نقاطي'), findsNothing);
      expect(find.text('رصيدي'), findsNothing);

      final holder = await _signedIn(family: false);
      addTearDown(holder.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: holder)));
      await t.pump();
      expect(find.text('نقاطك'), findsOneWidget);
      expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsNothing);
    });

    testWidgets('the holder-only items show locked and open the sheet', (
      t,
    ) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: family)));
      await t.pump();
      for (final key in const [
        'profile-locked-details',
        'profile-locked-privacy',
        'profile-locked-delete',
        'profile-locked-support',
        'profile-avatar-badge',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
        await t.ensureVisible(find.byKey(Key(key)));
        await t.tap(find.byKey(Key(key)));
        await t.pumpAndSettle();
        expect(
          find.text(JovxFamilyStrings.holderOnlyTitle),
          findsOneWidget,
          reason: key,
        );
        await t.tap(find.byKey(const Key('holder-only-close')));
        await t.pumpAndSettle();
        expect(
          find.text(JovxFamilyStrings.holderOnlyTitle),
          findsNothing,
          reason: key,
        );
      }
    });

    testWidgets('his own PIN item opens a PIN-only security screen', (t) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: family)));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('profile-family-security')));
      await t.tap(find.byKey(const Key('profile-family-security')));
      await t.pumpAndSettle();
      expect(find.byType(AccountSecurityScreen), findsOneWidget);
      expect(find.byKey(const Key('security-change-pin')), findsOneWidget);
      expect(find.text('سياسة الخصوصية'), findsNothing);
      expect(find.text('الشروط والأحكام'), findsNothing);
      expect(find.text('حذف الحساب والبيانات'), findsNothing);
    });

    testWidgets('the holder keeps the full security screen', (t) async {
      _size(t);
      final holder = await _signedIn(family: false);
      addTearDown(holder.dispose);
      await t.pumpWidget(_app(ProfileScreen(controller: holder)));
      await t.pump();
      expect(find.byKey(const Key('profile-locked-details')), findsNothing);
      await t.tap(find.text('الأمان والخصوصية'));
      await t.pumpAndSettle();
      expect(find.text('سياسة الخصوصية'), findsOneWidget);
      expect(find.text('حذف الحساب والبيانات'), findsOneWidget);
    });

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
        'the family member profile does not overflow at 320 px, scale $scale, RTL',
        (t) async {
          _size(t, width: 320);
          final family = await _signedIn(family: true);
          addTearDown(family.dispose);
          await t.pumpWidget(
            _app(ProfileScreen(controller: family), scale: scale),
          );
          await t.pump();
          expect(t.takeException(), isNull);
        },
      );
    }
  });

  group('points page', () {
    testWidgets(
      'a family member sees only the holder balance and asks for no ledger',
      (t) async {
        _size(t, height: 900);
        final family = await _signedIn(family: true);
        addTearDown(family.dispose);
        final repository = _BalanceOnlyPoints();
        await t.pumpWidget(
          _app(PointsScreen(controller: family, repository: repository)),
        );
        await t.pumpAndSettle();
        expect(repository.balanceReads, 1);
        expect(repository.ledgerReads, 0);
        expect(find.text(JovxFamilyStrings.holderBalanceLabel), findsOneWidget);
        expect(find.text('1,234'), findsOneWidget);
        // One sentence under the figure on this page; the shorter line of the
        // other screens is not repeated beside it.
        expect(find.text(JovxFamilyStrings.pointsPageHolderNote), findsOneWidget);
        expect(find.text(JovxFamilyStrings.pointsGoToHolder), findsNothing);
        expect(find.byKey(const Key('points-holder-note')), findsOneWidget);
        expect(find.byKey(const Key('points-history-action')), findsNothing);
        expect(find.byTooltip('تفاصيل النقاط'), findsNothing);
        expect(find.textContaining('مساهمتك'), findsNothing);
        expect(find.textContaining('مصادر نقاطك'), findsNothing);
        expect(find.textContaining('حوّل نقاطك'), findsNothing);
        expect(find.textContaining('رصيد نقاطي'), findsNothing);
      },
    );

    testWidgets(
      'the history-only entry shows the balance page for him, without a request',
      (t) async {
        _size(t, height: 900);
        final family = await _signedIn(family: true);
        addTearDown(family.dispose);
        final repository = _BalanceOnlyPoints();
        await t.pumpWidget(
          _app(
            PointsScreen(
              controller: family,
              repository: repository,
              historyOnly: true,
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(repository.ledgerReads, 0);
        expect(find.text(JovxFamilyStrings.holderBalanceLabel), findsOneWidget);
      },
    );

    testWidgets('does not overflow at 320 px, scale 2.0, RTL', (t) async {
      _size(t, width: 320, height: 900);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(
        _app(
          PointsScreen(controller: family, repository: _BalanceOnlyPoints()),
          scale: 2,
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });

  group('points page header', () {
    testWidgets('the holder has the same header without the family sentence', (
      t,
    ) async {
      _size(t, height: 900);
      final holder = await _signedIn(family: false);
      addTearDown(holder.dispose);
      await t.pumpWidget(
        _app(PointsScreen(controller: holder, repository: _HolderPoints())),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('points-balance')), findsOneWidget);
      expect(find.text('رصيد نقاطي'), findsOneWidget);
      expect(find.text('1,234'), findsOneWidget);
      expect(find.byKey(const Key('points-holder-note')), findsNothing);
      expect(find.text(JovxFamilyStrings.pointsPageHolderNote), findsNothing);
      expect(find.text(JovxFamilyStrings.holderBalanceLabel), findsNothing);
    });
  });

  group('memberSavings', () {
    Future<JovxController> session({required bool holderShapedMember}) async {
      SharedPreferences.setMockInitialValues({});
      final controller = _Controller(
        _Sessions(),
        _Members(family: !holderShapedMember),
      );
      await controller.acceptMemberSession(
        StoredSession(
          accessToken: _token('FAMILY_MEMBER'),
          refreshToken: 'r1.${'A' * 43}',
        ),
      );
      controller.savingsSnapshot = SavingsSnapshot.fromJson({
        'total_savings': 30000,
        'personal_savings': 10000,
        'family_total_savings': 30000,
        'is_family': true,
        'summary': {'confirmed_count': 2},
      });
      return controller;
    }

    test('a family session without a loaded member is his personal savings', () async {
      final c = await session(holderShapedMember: true);
      addTearDown(c.dispose);
      expect(c.member, isNull);
      expect(c.isFamilyAccount, isTrue);
      expect(c.memberSavings, 10000);
    });

    test('a family session with a stale holder-shaped member is still personal', () async {
      final c = await session(holderShapedMember: true);
      addTearDown(c.dispose);
      await c.refreshMember();
      expect(c.member?.isFamily, isFalse);
      expect(c.isFamilyAccount, isTrue);
      expect(c.memberSavings, 10000);
    });

    test('the holder keeps the household figure', () async {
      final c = await _signedIn(family: false);
      addTearDown(c.dispose);
      c.savingsSnapshot = SavingsSnapshot.fromJson({
        'total_savings': 30000,
        'personal_savings': 10000,
        'family_total_savings': 30000,
        'summary': {'confirmed_count': 2},
      });
      expect(c.memberSavings, 30000);
    });
  });

  group('scratch card and watch and earn', () {
    testWidgets('the holder keeps «coming soon»', (t) async {
      _size(t, height: 700);
      await t.pumpWidget(_app(const Scaffold(body: DailyRewardHomeCard())));
      await t.tap(find.byKey(const ValueKey('daily-reward-action')));
      await t.pump();
      expect(find.text(DailyRewardHomeCard.comingSoonMessage), findsOneWidget);
      expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsNothing);
    });

    testWidgets(
      'the family member gets the locked sheet and a buy-your-card button',
      (t) async {
        _size(t, height: 700);
        var activation = 0;
        await t.pumpWidget(
          _app(
            Scaffold(
              body: Builder(
                builder: (context) => DailyRewardHomeCard(
                  onFamilyTap: () => showFamilyBuyCardSheet(
                    context,
                    controller: JovxController(),
                    activationBuilder: (inner) {
                      activation++;
                      return Scaffold(
                        body: TextButton(
                          key: const Key('fake-done'),
                          onPressed: () => Navigator.of(inner).pop(true),
                          child: const Text('activation-page'),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await t.tap(find.byKey(const ValueKey('daily-reward-action')));
        await t.pumpAndSettle();
        expect(find.text(DailyRewardHomeCard.comingSoonMessage), findsNothing);
        expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
        expect(find.text(JovxFamilyStrings.holderOnlyBuyBody), findsOneWidget);
        expect(find.text(JovxFamilyStrings.buyOwnCard), findsOneWidget);
        await t.tap(find.byKey(const Key('family-buy-card')));
        await t.pumpAndSettle();
        expect(activation, 1);
        expect(find.text('activation-page'), findsOneWidget);
        expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsNothing);
        // A finished activation opens the sign-in screen on top (2026-12-17).
        await t.tap(find.byKey(const Key('fake-done')));
        await t.pump();
        await t.pump(const Duration(seconds: 1));
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets('the visitor keeps his own sheet', (t) async {
      _size(t, height: 700);
      var visitor = 0;
      await t.pumpWidget(
        _app(
          Scaffold(body: DailyRewardHomeCard(onVisitorTap: () => visitor++)),
        ),
      );
      await t.tap(find.byKey(const ValueKey('daily-reward-action')));
      await t.pump();
      expect(visitor, 1);
      expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsNothing);
    });
  });

  group('card tab', () {
    testWidgets(
      'a family member sees his name, a family line and no family overview',
      (t) async {
        _size(t);
        final family = await _signedIn(family: true, holderName: 'سامر');
        addTearDown(family.dispose);
        await t.pumpWidget(_app(CardScreen(controller: family)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text('ابن العضو'), findsOneWidget);
        expect(
          find.text(JovxFamilyStrings.cardUnderFamily('سامر')),
          findsOneWidget,
        );
        expect(find.text(JovxFamilyStrings.membersTitle), findsNothing);
        await _endCard(t);
      },
    );

    testWidgets('without the holder name the line is fixed', (t) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(CardScreen(controller: family)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(
        find.text(JovxFamilyStrings.cardUnderFamilyFallback),
        findsOneWidget,
      );
      await _endCard(t);
    });

    testWidgets(
      'the holder has no family line and still sees the family overview',
      (t) async {
        _size(t);
        final holder = await _signedIn(family: false);
        addTearDown(holder.dispose);
        await t.pumpWidget(_app(CardScreen(controller: holder)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byKey(const Key('card-under-family')), findsNothing);
        expect(find.text(JovxFamilyStrings.membersTitle), findsOneWidget);
        // The test font (Ahem) is wider than the app's: the unchanged holder
        // overview header overflows here; this test is about what shows.
        t.takeException();
        await _endCard(t);
      },
    );

    testWidgets(
      'the family card says «إعدادات», shows points under each person and opens the family page',
      (t) async {
        _size(t);
        final holder = await _signedIn(family: false);
        addTearDown(holder.dispose);
        holder.acceptAuthoritativePointsBalance(2500);
        await t.pumpWidget(
          _app(
            CardScreen(
              controller: holder,
              familyRepository: _CardFamily(
                accounts: const [
                  FamilyAccount(id: 'a1', name: 'سامر', phone: '0911', pointsEarned: 1200),
                  FamilyAccount(id: 'a2', name: 'ليلى', phone: '0922'),
                ],
              ),
            ),
          ),
        );
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        await t.pump(const Duration(milliseconds: 300));
        // The holder: his own balance under «أساسي»; the member: pointsEarned;
        // the member without the figure (older server): nothing, not 0.
        final unit = JovxFamilyStrings.pointsUnit;
        expect(find.text('2,500 $unit'), findsOneWidget);
        expect(find.text('1,200 $unit'), findsOneWidget);
        expect(find.byKey(const Key('card-family-points')), findsNWidgets(2));
        expect(find.text('0 $unit'), findsNothing);
        expect(find.text('إضافة فرد'), findsNothing);
        expect(find.text('إدارة'), findsNothing);
        expect(find.text(JovxFamilyStrings.cardSettings), findsOneWidget);
        await t.ensureVisible(find.byKey(const Key('card-family-settings')));
        await t.tap(find.byKey(const Key('card-family-settings')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        expect(find.byType(FamilyScreen), findsOneWidget);
        await _endCard(t);
      },
    );

    testWidgets(
      'the family card does not overflow at 320 px, scale 2.0, holder and four members',
      (t) async {
        _size(t, width: 320, height: 900);
        await t.pumpWidget(
          _app(
            Scaffold(
              body: SingleChildScrollView(
                child: FamilyOverviewCard(
                  memberName: 'صاحب البطاقة',
                  memberStatus: 'active',
                  holderPoints: 99999,
                  overview: FamilyOverview(
                    slots: 4,
                    used: 4,
                    accounts: [
                      for (var i = 1; i <= 4; i++)
                        FamilyAccount(
                          id: 'a$i',
                          name: 'فرد $i',
                          phone: '09$i',
                          pointsEarned: 12345,
                        ),
                    ],
                  ),
                  loading: false,
                  error: '',
                  onManage: () {},
                ),
              ),
            ),
            scale: 2,
          ),
        );
        await t.pump();
        expect(find.text(JovxFamilyStrings.membersTitle), findsOneWidget);
        expect(find.byKey(const Key('card-family-points')), findsNWidgets(5));
        expect(t.takeException(), isNull);
      },
    );

    testWidgets('the support button is locked for a family member', (t) async {
      _size(t);
      final family = await _signedIn(family: true);
      addTearDown(family.dispose);
      await t.pumpWidget(_app(CardScreen(controller: family)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      await t.ensureVisible(find.byKey(const Key('card-support-button')));
      await t.tap(find.byKey(const Key('card-support-button')));
      await t.pumpAndSettle();
      expect(find.text(JovxFamilyStrings.holderOnlyTitle), findsOneWidget);
      await _endCard(t);
    });

    testWidgets(
      'the holder membership has ended: the message, no renewal button',
      (t) async {
        _size(t);
        final family = await _signedIn(family: true, expired: true);
        addTearDown(family.dispose);
        await t.pumpWidget(_app(CardScreen(controller: family)));
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        expect(
          find.text(JovxFamilyStrings.holderMembershipEnded),
          findsOneWidget,
        );
        expect(find.textContaining('تجديد العضوية'), findsNothing);
        expect(find.text('إعادة المحاولة'), findsNothing);
        await _endCard(t);
      },
    );

    test(
      'the server expiry code reads as the holder message for a family member only',
      () {
        expect(
          memberCardError('MEMBERSHIP_EXPIRED', family: true),
          JovxFamilyStrings.holderMembershipEnded,
        );
        expect(memberCardError('MEMBERSHIP_EXPIRED'), 'انتهت صلاحية العضوية.');
      },
    );
  });
}
