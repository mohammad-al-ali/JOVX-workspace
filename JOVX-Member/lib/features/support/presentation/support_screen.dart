import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/network/jovx_api.dart';
import '../../notifications/presentation/refresh_after_push.dart';
import '../data/support_repository.dart';
import '../domain/support_models.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/localization/jovx_l10n.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, this.repository});

  /// Null for the signed-in member; the partner area passes the partner's own.
  final SupportRepository? repository;

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> with RefreshAfterPush {
  late final SupportRepository repository = widget.repository ?? SupportRepository();

  List<SupportTicketSummary> tickets = const [];
  bool loading = true;
  bool refreshing = false;
  bool creating = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void refreshAfterPush() => load(refresh: true);

  Future<void> load({bool refresh = false}) async {
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    error = '';
    if (mounted) setState(() {});

    try {
      tickets = await repository.list();
    } on JovxApiException catch (e) {
      error = supportErrorText(e);
    } catch (_) {
      error = jovxL10n.supportLoadFailed;
    } finally {
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: jovxL10n.commonCustomerService,
      ),
      floatingActionButton: loading
          ? null
          : FloatingActionButton.extended(
              onPressed: creating ? null : _newTicket,
              icon: const Icon(Icons.add_comment_outlined),
              label: Text(jovxL10n.supportNewTicket),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                children: [
                  _introCard(),
                  const SizedBox(height: 12),
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (tickets.isEmpty)
                    _emptyCard()
                  else
                    ...tickets.map(_ticketCard),
                ],
              ),
            ),
    );
  }

  Widget _introCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: const Icon(Icons.support_agent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                jovxL10n.supportIntro,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, size: 34),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: Text(jovxL10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(Icons.forum_outlined, size: 46),
            const SizedBox(height: 12),
            Text(
              jovxL10n.supportEmptyTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              jovxL10n.supportEmptyBody,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _ticketCard(SupportTicketSummary ticket) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              child: Icon(
                ticket.isClosed
                    ? Icons.check_circle_outline
                    : Icons.chat_bubble_outline,
              ),
            ),
            if (ticket.unreadCount > 0)
              PositionedDirectional(
                top: -6,
                end: -8,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.error,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${ticket.unreadCount}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onError,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          ticket.subject,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            children: [
              _statusChip(ticket.status),
              if (ticket.lastMessageAt != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _relative(ticket.lastMessageAt!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => SupportChatScreen(
                repository: repository,
                ticketId: ticket.id,
                fallbackSubject: ticket.subject,
              ),
            ),
          );
          if (mounted) await load(refresh: true);
        },
      ),
    );
  }

  Widget _statusChip(String status) {
    final label = switch (status) {
      'waiting_support' => jovxL10n.supportStatusWaitingSupport,
      'waiting_member' => jovxL10n.supportStatusWaitingMember,
      'closed' => jovxL10n.supportStatusClosed,
      _ => jovxL10n.supportStatusInProgress,
    };
    final icon = switch (status) {
      'waiting_member' => Icons.mark_chat_unread_outlined,
      'closed' => Icons.check_circle_outline,
      _ => Icons.schedule,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  Future<void> _newTicket() async {
    final draft = await showDialog<_TicketDraft>(
      context: context,
      builder: (_) => const _NewTicketDialog(),
    );
    if (draft == null || !mounted) return;

    setState(() => creating = true);
    final startedAt = DateTime.now();

    try {
      final created = await repository.create(
        subject: draft.subject,
        body: draft.body,
      );
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => SupportChatScreen(
            repository: repository,
            ticketId: created.ticket.id,
            fallbackSubject: created.ticket.subject,
          ),
        ),
      );
      if (mounted) await load(refresh: true);
    } on JovxApiException catch (e) {
      if (!mounted) return;

      if (e.code == 'NETWORK_TIMEOUT') {
        final found = await _tryReconcileCreate(draft, startedAt);
        if (found != null && mounted) {
          showJovxSnack(context, jovxL10n.supportTicketArrivedSlow);
          await Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => SupportChatScreen(
                repository: repository,
                ticketId: found.id,
                fallbackSubject: found.subject,
              ),
            ),
          );
          if (mounted) await load(refresh: true);
          return;
        }
      }

      if (mounted) {
        showJovxSnack(context, supportErrorText(e));
      }
    } catch (_) {
      if (mounted) {
        showJovxSnack(context, jovxL10n.supportTicketCreateFailed);
      }
    } finally {
      creating = false;
      if (mounted) setState(() {});
    }
  }

  Future<SupportTicketSummary?> _tryReconcileCreate(
    _TicketDraft draft,
    DateTime startedAt,
  ) async {
    try {
      return await repository.reconcileCreate(
        subject: draft.subject,
        body: draft.body,
        startedAt: startedAt,
      );
    } catch (_) {
      return null;
    }
  }
}

