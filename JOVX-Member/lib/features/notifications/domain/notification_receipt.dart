/// Whose balance the points of a purchase joined.
enum NotificationPointsFor {
  /// This account's own balance.
  self,

  /// The card holder's balance: the buyer is a family member.
  holder,
}

/// The numbers of a purchase notice, exactly as the server sent them in the
/// notification's `data`. Nothing here is computed or read from the body text.
class NotificationReceipt {
  /// What the buyer paid; null on the card holder's notice of a family
  /// member's purchase, and on any notice that did not carry it.
  final int? paid;

  /// What the purchase saved; null when the server sent none.
  final int? saved;

  /// The points earned; 0 when the server sent none.
  final int points;

  final NotificationPointsFor pointsFor;

  const NotificationReceipt({
    this.paid,
    this.saved,
    this.points = 0,
    this.pointsFor = NotificationPointsFor.self,
  });

  /// The `SALE_RECEIPT` notification's `data`; null when it carries none of
  /// the numbers (a notification from before the server sent them).
  static NotificationReceipt? fromData(Map<String, String> data) {
    final paid = _amount(data['paid']);
    final saved = _amount(data['saved']);
    final points = _amount(data['points']);
    if (paid == null && saved == null && points == null) return null;
    return NotificationReceipt(
      paid: paid,
      saved: saved,
      points: points ?? 0,
      pointsFor: data['pointsFor'] == 'HOLDER' ? NotificationPointsFor.holder : NotificationPointsFor.self,
    );
  }
}

/// A whole, non-negative number sent as a string; null when absent or not one.
int? _amount(String? raw) {
  final value = int.tryParse(raw?.trim() ?? '');
  return value == null || value < 0 ? null : value;
}
