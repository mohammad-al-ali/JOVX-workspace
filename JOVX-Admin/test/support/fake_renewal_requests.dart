import 'package:jovx_admin_flutter/features/renewal_requests/domain/renewal_request.dart';

/// In-memory renewal requests: one pending until reviewed, plus history.
class FakeRenewalRequests implements RenewalRequestRepository {
  FakeRenewalRequests({this.pending = const []});

  List<RenewalRequestRow> pending;
  List<RenewalRequestRow> approved = const [];
  List<RenewalRequestRow> rejected = const [];
  int lists = 0;
  String? lastMemberNumber;
  RenewalRequestStatus? lastStatus;
  final approvals = <(String, RenewalPaymentMethod, String)>[];
  final rejections = <(String, String)>[];
  String? failWith;

  @override
  Future<RenewalRequestPage> list({RenewalRequestStatus status = RenewalRequestStatus.pending, String? memberNumber, int offset = 0}) async {
    lists++;
    lastMemberNumber = memberNumber;
    lastStatus = status;
    return RenewalRequestPage(switch (status) {
      RenewalRequestStatus.approved => approved,
      RenewalRequestStatus.rejected => rejected,
      _ => pending,
    });
  }

  @override
  Future<RenewalRequestRow> approve(String id, {required RenewalPaymentMethod method, String reference = ''}) async {
    if (failWith != null) throw RenewalRequestException(failWith!);
    approvals.add((id, method, reference));
    final row = pending.firstWhere((r) => r.id == id);
    pending = pending.where((r) => r.id != id).toList();
    return row;
  }

  @override
  Future<RenewalRequestRow> reject(String id, {required String note}) async {
    if (failWith != null) throw RenewalRequestException(failWith!);
    rejections.add((id, note));
    final row = pending.firstWhere((r) => r.id == id);
    pending = pending.where((r) => r.id != id).toList();
    return row;
  }
}

RenewalRequestRow renewalRow({
  String id = 'fixture-request',
  RenewalRequestStatus status = RenewalRequestStatus.pending,
  String memberName = 'عضو اختبار',
  String reviewNote = '',
  RenewalPaymentMethod? paymentMethod,
}) =>
    RenewalRequestRow(
      id: id,
      status: status,
      memberNumber: 'JVX-123456',
      memberName: memberName,
      memberPhone: '+963944000111',
      planName: 'سنوية',
      priceAmount: 190000,
      currency: 'SYP',
      durationMonths: 6,
      previousExpiresAt: DateTime.utc(2026, 11, 15, 10),
      previewExpiresAt: DateTime.utc(2027, 5, 15, 10),
      requestedAt: DateTime.utc(2026, 12, 13, 9),
      reviewedAt: status == RenewalRequestStatus.pending ? null : DateTime.utc(2026, 12, 13, 11),
      reviewNote: reviewNote,
      newExpiresAt: status == RenewalRequestStatus.approved ? DateTime.utc(2027, 5, 15, 10) : null,
      paymentMethod: paymentMethod,
    );