class SupportChatScreen extends StatefulWidget {
  final String ticketId;
  final String fallbackSubject;

  /// As on [SupportScreen].
  final SupportRepository? repository;

  const SupportChatScreen({
    super.key,
    this.repository,
    required this.ticketId,
    required this.fallbackSubject,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> with RefreshAfterPush {
  late final SupportRepository repository = widget.repository ?? SupportRepository();
  final TextEditingController composer = TextEditingController();
  final ScrollController scroll = ScrollController();

  SupportTicketDetails? details;
  bool loading = true;
  bool refreshing = false;
  bool sending = false;
  bool closing = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load(scrollToBottom: true);
  }

  /// The answer shows in the open conversation.
  @override
  Future<void> refreshAfterPush() async {
    final before = details?.messages.length;
    await load(refresh: true);
    if (mounted && details?.messages.length != before) _afterFrameScroll();
  }

  @override
  void dispose() {
    composer.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> load({
    bool refresh = false,
    bool scrollToBottom = false,
  }) async {
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    error = '';
    if (mounted) setState(() {});

    try {
      details = await repository.ticket(widget.ticketId);
      if (scrollToBottom) _afterFrameScroll();
    } on JovxApiException catch (e) {
      error = supportErrorText(e);
    } catch (_) {
      error = jovxL10n.supportTicketLoadFailed;
    } finally {
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  void _afterFrameScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ticket = details?.ticket;
    final closed = ticket?.isClosed ?? false;

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(
        title: ticket?.subject ?? widget.fallbackSubject,
        actions: [
          if (ticket != null && !closed)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'close') _closeTicket();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'close',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline),
                      SizedBox(width: 8),
                      Text(jovxL10n.supportCloseTicket),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (ticket != null) _ticketStatus(ticket),
                if (error.isNotEmpty) _chatError(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => load(refresh: true),
                    child: ListView(
                      controller: scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 22),
                      children: [
                        if (details == null || details!.messages.isEmpty)
                          Padding(
                            padding: EdgeInsets.all(30),
                            child: Text(
                              jovxL10n.supportNoMessages,
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          ...details!.messages.map(_messageBubble),
                      ],
                    ),
                  ),
                ),
                _composer(closed),
              ],
            ),
    );
  }

  Widget _ticketStatus(SupportTicket ticket) {
    final text = switch (ticket.status) {
      'waiting_support' => jovxL10n.supportWaitingTeam,
      'waiting_member' => jovxL10n.supportTeamReplied,
      'closed' => jovxL10n.supportTicketWasClosed,
      _ => jovxL10n.supportTicketInProgress,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            ticket.isClosed
                ? Icons.check_circle_outline
                : Icons.support_agent,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
          if (closing)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }

  Widget _chatError() {
    return MaterialBanner(
      content: Text(error),
      actions: [
        TextButton(
          onPressed: () => load(refresh: true),
          child: Text(jovxL10n.commonRetry),
        ),
      ],
    );
  }

  Widget _messageBubble(SupportMessage message) {
    final mine = message.fromMember;
    final colors = Theme.of(context).colorScheme;

    return Align(
      alignment:
          mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine
              ? colors.primaryContainer
              : colors.surfaceContainerHighest,
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(18),
            topEnd: const Radius.circular(18),
            bottomStart: Radius.circular(mine ? 18 : 4),
            bottomEnd: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  jovxL10n.supportTeamName,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            Text(message.body),
            const SizedBox(height: 6),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.createdAt != null)
                  Text(
                    _messageTime(message.createdAt!),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                if (mine && message.readByAdminAt != null) ...[
                  const SizedBox(width: 5),
                  Icon(
                    Icons.done_all,
                    size: 15,
                    color: colors.primary,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _composer(bool closed) {
    if (closed) {
      return SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(14),
          width: double.infinity,
          child: Text(
            jovxL10n.supportClosedComposer,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: composer,
                minLines: 1,
                maxLines: 5,
                maxLength: 4000,
                decoration: InputDecoration(
                  hintText: jovxL10n.supportMessageHint,
                  counterText: '',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              // The app theme colours every icon button's icon like this button's fill.
              style: IconButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onPrimary),
              tooltip: jovxL10n.commonSend,
              onPressed: sending ? null : _send,
              icon: sending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _send() async {
    final body = composer.text.trim();
    if (body.isEmpty || sending) return;

    setState(() {
      sending = true;
      error = '';
    });
    final startedAt = DateTime.now();

    try {
      await repository.send(ticketId: widget.ticketId, body: body);
      composer.clear();
      await load(refresh: true, scrollToBottom: true);
    } on JovxApiException catch (e) {
      if (!mounted) return;

      if (e.code == 'NETWORK_TIMEOUT') {
        final arrived = await _tryReconcileSend(body, startedAt);
        if (arrived) {
          composer.clear();
          if (mounted) {
            showJovxSnack(context, jovxL10n.supportMessageArrivedSlow);
          }
          await load(refresh: true, scrollToBottom: true);
          return;
        }
      }

      if (mounted) {
        setState(() => error = supportErrorText(e));
      }
    } catch (_) {
      if (mounted) setState(() => error = jovxL10n.supportMessageSendFailed);
    } finally {
      sending = false;
      if (mounted) setState(() {});
    }
  }

  Future<bool> _tryReconcileSend(String body, DateTime startedAt) async {
    try {
      return await repository.reconcileSend(
        ticketId: widget.ticketId,
        body: body,
        startedAt: startedAt,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _closeTicket() async {
    if (closing) return;
    final confirm = await showJovxConfirm(context, title: jovxL10n.supportCloseTicketTitle, body: jovxL10n.supportCloseTicketBody, confirmText: jovxL10n.commonClose, cancelText: jovxL10n.commonCancel);

    if (!confirm || !mounted) return;

    setState(() => closing = true);
    try {
      await repository.close(widget.ticketId);
      await load(refresh: true);
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = supportErrorText(e));
    } finally {
      closing = false;
      if (mounted) setState(() {});
    }
  }
}

class _TicketDraft {
  final String subject;
  final String body;

  const _TicketDraft({required this.subject, required this.body});
}

class _NewTicketDialog extends StatefulWidget {
  const _NewTicketDialog();

  @override
  State<_NewTicketDialog> createState() => _NewTicketDialogState();
}

class _NewTicketDialogState extends State<_NewTicketDialog> {
  final subject = TextEditingController();
  final body = TextEditingController();
  String error = '';

  @override
  void dispose() {
    subject.dispose();
    body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(jovxL10n.supportNewTicket),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subject,
              maxLength: 120,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: jovxL10n.supportSubjectLabel,
                hintText: jovxL10n.supportSubjectHint,
                counterText: '',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: body,
              minLines: 4,
              maxLines: 8,
              maxLength: 4000,
              decoration: InputDecoration(
                labelText: jovxL10n.supportDescribeProblem,
                counterText: '',
                border: OutlineInputBorder(),
              ),
            ),
            if (error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(jovxL10n.commonCancel),
        ),
        FilledButton.icon(
          onPressed: () {
            final s = subject.text.trim();
            final b = body.text.trim();
            if (b.isEmpty) {
              setState(() => error = jovxL10n.supportWriteMessage);
              return;
            }
            Navigator.pop(
              context,
              _TicketDraft(
                subject: s.isEmpty ? jovxL10n.commonCustomerService : s,
                body: b,
              ),
            );
          },
          icon: const Icon(Icons.send_outlined),
          label: Text(jovxL10n.commonSend),
        ),
      ],
    );
  }
}

String _relative(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return jovxL10n.relativeNow;
  if (diff.inHours < 1) return jovxL10n.relativeMinutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return jovxL10n.relativeHoursAgo(diff.inHours);
  if (diff.inDays < 7) return jovxL10n.relativeDaysAgo(diff.inDays);
  return _date(date);
}

String _messageTime(DateTime date) {
  final today = DateTime.now();
  final sameDay = today.year == date.year &&
      today.month == date.month &&
      today.day == date.day;
  final time =
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  return sameDay ? time : '${_date(date)} $time';
}

String _date(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
