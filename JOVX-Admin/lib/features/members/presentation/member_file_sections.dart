import 'package:flutter/material.dart';

import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/member_directory.dart';
import 'member_strings.dart';

/// A titled card of the member file.
class MemberFilePanel extends StatelessWidget {
  const MemberFilePanel({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );
}

/// The printed card linked to the member, if any.
class MemberCardPanel extends StatelessWidget {
  const MemberCardPanel({super.key, required this.card});

  final MemberCard? card;

  @override
  Widget build(BuildContext context) {
    final card = this.card;
    return MemberFilePanel(
      title: MemberStrings.linkedCard,
      children: [
        if (card == null)
          const Text(MemberStrings.noCard)
        else
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(card.code, textDirection: TextDirection.ltr),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (card.batchLabel.isNotEmpty)
                  Text(MemberStrings.batch(card.batchLabel)),
                if (card.assignedAt != null)
                  Text(MemberStrings.assignedAt(dateText(card.assignedAt))),
                if (card.suspendedAt != null)
                  Text(MemberStrings.suspendedAt(dateText(card.suspendedAt))),
              ],
            ),
            trailing: AdminStatusChip(
              switch (card.status) {
                MemberCardStatus.assigned => 'active',
                MemberCardStatus.suspended => 'blocked',
                _ => card.status.name,
              },
              label: MemberStrings.cardStatus(card.status),
            ),
          ),
      ],
    );
  }
}

/// The family accounts of the member; read when the section is opened.
class MemberFamilyPanel extends StatelessWidget {
  const MemberFamilyPanel({
    super.key,
    required this.family,
    required this.loading,
    required this.failure,
    required this.onRetry,
  });

  final MemberFamily? family;
  final bool loading;
  final MemberDirectoryFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final family = this.family;
    final failure = this.failure;
    if (family == null) {
      return failure == null
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          : AdminLoadProblem(
              compact: true,
              message: MemberStrings.familyFailure(failure),
              onRetry: loading ? null : onRetry,
            );
    }
    return MemberFilePanel(
      title: MemberStrings.family,
      children: [
        if (failure != null)
          Text(MemberStrings.stale(MemberStrings.familyFailure(failure))),
        Text(MemberStrings.slots(family.used, family.slots)),
        if (family.accounts.isEmpty) const Text(MemberStrings.noFamily),
        for (final account in family.accounts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              account.name.isEmpty ? MemberStrings.familyMember : account.name,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.phone, textDirection: TextDirection.ltr),
                if (account.createdAt != null)
                  Text(MemberStrings.addedAt(dateText(account.createdAt))),
              ],
            ),
          ),
      ],
    );
  }
}
