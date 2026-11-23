import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_member_presentation.dart';
import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';

void main() {
  group('member release polish P0', () {
    test('member savings obey the same redenomination contract everywhere', () {
      expect(JovxCurrency.formatSyp(1689033), '16,890.33');
      expect(JovxCurrency.formatSypWithUnit(1689033), '16,890.33 SYP');
      expect(JovxCurrency.format(1689033), '16,890.33');
      expect(JovxCurrency.formatSyp(100000), '1,000');
    });

    test('member number keeps backend convention and LTR-safe value', () {
      expect(JovxMemberPresentation.memberNumber(' jvx-000001 '), 'JVX-000001');
    });

    test('days remaining derives from the actual expiry', () {
      final now = DateTime(2026, 8, 28, 12);
      final expiry = DateTime(2026, 8, 30, 11);
      expect(
        JovxMemberPresentation.daysRemaining(
          expiresAt: expiry,
          fallback: 999,
          now: now,
        ),
        2,
      );
    });

    test('membership states cover release states', () {
      final now = DateTime(2026, 8, 28);
      expect(
        JovxMemberPresentation.state(
          status: 'active',
          expiresAt: DateTime(2026, 9, 5),
          now: now,
        ),
        JovxMembershipState.expiringSoon,
      );
      expect(
        JovxMemberPresentation.state(status: 'suspended', expiresAt: null),
        JovxMembershipState.suspended,
      );
      expect(
        JovxMemberPresentation.state(status: 'inactive', expiresAt: null),
        JovxMembershipState.inactive,
      );
      expect(
        JovxMemberPresentation.state(status: 'active', expiresAt: null),
        JovxMembershipState.active,
      );
    });

    test('member snapshot ignores contradictory server days when expiry exists', () {
      final member = MemberSnapshot(
        name: 'Test', phone: '', memberNumber: 'JVX-000001', status: 'active',
        planNameAr: '', expiresAt: DateTime.now().add(const Duration(days: 5)),
        familySlots: 5, daysRemaining: 99, savings: 1689033, points: 500,
        avatarUrl: '', membershipKind: 'primary', primaryMembershipId: '',
        recentTransactions: const [],
      );
      expect(member.daysRemaining, inInclusiveRange(5, 6));
    });
  });
}
