/// How asking the phone's own security went.
enum DeviceUnlockResult {
  /// The owner proved it: fingerprint, face, or the phone's PIN, pattern or password.
  passed,

  /// Cancelled, timed out or not recognised. The app stays closed.
  refused,

  /// The phone has no screen lock at all, so there is nothing to ask.
  unavailable,
}

/// The phone's own security (fingerprint, face, or its screen lock).
abstract interface class DeviceUnlock {
  /// Shows the system prompt with [reason] and waits for the answer.
  Future<DeviceUnlockResult> unlock(String reason);
}
