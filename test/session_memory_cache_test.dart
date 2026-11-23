import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

StoredSession _session(String suffix) => StoredSession(
      accessToken: 'access-$suffix',
      refreshToken: 'refresh-$suffix',
      expiresAt: 2000000000,
    );

void main() {
  test('member clear invalidates RAM immediately', () {
    final manager = SessionManager.instance;
    final session = _session('member-clear');

    manager.setMember(session);
    final before = manager.memberGeneration;
    expect(manager.member, same(session));

    manager.clearMember();

    expect(manager.member, isNull);
    expect(manager.memberHydrated, isTrue);
    expect(manager.memberGeneration, before + 1);
  });

  test('logout generation rejects stale member hydration', () {
    final manager = SessionManager.instance;
    manager.clearMember();

    final staleGeneration = manager.memberGeneration;
    manager.clearMember();
    final currentGeneration = manager.memberGeneration;

    manager.hydrateMember(_session('stale'), staleGeneration);

    expect(currentGeneration, staleGeneration + 1);
    expect(manager.member, isNull);
    expect(manager.memberGeneration, currentGeneration);
  });

  test('partner and courier sessions are independently cached', () {
    final manager = SessionManager.instance;
    final partner = _session('partner');
    final courier = _session('courier');

    manager.setPartner(partner);
    manager.setCourier(courier);

    expect(manager.partner, same(partner));
    expect(manager.courier, same(courier));

    manager.clearPartner();
    expect(manager.partner, isNull);
    expect(manager.courier, same(courier));

    manager.clearCourier();
    expect(manager.courier, isNull);
  });
}
