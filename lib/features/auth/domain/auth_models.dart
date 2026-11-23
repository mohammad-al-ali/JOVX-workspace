class MemberHint {
  final String? memberNumber;
  final String? fullName;
  final String? phone;
  const MemberHint({this.memberNumber, this.fullName, this.phone});

  factory MemberHint.fromJson(Map<String, dynamic>? json) => MemberHint(
        memberNumber: json?['member_number']?.toString(),
        fullName: json?['full_name']?.toString(),
        phone: json?['phone']?.toString(),
      );
}
