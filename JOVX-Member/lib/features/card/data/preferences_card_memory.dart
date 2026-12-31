import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/card_memory.dart';

/// [CardMemory] in the app's preferences. The code itself is never stored, only its
/// fingerprint: it is what the printed card proves itself with.
final class PreferencesCardMemory implements CardMemory {
  static const _key = 'jovx.known_cards';

  /// A family's phone holds a few cards; the oldest leaves first.
  static const _limit = 10;

  static String _fingerprint(String cardCode) => sha256.convert(utf8.encode(cardCode)).toString();

  @override
  Future<bool> knows(String cardCode) async {
    try {
      final stored = (await SharedPreferences.getInstance()).getStringList(_key);
      return stored?.contains(_fingerprint(cardCode)) ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> remember(String cardCode) => _change((cards, card) => [card, ...cards].take(_limit).toList(), cardCode);

  @override
  Future<void> forget(String cardCode) => _change((cards, _) => cards, cardCode);

  /// [change] gets the stored cards without this one.
  Future<void> _change(List<String> Function(List<String> cards, String card) change, String cardCode) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final card = _fingerprint(cardCode);
      final others = [...?preferences.getStringList(_key)]..remove(card);
      await preferences.setStringList(_key, change(others, card));
    } on Object {
      // Only a hint: without it the server is asked.
    }
  }
}
