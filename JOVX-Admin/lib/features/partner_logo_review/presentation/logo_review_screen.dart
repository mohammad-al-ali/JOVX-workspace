import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/admin_widgets.dart';
import '../domain/partner_logo_review.dart';
import '../partner_logo_review_providers.dart';
import 'logo_review_controller.dart';
import 'logo_review_strings.dart';

/// Where an administrator approves or refuses the store logos partners submitted. A new logo is
/// public only after approval; a refusal needs a reason, which reaches the partner.
class LogoReviewScreen extends ConsumerStatefulWidget {
  const LogoReviewScreen({super.key, this.repository});

  /// Replaces the server, in tests.
  final LogoReviewRepository? repository;

  @override
  ConsumerState<LogoReviewScreen> createState() => _LogoReviewScreenState();
}

class _LogoReviewScreenState extends ConsumerState<LogoReviewScreen> {
  late final LogoReviewController controller;

  @override
  void initState() {
    super.initState();
    controller = LogoReviewController(widget.repository ?? ref.read(logoReviewRepositoryProvider))..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _approve(PendingLogo logo) async {
    final failure = await controller.approve(logo);
    if (!mounted) return;
    showAdminSnack(
      context,
      failure == null ? LogoReviewStrings.approved : LogoReviewStrings.decideFailure(failure),
      error: failure != null,
    );
  }

  Future<void> _reject(PendingLogo logo) async {
    final reason = await showDialog<String>(context: context, builder: (_) => const _ReasonDialog());
    if (reason == null || !mounted) return;
    final failure = await controller.reject(logo, reason);
    if (!mounted) return;
    showAdminSnack(
      context,
      failure == null ? LogoReviewStrings.rejected : LogoReviewStrings.decideFailure(failure),
      error: failure != null,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(LogoReviewStrings.title)),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading && controller.items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final failure = controller.loadFailure;
        if (failure != null && controller.items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(LogoReviewStrings.loadFailure(failure), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('logo-review-retry'),
                    onPressed: controller.load,
                    child: const Text(LogoReviewStrings.retry),
                  ),
                ],
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (controller.items.isEmpty)
                const EmptyState(LogoReviewStrings.empty)
              else
                for (final logo in controller.items) ...[
                  _LogoCard(
                    logo: logo,
                    busy: controller.busy.contains(logo.key),
                    onApprove: () => _approve(logo),
                    onReject: () => _reject(logo),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    ),
  );
}

class _LogoCard extends StatelessWidget {
  const _LogoCard({required this.logo, required this.busy, required this.onApprove, required this.onReject});

  final PendingLogo logo;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('logo-review-${logo.key}'),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            logo.storeName.isEmpty ? logo.storeId : logo.storeName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          if (logo.ownerName.isNotEmpty) Text(LogoReviewStrings.owner(logo.ownerName)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _Picture(
                  key: ValueKey('logo-review-new-${logo.key}'),
                  label: LogoReviewStrings.newLogo,
                  url: logo.pendingLogoUrl,
                  size: 150,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: _Picture(
                  key: ValueKey('logo-review-current-${logo.key}'),
                  label: LogoReviewStrings.currentLogo,
                  url: logo.currentLogoUrl,
                  size: 100,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: ValueKey('logo-approve-${logo.key}'),
                  onPressed: busy ? null : onApprove,
                  icon: busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check_rounded),
                  label: const Text(LogoReviewStrings.approve),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: ValueKey('logo-reject-${logo.key}'),
                  onPressed: busy ? null : onReject,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text(LogoReviewStrings.reject),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Picture extends StatelessWidget {
  const _Picture({super.key, required this.label, required this.url, required this.size});

  final String label;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      const SizedBox(height: 6),
      Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(14),
        ),
        child: url == null
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Text(
                    LogoReviewStrings.noCurrentLogo,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              )
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Text(LogoReviewStrings.imageFailed, style: TextStyle(fontSize: 12)),
                ),
              ),
      ),
    ],
  );
}

/// Asks for the reason of a refusal; pops with the trimmed text, or null when cancelled.
class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final field = TextEditingController();
  String? error;

  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void _submit() {
    final text = field.text.trim();
    if (text.isEmpty) {
      setState(() => error = LogoReviewStrings.reasonRequired);
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(LogoReviewStrings.rejectTitle),
    content: TextField(
      key: const Key('logo-reject-reason'),
      controller: field,
      autofocus: true,
      maxLength: logoRejectionReasonMax,
      maxLines: 3,
      onChanged: (_) {
        if (error != null) setState(() => error = null);
      },
      decoration: InputDecoration(labelText: LogoReviewStrings.reasonLabel, errorText: error),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text(LogoReviewStrings.cancel)),
      TextButton(
        key: const Key('logo-reject-confirm'),
        onPressed: _submit,
        child: const Text(LogoReviewStrings.confirmReject),
      ),
    ],
  );
}
