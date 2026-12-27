import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/cards/domain/card_stock.dart';
import 'package:jovx_admin_flutter/features/cards/presentation/cards_controller.dart';

import '../../support/fake_card_stock.dart';

void main() {
  FakeCardStock stockOf() => FakeCardStock(
    cards: [
      stockCard(),
      stockCard(id: 'sold', code: 'JOVX-000002', status: CardStatus.assigned),
      stockCard(id: 'stopped', code: 'JOVX-000003', status: CardStatus.suspended),
    ],
  );

  test('loads the stock and asks the server for one status', () async {
    final repo = stockOf();
    final c = CardsController(repo);
    await c.load('  ');
    expect(repo.reads, [(null, '')]);
    expect(c.cards, hasLength(3));
    expect(c.counts[CardStatus.inStock], 1);
    expect(c.loading, isFalse);
    expect(c.moreOnServer, isFalse);

    await c.show(CardStatus.suspended, 'JOVX');
    expect(repo.reads.last, (CardStatus.suspended, 'JOVX'));
    expect(c.cards.single.id, 'stopped');
    // The totals stay those of the whole stock.
    expect(c.counts[CardStatus.assigned], 1);
    await c.show(null, '');
    expect(c.cards, hasLength(3));
    c.dispose();
  });

  test('says when the server holds more cards than it returned', () async {
    final repo = stockOf()
      ..countsAnswer = {
        CardStatus.inStock: 250,
        CardStatus.assigned: 1,
        CardStatus.suspended: 1,
      };
    final c = CardsController(repo);
    await c.load('');
    expect(c.moreOnServer, isTrue);
    await c.show(CardStatus.assigned, '');
    expect(c.moreOnServer, isFalse);
    await c.show(CardStatus.inStock, '');
    expect(c.moreOnServer, isTrue);
    // A search narrows the list: the totals say nothing about it.
    await c.load('JOVX');
    expect(c.moreOnServer, isFalse);
    c.dispose();
  });

  test('an older answer cannot replace a newer read', () async {
    final repo = stockOf()
      ..delayedQuery = 'old'
      ..delayed = Completer<CardInventory>();
    final c = CardsController(repo);
    final old = c.load('old');
    await c.load('000002');
    expect(c.cards.single.id, 'sold');
    repo.delayed!.complete(const CardInventory(counts: {}, cards: []));
    await old;
    expect(c.cards.single.id, 'sold');
    expect(c.loading, isFalse);
    c.dispose();
  });

  test('a failed read is named and keeps the loaded cards', () async {
    final repo = stockOf();
    final c = CardsController(repo);
    await c.load('');
    repo.failWith = CardStockFailure.network;
    await c.load('');
    expect(c.failure, CardStockFailure.network);
    expect(c.cards, hasLength(3));
    // Another status never shows the cards of the previous one.
    await c.show(CardStatus.assigned, '');
    expect(c.cards, isEmpty);
    expect(c.failure, CardStockFailure.network);
    c.dispose();
  });

  test('registers a card, remembers the batch and reads the stock again', () async {
    final repo = stockOf();
    final c = CardsController(repo);
    await c.load('');
    final outcome = await c.register(
      batchLabel: ' دفعة 2 ',
      code: 'JOVX-000009',
      query: '',
    );
    expect(outcome, CardRegistration.added);
    expect(repo.registrations, [(' دفعة 2 ', 'JOVX-000009')]);
    expect(c.lastBatchLabel, 'دفعة 2');
    expect(repo.reads, hasLength(2));
    expect(c.cards.first.code, 'JOVX-000009');
    expect(c.saving, isFalse);
    c.dispose();
  });

  test('a known or refused code adds nothing and reads nothing', () async {
    final repo = stockOf()..invalidCodes.add('??');
    final c = CardsController(repo);
    await c.load('');
    expect(
      await c.register(batchLabel: 'B', code: 'JOVX-000001', query: ''),
      CardRegistration.alreadyRegistered,
    );
    expect(
      await c.register(batchLabel: 'B', code: '??', query: ''),
      CardRegistration.invalid,
    );
    expect(repo.reads, hasLength(1));
    expect(c.cards, hasLength(3));
    c.dispose();
  });

  test('a failed registration is named and answers nothing', () async {
    final repo = stockOf()..registrationFailsWith = CardStockFailure.forbidden;
    final c = CardsController(repo);
    await c.load('');
    expect(
      await c.register(batchLabel: 'B', code: 'JOVX-000009', query: ''),
      isNull,
    );
    expect(c.registrationFailure, CardStockFailure.forbidden);
    expect(c.lastBatchLabel, '');
    expect(repo.reads, hasLength(1));
    repo.registrationFailsWith = null;
    expect(
      await c.register(batchLabel: 'B', code: 'JOVX-000009', query: ''),
      CardRegistration.added,
    );
    expect(c.registrationFailure, isNull);
    c.dispose();
  });
}
