import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/state/admin_overview_controller.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../widgets/admin_widgets.dart';
import 'admin_operations_v2_model.dart';

part 'admin_operations_v2_widgets.dart';

class AdminOperationsScreen extends StatefulWidget {
  final AdminOverviewController overview;
  final AdminCapabilities capabilities;
  final AdminDestinationOpener onOpenDestination;

  const AdminOperationsScreen({
    super.key,
    required this.overview,
    required this.capabilities,
    required this.onOpenDestination,
  });

  @override
  State<AdminOperationsScreen> createState() => _AdminOperationsScreenState();
}

class _AdminOperationsScreenState extends State<AdminOperationsScreen> {
  AdminOperationsFilter filter = AdminOperationsFilter.all;

  AdminOperationsV2Model get model => AdminOperationsV2Model.fromOverview(
        snapshot: widget.overview.snapshot,
        capabilities: widget.capabilities,
        refreshing: widget.overview.refreshing,
        error: widget.overview.error,
        updatedAt: widget.overview.updatedAt,
      );

  @override
  void initState() {
    super.initState();
    widget.overview.addListener(_onOverviewChanged);
    if (widget.overview.snapshot.isEmpty) {
      unawaited(widget.overview.refresh());
    }
  }

  @override
  void didUpdateWidget(covariant AdminOperationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overview == widget.overview) return;
    oldWidget.overview.removeListener(_onOverviewChanged);
    widget.overview.addListener(_onOverviewChanged);
    if (widget.overview.snapshot.isEmpty) {
      unawaited(widget.overview.refresh());
    }
  }

  @override
  void dispose() {
    widget.overview.removeListener(_onOverviewChanged);
    super.dispose();
  }

  void _onOverviewChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _open(AdminDestinationId destination) {
    return widget.onOpenDestination(AdminRouteIntent(destination));
  }

  @override
  Widget build(BuildContext context) {
    final view = model;
    if (widget.overview.snapshot.isEmpty) {
      if (view.health == AdminOperationsHealth.unavailable) {
        return _OperationsLoadFailure(
          message: widget.overview.error,
          onRetry: widget.overview.refresh,
        );
      }
      return const _OperationsLoading();
    }

    final visibleItems = view.filtered(filter);
    return RefreshIndicator(
      onRefresh: widget.overview.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
        children: [
          _OperationsHero(
            model: view,
            role: roleArabic(widget.capabilities.role),
            onOpenPrimary: view.primaryItem == null
                ? null
                : () => unawaited(_open(view.primaryItem!.destination)),
          ),
          const SizedBox(height: 10),
          _OperationsHealthStrip(
            health: view.health,
            generatedAt: view.generatedAt,
            error: widget.overview.error,
            onRefresh: widget.overview.refreshing
                ? null
                : () => unawaited(widget.overview.refresh()),
          ),
          const SizedBox(height: 20),
          const AdminSectionHeader(
            title: 'مسارات التشغيل',
            subtitle: 'فلترة المسارات بحسب حالة العمل الحالية',
          ),
          const SizedBox(height: 10),
          _OperationsFilterBar(
            selected: filter,
            model: view,
            onSelected: (value) => setState(() => filter = value),
          ),
          const SizedBox(height: 12),
          if (visibleItems.isEmpty)
            _OperationsFilterEmpty(filter: filter)
          else
            ...visibleItems.map(
              (item) => _OperationV2Card(
                item: item,
                onTap: () => unawaited(_open(item.destination)),
              ),
            ),
          if (view.items.isNotEmpty) ...[
            const SizedBox(height: 16),
            const _OperationsCountNotice(),
          ],
        ],
      ),
    );
  }
}
