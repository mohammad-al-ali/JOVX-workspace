import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../auth/admin_auth_providers.dart';
import 'handover_section.dart';
import 'points_store_providers.dart';
import 'points_store_strings.dart';
import 'products_section.dart';
import 'reservations_section.dart';

enum PointsStoreSection { products, reservations, handover, log }

/// The «متجر النقاط» tab of «الشركاء والمتجر»: products, reservations waiting
/// for pickup, hand-over and the operations log. Each section shows only when
/// the staff member's capability allows it (the server enforces the same).
class PointsStoreScreen extends ConsumerStatefulWidget {
  /// Products, reservations and the log (`rewards.manage`).
  final bool canManage;

  /// The hand-over scan (`rewards.handover`).
  final bool canHandover;
  final Future<String?> Function() pickImage;
  final PointsStoreCodeReader? readCode;

  /// The staff member's authorities could not be read: nothing is offered and
  /// no data is requested until they are read again.
  final bool authoritiesUnknown;

  /// Told with the authorities a retry read, so the shell can follow.
  final ValueChanged<Set<String>>? onAuthoritiesRead;

  const PointsStoreScreen({
    super.key,
    required this.canManage,
    required this.canHandover,
    this.pickImage = AdminMediaPicker.pickProductImage,
    this.readCode,
    this.authoritiesUnknown = false,
    this.onAuthoritiesRead,
  });

  @override
  ConsumerState<PointsStoreScreen> createState() => PointsStoreScreenState();
}

class PointsStoreScreenState extends ConsumerState<PointsStoreScreen> {
  final productsKey = GlobalKey<ProductsSectionState>();
  final readyKey = GlobalKey<ReservationsSectionState>();
  final logKey = GlobalKey<ReservationsSectionState>();
  late PointsStoreSection selected;
  final visited = <PointsStoreSection>{};
  bool retrying = false;

  List<(PointsStoreSection, String)> get sections => [
    if (widget.canManage) ...[
      (PointsStoreSection.products, PointsStoreStrings.sectionProducts),
      (PointsStoreSection.reservations, PointsStoreStrings.sectionReservations),
    ],
    if (widget.canHandover)
      (PointsStoreSection.handover, PointsStoreStrings.sectionHandover),
    if (widget.canManage)
      (PointsStoreSection.log, PointsStoreStrings.sectionLog),
  ];

  @override
  void initState() {
    super.initState();
    selected = sections.firstOrNull?.$1 ?? PointsStoreSection.products;
  }

  /// Reloads the section on screen (pull-to-refresh of the hub).
  Future<void> refresh() async {
    switch (selected) {
      case PointsStoreSection.products:
        await productsKey.currentState?.refresh();
      case PointsStoreSection.reservations:
        await readyKey.currentState?.refresh();
      case PointsStoreSection.log:
        await logKey.currentState?.refresh();
      case PointsStoreSection.handover:
        break;
    }
  }

  /// Reads the authorities again through the auth repository. A second tap
  /// while it runs sends nothing.
  Future<void> _retryAuthorities() async {
    if (retrying) return;
    setState(() {
      retrying = true;
    });
    try {
      final authorities = await ref
          .read(adminAuthRepositoryProvider)
          .authorities();
      if (!mounted) return;
      widget.onAuthoritiesRead?.call(authorities);
    } catch (_) {
      // The message stays; the button is back for another try.
    } finally {
      if (mounted) setState(() => retrying = false);
    }
  }

  Widget _unknownAuthorities() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          PointsStoreStrings.authoritiesUnknown,
          key: Key('points-store-authorities-unknown'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('points-store-authorities-retry'),
          onPressed: retrying ? null : _retryAuthorities,
          child: retrying
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(PointsStoreStrings.retry),
        ),
      ],
    ),
  );

  Widget _build(PointsStoreSection section) {
    if (!visited.contains(section) && section != selected) {
      return const SizedBox.shrink();
    }
    final repository = ref.read(pointsStoreRepositoryProvider);
    return switch (section) {
      PointsStoreSection.products => ProductsSection(
        key: productsKey,
        repository: repository,
        pickImage: widget.pickImage,
      ),
      PointsStoreSection.reservations => ReservationsSection(
        key: readyKey,
        repository: repository,
        waitingOnly: true,
      ),
      PointsStoreSection.handover => widget.readCode == null
          ? HandoverSection(repository: repository)
          : HandoverSection(repository: repository, readCode: widget.readCode!),
      PointsStoreSection.log => ReservationsSection(
        key: logKey,
        repository: repository,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final list = sections;
    if (list.isEmpty) {
      return widget.authoritiesUnknown
          ? _unknownAuthorities()
          : const Center(child: Text(PointsStoreStrings.noAccess));
    }
    if (!list.any((entry) => entry.$1 == selected)) selected = list.first.$1;
    visited.add(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              for (final (section, label) in list)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    key: Key('points-store-section-${section.name}'),
                    label: Text(label),
                    selected: selected == section,
                    showCheckmark: false,
                    selectedColor: AdminPalette.forest,
                    labelStyle: TextStyle(
                      color: selected == section
                          ? AdminPalette.surface
                          : AdminPalette.forest,
                    ),
                    onSelected: (_) => setState(() => selected = section),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: list.indexWhere((entry) => entry.$1 == selected),
            children: [for (final (section, _) in list) _build(section)],
          ),
        ),
      ],
    );
  }
}
