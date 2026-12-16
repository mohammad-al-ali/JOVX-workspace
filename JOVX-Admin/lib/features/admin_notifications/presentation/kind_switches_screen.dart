import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin_notifications_providers.dart';
import '../domain/admin_notifications.dart';
import 'admin_notifications_controllers.dart';
import 'admin_notifications_strings.dart';

/// Turns each kind of notification on or off for everyone (SUPER_ADMIN).
class KindSwitchesScreen extends StatefulWidget {
  const KindSwitchesScreen({super.key, this.repository});

  final AdminNotificationsRepository? repository;

  @override
  State<KindSwitchesScreen> createState() => _KindSwitchesScreenState();
}

class _KindSwitchesScreenState extends State<KindSwitchesScreen> {
  static const _strings = AdminNotificationsStrings();
  late final KindSwitchesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = KindSwitchesController(
      widget.repository ??
          ProviderScope.containerOf(
            context,
            listen: false,
          ).read(adminNotificationsRepositoryProvider),
    )..addListener(_changed);
    _controller.load();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(_strings.switchesTitle)),
        body: _body(c),
      ),
    );
  }

  Widget _body(KindSwitchesController c) {
    if (c.loading && c.switches.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.switches.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_strings.failure(c.failure ?? AdminNotificationsFailure.unknown)),
            const SizedBox(height: 12),
            FilledButton(onPressed: c.load, child: Text(_strings.retry)),
          ],
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_strings.switchesNote),
        if (c.failure != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _strings.failure(c.failure!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        for (final audience in SwitchAudience.values)
          ..._group(c, audience),
      ],
    );
  }

  List<Widget> _group(KindSwitchesController c, SwitchAudience audience) {
    final items = [
      for (final s in c.switches)
        if (s.audience == audience) s,
    ];
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 4),
        child: Text(
          _strings.audience(audience),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      for (final item in items)
        SwitchListTile(
          key: ValueKey('switch-${item.kind}'),
          title: Text(_strings.kind(item.kind)),
          value: item.enabled,
          onChanged: c.isChanging(item.kind) ? null : (v) => c.set(item, v),
        ),
    ];
  }
}
