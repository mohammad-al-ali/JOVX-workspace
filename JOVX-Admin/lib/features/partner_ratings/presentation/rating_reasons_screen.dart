import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_ratings.dart';
import 'partner_ratings_strings.dart';
import 'rating_reasons_controller.dart';
import 'rating_text_dialog.dart';

/// Staff management of the preset rating reasons: add, edit the label, activate or
/// deactivate, and reorder. Reasons are never deleted.
class RatingReasonsScreen extends ConsumerWidget {
  const RatingReasonsScreen({super.key, this.strings = const PartnerRatingsStrings()});

  final PartnerRatingsStrings strings;

  /// Runs one change and tells the user how it went. [done] `null` stays silent on success.
  Future<void> _run(
    BuildContext context,
    Future<PartnerRatingsFailureKind?> Function() change, {
    String? done,
  }) async {
    final failure = await change();
    if (!context.mounted) return;
    if (failure != null) {
      showAdminSnack(context, strings.failure(failure), error: true);
    } else if (done != null) {
      showAdminSnack(context, done);
    }
  }

  Future<void> _add(BuildContext context, RatingReasonsController controller) async {
    final label = await showRatingReasonLabelDialog(context, strings: strings);
    if (label == null || !context.mounted) return;
    await _run(context, () => controller.create(label), done: strings.reasonAdded);
  }

  Future<void> _edit(BuildContext context, RatingReasonsController controller, RatingReason reason) async {
    final label = await showRatingReasonLabelDialog(context, reason: reason, strings: strings);
    if (label == null || label == reason.label || !context.mounted) return;
    await _run(context, () => controller.rename(reason, label), done: strings.reasonSaved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ratingReasonsControllerProvider);
    final controller = ref.read(ratingReasonsControllerProvider.notifier);
    final failure = state.loadFailure;
    final locked = state.loading || state.saving;
    final reasons = state.reasons;

    return Scaffold(
      appBar: AppBar(title: Text(strings.reasonsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: locked ? null : () => _add(context, controller),
        icon: const Icon(Icons.add),
        label: Text(strings.addReason),
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
          children: [
            Text(strings.reasonsHint, style: const TextStyle(color: AdminPalette.muted)),
            const SizedBox(height: 10),
            if (state.saving) const LinearProgressIndicator(),
            for (var index = 0; index < reasons.length; index++)
              _ReasonTile(
                key: ValueKey(reasons[index].id),
                reason: reasons[index],
                strings: strings,
                enabled: !locked,
                first: index == 0,
                last: index == reasons.length - 1,
                onEdit: () => _edit(context, controller, reasons[index]),
                onToggle: (active) => _run(
                  context,
                  () => controller.setActive(reasons[index], active),
                  done: active ? strings.reasonActivated : strings.reasonDeactivated,
                ),
                onMove: (up) => _run(context, () => controller.move(reasons[index], up: up)),
              ),
            if (state.loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (failure != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Text(strings.failure(failure), textAlign: TextAlign.center),
                    TextButton(onPressed: controller.refresh, child: Text(strings.retry)),
                  ],
                ),
              )
            else if (reasons.isEmpty)
              EmptyState(strings.emptyReasons, icon: Icons.list_alt_outlined),
          ],
        ),
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    super.key,
    required this.reason,
    required this.strings,
    required this.enabled,
    required this.first,
    required this.last,
    required this.onEdit,
    required this.onToggle,
    required this.onMove,
  });

  final RatingReason reason;
  final PartnerRatingsStrings strings;
  final bool enabled;
  final bool first;
  final bool last;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  /// `true` moves the reason up.
  final ValueChanged<bool> onMove;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 4, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(reason.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      reason.active ? strings.reasonActive : strings.reasonInactive,
                      style: TextStyle(
                        fontSize: 12,
                        color: reason.active ? AdminPalette.success : AdminPalette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(value: reason.active, onChanged: enabled ? onToggle : null),
              IconButton(
                tooltip: strings.moveUp,
                icon: const Icon(Icons.arrow_upward_rounded),
                onPressed: enabled && !first ? () => onMove(true) : null,
              ),
              IconButton(
                tooltip: strings.moveDown,
                icon: const Icon(Icons.arrow_downward_rounded),
                onPressed: enabled && !last ? () => onMove(false) : null,
              ),
              IconButton(
                tooltip: strings.editReason,
                icon: const Icon(Icons.edit_outlined),
                onPressed: enabled ? onEdit : null,
              ),
            ],
          ),
        ),
      );
}
