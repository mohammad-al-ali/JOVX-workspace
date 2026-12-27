import 'dart:math';

/// A PIN too easy to guess. The server refuses these too (`PIN_TOO_WEAK`);
/// checking here only answers sooner.
bool isWeakTemporaryPin(String value) =>
    RegExp(r'^(\d)\1{5}$').hasMatch(value) || const {'123456', '654321'}.contains(value);

/// A fresh six-digit PIN to hand to a partner once.
String newTemporaryPin([Random? random]) {
  final source = random ?? Random.secure();
  while (true) {
    final pin = (100000 + source.nextInt(900000)).toString();
    if (!isWeakTemporaryPin(pin)) return pin;
  }
}
