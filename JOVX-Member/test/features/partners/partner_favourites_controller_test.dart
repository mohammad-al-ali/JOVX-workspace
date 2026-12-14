import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partners_page_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart'
    show JovxApiException;
import 'package:jovx_flutter_clean/features/partners/domain/partner_favourites_repository.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_favourites_controller.dart';

/// The server's favourites, one list per account. Reads and writes wait for
/// the test when asked to.
class _Server implements PartnerFavouritesRepository {
  _Server(this.account);

  /// Who the next request is made for (the test switches it with the
  /// controller's account).
  final String? Function() account;
  final marked = <String, Set<String>>{};
  final sets = <(String?, String, bool)>[];
  int reads = 0;

  Completer<void>? readGate;
  Completer<void>? writeGate;
  Object? writeError;
  Object? readError;

  @override
  Future<Set<String>> ids() async {
    reads++;
    final who = account();
    final answer = {...?marked[who]};
    await readGate?.future;
    final error = readError;
    if (error != null) throw error;
    return answer;
  }

  @override
  Future<void> set(String partnerId, {required bool favourite}) async {
    sets.add((account(), partnerId, favourite));
    await writeGate?.future;
    final error = writeError;
    if (error != null) throw error;
    final list = marked.putIfAbsent(account()!, () => {});
    favourite ? list.add(partnerId) : list.remove(partnerId);
  }
}

