import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin_notifications_providers.dart';
import '../domain/admin_notifications.dart';
import 'admin_notifications_controllers.dart';
import 'admin_notifications_strings.dart';

/// How many pushes went out, failed or were skipped, and what recipients did with them.
class DeliveryStatsScreen extends StatefulWidget {
  const DeliveryStatsScreen({super.key, this.repository});

  final AdminNotificationsRepository? repository;

  @override
  State<DeliveryStatsScreen> createState() => _DeliveryStatsScreenState();
}

class _DeliveryStatsScreenState extends State<DeliveryStatsScreen> {
  static const _strings = AdminNotificationsStrings();
  late final DeliveryStatisticsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = DeliveryStatisticsController(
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
    final s = c.statistics;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_strings.statsTitle),
          actions: [
            IconButton(
              onPressed: c.loading ? null : c.load,
              icon: const Icon(Icons.refresh),
              tooltip: _strings.retry,
            ),
          ],
        ),
        body: s == null
            ? Center(
                child: c.loading
                    ? const CircularProgressIndicator()
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_strings.failure(
                            c.failure ?? AdminNotificationsFailure.unknown,
                          )),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: c.load,
                            child: Text(_strings.retry),
                          ),
                        ],
                      ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _section(_strings.deliverySection),
                  _row(_strings.sent, s.sent),
                  _row(_strings.pending, s.pending),
                  _row(_strings.skipped, s.skipped),
                  _row(_strings.failed, s.failed),
                  const SizedBox(height: 16),
                  _section(_strings.engagementSection),
                  _row(_strings.opened, s.opened),
                  _row(_strings.clicked, s.clicked),
                  _row(_strings.destinationOpened, s.destinationOpened),
                ],
              ),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  Widget _row(String label, int value) => Card(
    child: ListTile(
      title: Text(label),
      trailing: Text(
        '$value',
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
      ),
    ),
  );
}
