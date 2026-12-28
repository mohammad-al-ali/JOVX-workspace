import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/network/jovx_api.dart';
import '../data/support_repository.dart';
import '../domain/support_models.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final SupportRepository repository = SupportRepository();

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
      error = 'تعذر تحميل خدمة العملاء.';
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
        title: 'خدمة العملاء',
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: refreshing ? null : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: loading
          ? null
          : FloatingActionButton.extended(
              onPressed: creating ? null : _newTicket,
              icon: const Icon(Icons.add_comment_outlined),
              label: const Text('محادثة جديدة'),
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
            const Expanded(
              child: Text(
                'راسل فريق JOVX من داخل التطبيق. ردود الإدارة ستظهر هنا داخل نفس المحادثة.',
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
              label: const Text('إعادة المحاولة'),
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
              'لا توجد محادثات بعد',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'عندما تحتاج مساعدة افتح محادثة جديدة وسيصل طلبك إلى فريق JOVX.',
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
      'waiting_support' => 'بانتظار الدعم',
      'waiting_member' => 'بانتظار ردك',
      'closed' => 'مغلقة',
      _ => 'قيد المتابعة',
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
          showJovxSnack(context, 'وصلت المحادثة للسيرفر رغم بطء الاتصال.');
          await Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => SupportChatScreen(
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
        showJovxSnack(context, 'تعذر إنشاء المحادثة.');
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

  const SupportChatScreen({
    super.key,
    required this.ticketId,
    required this.fallbackSubject,
  });

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final SupportRepository repository = SupportRepository();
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
      error = 'تعذر تحميل المحادثة.';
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
          IconButton(
            tooltip: 'تحديث',
            onPressed: refreshing ? null : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
          if (ticket != null && !closed)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'close') _closeTicket();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'close',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline),
                      SizedBox(width: 8),
                      Text('إغلاق المحادثة'),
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
                          const Padding(
                            padding: EdgeInsets.all(30),
                            child: Text(
                              'لا توجد رسائل في هذه المحادثة.',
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
      'waiting_support' => 'تم إرسال رسالتك — بانتظار رد فريق JOVX',
      'waiting_member' => 'فريق JOVX رد عليك — بانتظار ردك',
      'closed' => 'تم إغلاق هذه المحادثة',
      _ => 'المحادثة قيد المتابعة',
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
          child: const Text('إعادة المحاولة'),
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
                  'فريق JOVX',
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
          child: const Text(
            'هذه المحادثة مغلقة. إذا احتجت متابعة جديدة افتح محادثة أخرى.',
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
                decoration: const InputDecoration(
                  hintText: 'اكتب رسالتك...',
                  counterText: '',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'إرسال',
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
            showJovxSnack(context, 'وصلت الرسالة للسيرفر رغم بطء الاتصال.');
          }
          await load(refresh: true, scrollToBottom: true);
          return;
        }
      }

      if (mounted) {
        setState(() => error = supportErrorText(e));
      }
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر إرسال الرسالة.');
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
    final confirm = await showJovxConfirm(context, title: 'إغلاق المحادثة؟', body: 'بعد الإغلاق لن تتمكن من إرسال رسائل جديدة داخل هذه المحادثة.', confirmText: 'إغلاق', cancelText: 'إلغاء');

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
      title: const Text('محادثة جديدة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subject,
              maxLength: 120,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'العنوان',
                hintText: 'مثال: مشكلة في استخدام الخصم',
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
              decoration: const InputDecoration(
                labelText: 'اشرح المشكلة',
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
          child: const Text('إلغاء'),
        ),
        FilledButton.icon(
          onPressed: () {
            final s = subject.text.trim();
            final b = body.text.trim();
            if (b.isEmpty) {
              setState(() => error = 'اكتب رسالتك.');
              return;
            }
            Navigator.pop(
              context,
              _TicketDraft(
                subject: s.isEmpty ? 'خدمة العملاء' : s,
                body: b,
              ),
            );
          },
          icon: const Icon(Icons.send_outlined),
          label: const Text('إرسال'),
        ),
      ],
    );
  }
}

String _relative(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inHours < 1) return 'منذ ${diff.inMinutes} د';
  if (diff.inDays < 1) return 'منذ ${diff.inHours} س';
  if (diff.inDays < 7) return 'منذ ${diff.inDays} يوم';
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
