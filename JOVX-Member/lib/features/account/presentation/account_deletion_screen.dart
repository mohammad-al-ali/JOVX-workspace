import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'legal_document_screen.dart';

import '../../../core/network/jovx_api.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/localization/jovx_l10n.dart';

class AccountDeletionScreen extends StatefulWidget {
  const AccountDeletionScreen({super.key});

  @override
  State<AccountDeletionScreen> createState() =>
      _AccountDeletionScreenState();
}

class _AccountDeletionScreenState
    extends State<AccountDeletionScreen> {
  final AccountRepository repository = AccountRepository();
  final TextEditingController pinController =
      TextEditingController();

  AccountDeletionRequest? request;
  bool loading = true;
  bool busy = false;
  bool understood = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    pinController.dispose();
    super.dispose();
  }

  /// [quiet] keeps the page as it is while a pull reads it again.
  Future<void> load({bool quiet = false}) async {
    loading = !quiet;
    error = '';
    if (mounted) setState(() {});

    try {
      request = await repository.deletionStatus();
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = jovxL10n.deletionStatusLoadFailed;
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> submit() async {
    if (busy) return;

    final pin = pinController.text.trim();
    if (!understood || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() {
        error = jovxL10n.deletionPinAndConfirmRequired;
      });
      return;
    }

    final approved = await showJovxConfirm(context, title: jovxL10n.deletionSubmitTitle, body: jovxL10n.deletionSubmitBody, confirmText: jovxL10n.deletionSubmitConfirm, cancelText: jovxL10n.commonBack, icon: Icons.person_remove_outlined, destructive: true);

    if (approved != true) return;

    busy = true;
    error = '';
    setState(() {});

    try {
      request = await repository.requestDeletion(currentPin: pin);
      understood = false;
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = jovxL10n.deletionCreateFailed;
    } finally {
      // The PIN never stays on screen after an attempt.
      if (mounted) pinController.clear();
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> cancel() async {
    if (busy) return;

    final approved = await showJovxConfirm(context, title: jovxL10n.deletionCancelTitle, body: jovxL10n.deletionCancelBody, confirmText: jovxL10n.deletionCancelConfirm, cancelText: jovxL10n.commonBack);

    if (approved != true) return;

    busy = true;
    error = '';
    setState(() {});

    try {
      await repository.cancelDeletion();
      request = null;
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = jovxL10n.deletionCancelFailed;
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: JovxMemberBar(
        title: jovxL10n.accountDeleteDataTitle,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => load(quiet: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  _warningCard(context),
                  const SizedBox(height: 12),
                  _retentionCard(context),
                  const SizedBox(height: 14),
                  if (request != null)
                    _requestCard(context, request!)
                  else
                    _requestForm(context),
                ],
              ),
            ),
    );
  }

  Widget _warningCard(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: errorColor,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    jovxL10n.deletionWarningTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    jovxL10n.deletionWarningBody,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _retentionCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              jovxL10n.deletionRetentionTitle,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              jovxL10n.deletionRetentionBody,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openPrivacy(context),
              icon: const Icon(Icons.policy_outlined),
              label: Text(jovxL10n.deletionReadPrivacy),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestCard(
    BuildContext context,
    AccountDeletionRequest item,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusTitle(item.status),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailRow(
              jovxL10n.deletionRequestNumber,
              item.requestRef.isEmpty ? '—' : item.requestRef,
              ltr: true,
            ),
            _detailRow(
              jovxL10n.deletionRequestDate,
              _dateTime(item.requestedAt),
            ),
            _detailRow(
              jovxL10n.commonStatus,
              _statusLabel(item.status),
            ),
            if (item.isFailed && item.errorCode.isNotEmpty)
              _detailRow(
                jovxL10n.deletionErrorCode,
                item.errorCode,
                ltr: true,
              ),
            const SizedBox(height: 12),
            if (item.isPending)
              OutlinedButton.icon(
                onPressed: busy ? null : cancel,
                icon: const Icon(Icons.undo),
                label: Text(jovxL10n.deletionCancelRequest),
              ),
            if (item.isProcessing)
              Text(
                jovxL10n.deletionCannotCancel,
                textAlign: TextAlign.center,
              ),
            if (item.isFailed)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        request = null;
                        error = '';
                        setState(() {});
                      },
                icon: const Icon(Icons.refresh),
                label: Text(jovxL10n.deletionNewRequest),
              ),
          ],
        ),
      ),
    );
  }

  Widget _requestForm(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              jovxL10n.deletionRequestTitle,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: understood,
              onChanged: busy
                  ? null
                  : (value) {
                      setState(() {
                        understood = value == true;
                      });
                    },
              title: Text(
                jovxL10n.deletionUnderstand,
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('deletion-pin'),
              controller: pinController,
              enabled: !busy,
              maxLength: 6,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [const JovxDigitsInputFormatter()],
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: jovxL10n.deletionCurrentPin,
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    Theme.of(context).colorScheme.error,
                foregroundColor:
                    Theme.of(context).colorScheme.onError,
              ),
              onPressed: busy ? null : submit,
              icon: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.delete_forever_outlined),
              label: Text(jovxL10n.deletionSendRequest),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.error_outline),
            const SizedBox(width: 10),
            Expanded(child: Text(error)),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool ltr = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textDirection:
                  ltr ? TextDirection.ltr : jovxTextDirection,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const LegalDocumentScreen(privacy: true),
    ));
  }

}

String _statusTitle(String status) {
  switch (status) {
    case 'pending':
      return jovxL10n.deletionStatusRecorded;
    case 'processing':
      return jovxL10n.deletionStatusProcessing;
    case 'failed':
      return jovxL10n.deletionStatusProcessFailed;
    default:
      return jovxL10n.deletionRequestTitle;
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return jovxL10n.deletionLabelPending;
    case 'processing':
      return jovxL10n.deletionLabelProcessing;
    case 'failed':
      return jovxL10n.deletionLabelFailed;
    case 'completed':
      return jovxL10n.commonCompleted;
    case 'cancelled':
      return jovxL10n.deletionLabelCancelled;
    default:
      return status.isEmpty ? '—' : status;
  }
}

String _dateTime(DateTime? date) {
  if (date == null) return '—';
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} $hour:$minute';
}

