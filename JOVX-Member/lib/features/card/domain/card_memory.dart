/// The cards this phone knows to have a PIN, so their holder is asked for it right
/// after the scan (owner decision 2026-12-29). Only a hint about the next screen:
/// the server checks the card and the PIN at every sign-in.
abstract interface class CardMemory {
  /// False when nothing is stored or it cannot be read: the server is asked then.
  Future<bool> knows(String cardCode);

  /// The card was activated or signed in with on this phone. Never throws.
  Future<void> remember(String cardCode);

  /// The next scan asks the server again. Never throws.
  Future<void> forget(String cardCode);
}
