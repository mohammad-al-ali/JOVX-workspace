import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin_messages_providers.dart';
import '../domain/admin_messages.dart';
import '../../admin_notifications/presentation/delivery_stats_screen.dart';
import '../../admin_notifications/presentation/kind_switches_screen.dart';
import 'admin_messages_controller.dart';
import 'admin_messages_strings.dart';

/// Writes a message to every member or every partner and lists those already
/// sent. [historyOnly] shows the list alone (the records hub).
class AdminMessagesScreen extends StatefulWidget {
  const AdminMessagesScreen({
    super.key,
    this.repository,
    this.historyOnly = false,
    this.canSwitchKinds = false,
  });

  final AdminMessagesRepository? repository;
  final bool historyOnly;

  /// Shows the on/off switches of the notification kinds (SUPER_ADMIN only).
  final bool canSwitchKinds;

  @override
  State<AdminMessagesScreen> createState() => _AdminMessagesScreenState();
}

class _AdminMessagesScreenState extends State<AdminMessagesScreen> {
  static const _strings = AdminMessagesStrings();
  final _title = TextEditingController();
  final _body = TextEditingController();
  late final AdminMessagesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AdminMessagesController(
      widget.repository ??
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(adminMessagesRepositoryProvider),
    )..addListener(_changed);
    _controller.loadHistory();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _say(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _send() async {
    final title = _title.text.trim(), body = _body.text.trim();
    if (title.isEmpty || body.isEmpty) return _say(_strings.required);
    final audience = _controller.audience;
    try {
      final size = await _controller.audienceSize();
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(_strings.confirm),
          content: Text(_strings.confirmation(audience, size, title, body)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(_strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(_strings.send),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      final reached = await _controller.send(title: title, body: body);
      if (!mounted) return;
      _title.clear();
      _body.clear();
      _say(_strings.sent(reached));
    } on AdminMessagesException catch (error) {
      if (mounted) _say(_strings.failure(error.reason));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.historyOnly ? _strings.historyTitle : _strings.title,
        ),
        actions: [
          if (!widget.historyOnly)
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DeliveryStatsScreen()),
              ),
              icon: const Icon(Icons.bar_chart_rounded),
              tooltip: 'إحصاءات الإرسال',
            ),
          if (!widget.historyOnly && widget.canSwitchKinds)
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const KindSwitchesScreen()),
              ),
              icon: const Icon(Icons.tune_rounded),
              tooltip: 'تشغيل أنواع الإشعارات',
            ),
          IconButton(
            onPressed: c.loadingHistory ? null : c.loadHistory,
            icon: const Icon(Icons.refresh),
            tooltip: _strings.retry,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (!widget.historyOnly) ..._composer(c),
          if (!widget.historyOnly) const SizedBox(height: 24),
          if (!widget.historyOnly)
            Text(
              _strings.historyTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          const SizedBox(height: 8),
          ..._history(c),
        ],
      ),
    );
  }

  List<Widget> _composer(AdminMessagesController c) => [
    Text(_strings.audienceLabel, style: Theme.of(context).textTheme.titleSmall),
    const SizedBox(height: 8),
    SegmentedButton<MessageAudience>(
      segments: [
        for (final audience in MessageAudience.values)
          ButtonSegment(
            value: audience,
            label: Text(_strings.audience(audience)),
          ),
      ],
      selected: {c.audience},
      onSelectionChanged: c.busy ? null : (set) => c.chooseAudience(set.first),
    ),
    const SizedBox(height: 16),
    TextField(
      controller: _title,
      maxLength: 120,
      enabled: !c.busy,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: _strings.titleField,
        border: const OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 12),
    TextField(
      controller: _body,
      maxLength: 500,
      maxLines: 5,
      enabled: !c.busy,
      decoration: InputDecoration(
        labelText: _strings.bodyField,
        border: const OutlineInputBorder(),
      ),
    ),
    const SizedBox(height: 12),
    FilledButton.icon(
      onPressed: c.busy ? null : _send,
      icon: c.busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.send_outlined),
      label: Text(_strings.send),
    ),
  ];

  List<Widget> _history(AdminMessagesController c) {
    if (c.loadingHistory && c.history.isEmpty) {
      return const [
        Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          ),
        ),
      ];
    }
    final failure = c.historyFailure;
    if (failure != null) {
      return [
        Text(_strings.loadFailure(failure)),
        TextButton(onPressed: c.loadHistory, child: Text(_strings.retry)),
      ];
    }
    if (c.history.isEmpty) return [Text(_strings.emptyHistory)];
    return [for (final message in c.history) _MessageTile(message: message)];
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.message});

  static const _strings = AdminMessagesStrings();
  final SentMessage message;

  static String _two(int n) => n.toString().padLeft(2, '0');

  String get _when {
    final t = message.sentAt;
    return t == null
        ? ''
        : '${t.year}-${_two(t.month)}-${_two(t.day)} ${_two(t.hour)}:${_two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(message.title),
      subtitle: Text(
        '${message.body}\n${_strings.audienceName(message.audience)} · ${_strings.recipientsOf(message.recipients)} · $_when',
      ),
      isThreeLine: true,
    ),
  );
}
