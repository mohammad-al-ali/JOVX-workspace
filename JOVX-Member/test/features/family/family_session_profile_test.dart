import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_family_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/app_cache.dart';
import 'package:jovx_flutter_clean/core/storage/member_session_identity.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/home/data/home_bootstrap_repository.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/presentation/member_location_tile.dart';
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
  Future<void> writeMember(StoredSession session, {int? expectedGeneration}) async => stored = session;
  @override
  Future<StoredSession?> readPartner() async => null;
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
  Future<HomeBootstrapSnapshot> load() async => throw JovxApiException('NETWORK_ERROR');
}

class _Members extends MemberRepository {
  @override
  Future<MemberSnapshot> me() async => const MemberSnapshot(
        name: 'ابن العضو',
        phone: '+963911111111',
        memberNumber: 'JVX-000042',
        status: 'active',
        planNameAr: 'ذهبية',
        expiresAt: null,
        familySlots: 0,
        daysRemaining: 30,
        savings: 0,
        points: 0,
        avatarUrl: '',
        membershipKind: 'family',
        primaryMembershipId: '',
        recentTransactions: [],
      );
}

class _Controller extends JovxController {
  _Controller(_Sessions sessions)
      : super(sessions: sessions, cache: _Cache(), memberRepo: _Members(), homeBootstrapRepo: _Home());
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
}

void main() {
  test('the role in the access token tells a family session from a card holder session', () {
    StoredSession session(String token) => StoredSession(accessToken: token, refreshToken: 'r1.${'A' * 43}');
    expect(memberSessionRole(_token('FAMILY_MEMBER')), familyMemberRole);
    expect(isFamilyMemberSession(session(_token('FAMILY_MEMBER'))), isTrue);
    expect(isFamilyMemberSession(session(_token('MEMBER'))), isFalse);
    expect(isFamilyMemberSession(session('not-a-jwt')), isFalse);
    expect(isFamilyMemberSession(null), isFalse);
  });

  testWidgets("a family account's profile offers no card holder actions", (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sessions = _Sessions();
    final controller = _Controller(sessions);
    await controller.acceptMemberSession(
      StoredSession(accessToken: _token('FAMILY_MEMBER'), refreshToken: 'r1.${'A' * 43}'),
    );
    await controller.refreshMember();
    expect(controller.isFamilyAccount, isTrue);

    // Tall enough for the whole list to be built.
    tester.view.physicalSize = const Size(900, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ProfileScreen(controller: controller)));
    await tester.pump();

    expect(find.text('ابن العضو'), findsOneWidget);
    expect(find.text('العائلة'), findsOneWidget);
    expect(find.byKey(const Key('profile-family-privacy')), findsOneWidget);
    expect(find.text(JovxFamilyStrings.accountPrivacyTitle), findsOneWidget);
    // /member/me, PIN recovery, location, support and the picture are the card holder's.
    expect(find.text('بياناتي الشخصية'), findsNothing);
    expect(find.text('الأمان والخصوصية'), findsNothing);
    expect(find.text('خدمة العملاء'), findsNothing);
    expect(find.byType(MemberLocationTile), findsNothing);
    expect(find.byTooltip('تغيير الصورة'), findsNothing);
    controller.dispose();
  });
}
