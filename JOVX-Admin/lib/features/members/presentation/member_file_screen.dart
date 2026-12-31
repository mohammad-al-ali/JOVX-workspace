import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../../widgets/new_pin_dialog.dart';
import '../../cards/card_scan.dart';
import '../domain/member_directory.dart';
import '../member_directory_providers.dart';
import '../renewal_review_screen.dart';
import 'member_card_replace_dialog.dart';
import 'member_edit_dialog.dart';
import 'member_file_controller.dart';
import 'member_file_sections.dart';
import 'member_strings.dart';

enum _Section { details, card, family }

/// The member file on `GET /admin/members/{id}`: the term, the printed card
/// and the family accounts. Its actions: name and phone, a new
/// PIN, suspending, reactivating or replacing the card, and deleting the member.
class MemberDetailsScreen extends StatefulWidget {
  const MemberDetailsScreen({
    super.key,
    required this.memberId,
    this.members,
    this.canWrite = false,
    this.canReview = false,
    this.canDelete = false,
    this.scanCard = scanCardCode,
  });

  final String memberId;

  /// Tests pass their own; otherwise the Spring repository from the scope.
  final MemberDirectoryRepository? members;
  final bool canWrite, canReview, canDelete;

  /// Opens the camera and returns what it read; tests pass their own.
  final Future<String?> Function(BuildContext context) scanCard;
  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen> {
  late final MemberFileController controller = MemberFileController(
    widget.members ??
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(memberDirectoryRepositoryProvider),
    widget.memberId,
  )..addListener(_changed);
  _Section section = _Section.details;

  @override
  void initState() {
    super.initState();
    controller.load();
  }

  @override
  void dispose() {
    controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _show(_Section next) {
    setState(() => section = next);
    if (next == _Section.family) controller.openFamily();
  }

  Future<void> _suspendCard() async {
    final c = controller;
    if (c.busy || c.loading || c.failure != null || !widget.canWrite) return;
    final ok = await confirmAdmin(
      context,
      destructive: true,
      title: MemberStrings.suspendTitle,
      body: MemberStrings.suspendBody,
      confirm: MemberStrings.suspendConfirm,
    );
    if (!ok || !mounted) return;
    final done = await c.suspendCard();
    if (!mounted) return;
    final refused = c.suspensionFailure;
    if (done) {
      showAdminSnack(context, MemberStrings.suspended);
    } else if (refused != null) {
      showAdminSnack(
        context,
        MemberStrings.suspensionFailure(refused),
        error: true,
      );
    }
  }

  Future<void> _edit() async {
    if (await showMemberEdit(context, controller) && mounted) {
      showAdminSnack(context, MemberStrings.edited);
    }
  }

  Future<void> _reactivateCard() async {
    final ok = await confirmAdmin(
      context,
      title: MemberStrings.reactivateTitle,
      body: MemberStrings.reactivateBody,
      confirm: MemberStrings.reactivateCard,
    );
    if (!ok || !mounted) return;
    final done = await controller.reactivateCard();
    if (!mounted) return;
    _tell(done, MemberStrings.reactivated);
  }

  Future<void> _replaceCard() async {
    final code = (await widget.scanCard(context) ?? '').trim();
    if (code.isEmpty || !mounted) return;
    if (await showMemberCardReplace(context, controller, code) && mounted) {
      showAdminSnack(context, MemberStrings.replaced);
    }
  }

  Future<void> _delete(MemberFile file) async {
    final ok = await confirmAdmin(
      context,
      destructive: true,
      title: MemberStrings.deleteTitle(
        file.name.isEmpty ? file.memberNumber : file.name,
      ),
      body: MemberStrings.deleteBody,
      confirm: MemberStrings.deleteConfirm,
    );
    if (!ok || !mounted) return;
    final done = await controller.delete();
    if (!mounted) return;
    _tell(done, MemberStrings.deleted);
    if (done) Navigator.pop(context);
  }

  void _tell(bool done, String success) {
    final refused = controller.changeFailure;
    if (done) {
      showAdminSnack(context, success);
    } else if (refused != null) {
      showAdminSnack(
        context,
        MemberStrings.changeFailure(refused),
        error: true,
      );
    }
  }

  Future<void> _resetPin(MemberFile file) async {
    final c = controller;
    if (c.busy || c.loading || c.failure != null || !widget.canWrite) return;
    final ok = await confirmAdmin(
      context,
      destructive: true,
      title: MemberStrings.resetPinTitle,
      body: MemberStrings.resetPinBody,
      confirm: MemberStrings.resetPinConfirm,
    );
    if (!ok || !mounted) return;
    final pin = await c.resetPin();
    if (!mounted) return;
    final refused = c.pinFailure;
    if (pin != null) {
      await showNewPin(
        context,
        pinKey: const Key('member-new-pin'),
        pin: pin,
        title: MemberStrings.newPinTitle,
        note: MemberStrings.newPinNote,
        copyText: MemberStrings.pinCopyText(file.phone, pin),
        copyLabel: MemberStrings.copy,
        copiedNote: MemberStrings.copied,
        doneLabel: MemberStrings.done,
      );
    } else if (refused != null) {
      showAdminSnack(context, MemberStrings.pinFailure(refused), error: true);
    }
  }

  Future<void> _openRenewals(MemberFile file) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RenewalReviewScreen(memberNumber: file.memberNumber),
      ),
    );
    if (mounted) await controller.load();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final file = c.file;
    final failure = c.failure;
    return Scaffold(
      appBar: AppBar(
        title: const Text(MemberStrings.fileTitle),
        actions: [
          IconButton(
            tooltip: MemberStrings.refreshFile,
            onPressed: c.loading || c.busy ? null : c.load,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: file == null
          ? failure == null
                ? const Center(child: CircularProgressIndicator())
                : AdminLoadProblem(
                    message: MemberStrings.fileFailure(failure),
                    onRetry: c.loading ? null : c.load,
                  )
          : RefreshIndicator(
              onRefresh: c.load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  if (c.loading || c.busy) const LinearProgressIndicator(),
                  if (failure != null)
                    Text(
                      MemberStrings.stale(MemberStrings.fileFailure(failure)),
                      style: const TextStyle(color: AdminPalette.warning),
                    ),
                  _header(file),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final entry in const {
                        _Section.details: MemberStrings.sectionDetails,
                        _Section.card: MemberStrings.sectionCard,
                        _Section.family: MemberStrings.sectionFamily,
                      }.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: section == entry.key,
                          onSelected: (_) => _show(entry.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (section == _Section.details) ..._details(file),
                  if (section == _Section.card) MemberCardPanel(card: file.card),
                  if (section == _Section.family)
                    MemberFamilyPanel(
                      family: c.family,
                      loading: c.familyLoading,
                      failure: c.familyFailure,
                      onRetry: c.loadFamily,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _header(MemberFile file) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            file.name.isEmpty ? MemberStrings.noName : file.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(file.memberNumber, textDirection: TextDirection.ltr),
          Text(file.phone, textDirection: TextDirection.ltr),
          Wrap(
            spacing: 8,
            children: [
              AdminStatusChip(
                file.state.name,
                label: MemberStrings.state(file.state),
              ),
              if (file.card?.status == MemberCardStatus.suspended)
                const AdminStatusChip(
                  'blocked',
                  label: MemberStrings.cardSuspended,
                ),
            ],
          ),
          Text(MemberStrings.expiry(dateText(file.expiresAt))),
        ],
      ),
    ),
  );

  List<Widget> _details(MemberFile file) {
    final c = controller;
    final idle = !c.loading && !c.busy && c.failure == null;
    return [
      MemberFilePanel(
        title: MemberStrings.membership,
        children: [
          Text(MemberStrings.plan(file.planName)),
          Text(MemberStrings.starts(dateText(file.startsAt))),
          Text(file.claimed ? MemberStrings.claimed : MemberStrings.waitingClaim),
        ],
      ),
      if (widget.canReview)
        OutlinedButton.icon(
          onPressed: () => _openRenewals(file),
          icon: const Icon(Icons.autorenew),
          label: const Text(MemberStrings.memberRenewals),
        ),
      if (widget.canWrite)
        OutlinedButton.icon(
          key: const Key('member-edit'),
          onPressed: idle ? _edit : null,
          icon: const Icon(Icons.edit_outlined),
          label: const Text(MemberStrings.edit),
        ),
      if (widget.canWrite && file.claimed)
        OutlinedButton.icon(
          key: const Key('member-reset-pin'),
          onPressed: idle ? () => _resetPin(file) : null,
          icon: const Icon(Icons.lock_reset_rounded),
          label: const Text(MemberStrings.resetPin),
        ),
      if (widget.canWrite && c.canSuspendCard)
        TextButton.icon(
          onPressed: idle ? _suspendCard : null,
          icon: const Icon(Icons.pause_circle_outline),
          label: const Text(MemberStrings.suspendCard),
        ),
      if (widget.canWrite && c.canReactivateCard)
        OutlinedButton.icon(
          key: const Key('member-card-reactivate'),
          onPressed: idle ? _reactivateCard : null,
          icon: const Icon(Icons.play_circle_outline),
          label: const Text(MemberStrings.reactivateCard),
        ),
      if (widget.canWrite)
        OutlinedButton.icon(
          key: const Key('member-card-replace'),
          onPressed: idle ? _replaceCard : null,
          icon: const Icon(Icons.credit_card),
          label: const Text(MemberStrings.replaceCard),
        ),
      if (widget.canDelete)
        TextButton.icon(
          key: const Key('member-delete'),
          style: TextButton.styleFrom(foregroundColor: AdminPalette.danger),
          onPressed: idle ? () => _delete(file) : null,
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text(MemberStrings.delete),
        ),
    ];
  }
}
