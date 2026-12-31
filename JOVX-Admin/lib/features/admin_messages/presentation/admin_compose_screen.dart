import 'package:flutter/material.dart';

import '../../../core/widgets/admin_snack.dart';
import '../domain/admin_messages.dart';
import 'admin_messages_controller.dart';
import 'admin_messages_strings.dart';

/// Writes a message to every member or every partner. The server fixes who
/// that is; the confirmation shows how many it will reach. A successful send
/// closes the screen with the number it reached (the sender's [controller]
/// has already refreshed the sent list).
class AdminComposeScreen extends StatefulWidget {
  const AdminComposeScreen({super.key, required this.controller});

  final AdminMessagesController controller;

  @override
  State<AdminComposeScreen> createState() => _AdminComposeScreenState();
}

class _AdminComposeScreenState extends State<AdminComposeScreen> {
  static const _strings = AdminMessagesStrings();
  final _title = TextEditingController();
  final _body = TextEditingController();

  AdminMessagesController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _say(String text) =>
      showAdminSnack(context, text);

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
      Navigator.of(context).pop(reached);
    } on AdminMessagesException catch (error) {
      if (mounted) _say(_strings.failure(error.reason));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Scaffold(
      appBar: AppBar(title: Text(_strings.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          Text(
            _strings.audienceLabel,
            style: Theme.of(context).textTheme.titleSmall,
          ),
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
            onSelectionChanged: c.busy
                ? null
                : (set) => c.chooseAudience(set.first),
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
        ],
      ),
    );
  }
}