void main() {
  late String? who;
  late _Server server;
  late PartnerFavouritesController favourites;

  setUp(() {
    who = 'holder';
    server = _Server(() => who);
    favourites = PartnerFavouritesController(
      repository: server,
      account: () => who,
    );
  });
  tearDown(() => favourites.dispose());

  group('load', () {
    test('reads the signed-in account\'s partners once', () async {
      server.marked['holder'] = {'p-1', 'p-2'};
      expect(favourites.loaded, isFalse);
      await favourites.load();
      expect(favourites.loaded, isTrue);
      expect(favourites.ids, {'p-1', 'p-2'});
      expect(favourites.isFavourite('p-1'), isTrue);
      expect(favourites.isFavourite('p-9'), isFalse);

      await favourites.load();
      expect(server.reads, 1, reason: 'asked again only when forced');
      await favourites.load(force: true);
      expect(server.reads, 2);
    });

    test('two calls at once share one read', () async {
      server.readGate = Completer();
      final first = favourites.load();
      final second = favourites.load(force: true);
      server.readGate!.complete();
      await Future.wait([first, second]);
      expect(server.reads, 1);
    });

    test('signed out, nothing is read and nothing is held', () async {
      who = null;
      await favourites.load();
      expect(server.reads, 0);
      expect(favourites.signedIn, isFalse);
      expect(favourites.loaded, isFalse);
      expect(favourites.ids, isEmpty);
    });

    test(
      'a failed read keeps the hearts and says so; the next read heals',
      () async {
        server.marked['holder'] = {'p-1'};
        await favourites.load();
        server.readError = JovxApiException('NETWORK_ERROR');
        await favourites.load(force: true);
        expect(favourites.loadFailed, isTrue);
        expect(favourites.ids, {'p-1'});

        server.readError = null;
        server.marked['holder'] = {'p-1', 'p-2'};
        await favourites.load(force: true);
        expect(favourites.loadFailed, isFalse);
        expect(favourites.ids, {'p-1', 'p-2'});
      },
    );

    test('a failed first read is read again by the next call', () async {
      server.readError = JovxApiException('NETWORK_ERROR');
      await favourites.load();
      expect(favourites.loaded, isFalse);
      expect(favourites.loadFailed, isTrue);
      server.readError = null;
      await favourites.load();
      expect(favourites.loaded, isTrue);
      expect(server.reads, 2);
    });

    test('tells its listeners when the list arrives', () async {
      server.marked['holder'] = {'p-1'};
      var heard = 0;
      favourites.addListener(() => heard++);
      await favourites.load();
      expect(heard, greaterThan(0));
    });
  });

  group('toggle', () {
    test(
      'turns the heart at once and keeps it when the server accepts',
      () async {
        await favourites.load();
        server.writeGate = Completer();
        final seen = <bool>[];
        favourites.addListener(() => seen.add(favourites.isFavourite('p-1')));

        final pending = favourites.toggle('p-1');
        expect(favourites.isFavourite('p-1'), isTrue, reason: 'optimistic');
        server.writeGate!.complete();
        final outcome = await pending;

        expect(outcome.favourite, isTrue);
        expect(outcome.error, isNull);
        expect(favourites.isFavourite('p-1'), isTrue);
        expect(server.sets, [('holder', 'p-1', true)]);
        expect(seen.first, isTrue);
      },
    );

    test('toggling a favourite removes it', () async {
      server.marked['holder'] = {'p-1'};
      await favourites.load();
      final outcome = await favourites.toggle('p-1');
      expect(outcome.favourite, isFalse);
      expect(favourites.isFavourite('p-1'), isFalse);
      expect(server.sets, [('holder', 'p-1', false)]);
      expect(server.marked['holder'], isEmpty);
    });

    test('a refusal turns the heart back and says why', () async {
      await favourites.load();
      server.writeError = JovxApiException('HTTP_500', status: 500);
      final outcome = await favourites.toggle('p-1');
      expect(outcome.favourite, isNull);
      expect(outcome.error, JovxPartnersPageStrings.favoriteFailed);
      expect(favourites.isFavourite('p-1'), isFalse);
    });

    test('a refusal while switching a heart off turns it on again', () async {
      server.marked['holder'] = {'p-1'};
      await favourites.load();
      server.writeError = JovxApiException('NETWORK_ERROR');
      final outcome = await favourites.toggle('p-1');
      expect(outcome.error, isNotNull);
      expect(favourites.isFavourite('p-1'), isTrue);
    });

    test('a partner the server no longer shows has its own message', () async {
      await favourites.load();
      server.writeError = JovxApiException('PARTNER_NOT_FOUND', status: 404);
      final outcome = await favourites.toggle('p-1');
      expect(outcome.error, JovxPartnersPageStrings.favoritePartnerGone);
      expect(favourites.isFavourite('p-1'), isFalse);
    });

    test('a second tap on the same partner while the first is on its way '
        'sends nothing', () async {
      await favourites.load();
      server.writeGate = Completer();
      final first = favourites.toggle('p-1');
      final second = await favourites.toggle('p-1');
      expect(second.favourite, isNull);
      expect(second.error, isNull);
      server.writeGate!.complete();
      await first;
      expect(server.sets, hasLength(1));
      expect(favourites.isFavourite('p-1'), isTrue);
    });

    test('different partners can be on their way together', () async {
      await favourites.load();
      server.writeGate = Completer();
      final a = favourites.toggle('p-1');
      final b = favourites.toggle('p-2');
      server.writeGate!.complete();
      await Future.wait([a, b]);
      expect(favourites.ids, {'p-1', 'p-2'});
    });

    test('a guest cannot toggle: nothing is sent', () async {
      who = null;
      final outcome = await favourites.toggle('p-1');
      expect(outcome.favourite, isNull);
      expect(outcome.error, isNull);
      expect(server.sets, isEmpty);
      expect(favourites.isFavourite('p-1'), isFalse);
    });

    test('a read that was answered before the tap does not undo it', () async {
      server.readGate = Completer();
      final read = favourites.load();
      // The tap happens and is accepted while the read is still on its way,
      // and the read answers with the list from before the tap.
      await favourites.toggle('p-1');
      server.readGate!.complete();
      await read;
      expect(favourites.isFavourite('p-1'), isTrue);
    });

    test('a read that was answered before a refused tap keeps the server\'s '
        'list', () async {
      server.marked['holder'] = {'p-1'};
      server.readGate = Completer();
      final read = favourites.load();
      server.writeError = JovxApiException('HTTP_500', status: 500);
      await favourites.toggle('p-1');
      server.readGate!.complete();
      await read;
      expect(favourites.isFavourite('p-1'), isTrue);
    });

    test(
      'a tap while the heart is still being saved survives a read',
      () async {
        server.writeGate = Completer();
        final tap = favourites.toggle('p-1');
        server.readGate = Completer();
        final read = favourites.load(force: true);
        server.readGate!.complete();
        await read;
        expect(favourites.isFavourite('p-1'), isTrue);
        server.writeGate!.complete();
        await tap;
        expect(favourites.isFavourite('p-1'), isTrue);
      },
    );
  });

  group('accounts', () {
    test('signing out clears the hearts', () async {
      server.marked['holder'] = {'p-1'};
      await favourites.load();
      expect(favourites.isFavourite('p-1'), isTrue);
      who = null;
      expect(favourites.isFavourite('p-1'), isFalse, reason: 'at once');
      expect(favourites.ids, isEmpty);
      favourites.clear();
      expect(favourites.loaded, isFalse);
      who = 'holder';
      expect(
        favourites.isFavourite('p-1'),
        isFalse,
        reason: 'the same account signing in again reads its list again',
      );
      await favourites.load();
      expect(favourites.isFavourite('p-1'), isTrue);
      expect(server.reads, 2);
    });

    test('another account never sees the holder\'s hearts, even before its '
        'own list arrives', () async {
      server.marked['holder'] = {'p-1'};
      server.marked['family'] = {'p-2'};
      await favourites.load();
      who = 'family';
      expect(favourites.isFavourite('p-1'), isFalse);
      expect(favourites.ids, isEmpty);

      await favourites.load();
      expect(favourites.ids, {'p-2'});
      expect(favourites.isFavourite('p-1'), isFalse);
      expect(server.reads, 2, reason: 'another account is read again');
    });

    test('the holder\'s own list after the family account left', () async {
      server.marked['holder'] = {'p-1'};
      server.marked['family'] = {'p-2'};
      await favourites.load();
      who = 'family';
      await favourites.load();
      who = 'holder';
      await favourites.load();
      expect(favourites.ids, {'p-1'});
    });

    test('a read answered after the account changed is dropped', () async {
      server.marked['holder'] = {'private-holder'};
      server.readGate = Completer();
      final read = favourites.load();
      who = 'family';
      server.readGate!.complete();
      await read;
      expect(favourites.ids, isEmpty);
      expect(favourites.isFavourite('private-holder'), isFalse);
      expect(favourites.loaded, isFalse);
    });

    test('a read answered after sign-out is dropped', () async {
      server.marked['holder'] = {'p-1'};
      server.readGate = Completer();
      final read = favourites.load();
      who = null;
      favourites.clear();
      server.readGate!.complete();
      await read;
      expect(favourites.ids, isEmpty);
      expect(favourites.loaded, isFalse);
    });

    test('a write answered after the account changed does not touch the new '
        'account', () async {
      await favourites.load();
      server.writeGate = Completer();
      server.writeError = JovxApiException('HTTP_500');
      final tap = favourites.toggle('p-1');
      who = 'family';
      server.marked['family'] = {'p-1'};
      server.readGate = null;
      await favourites.load();
      expect(favourites.isFavourite('p-1'), isTrue);
      server.writeGate!.complete();
      final outcome = await tap;
      expect(outcome.favourite, isNull);
      expect(outcome.error, isNull, reason: 'it was another account\'s tap');
      expect(
        favourites.isFavourite('p-1'),
        isTrue,
        reason:
            'the failed tap of the first account must not turn the second '
            'account\'s heart off',
      );
    });
  });
}
