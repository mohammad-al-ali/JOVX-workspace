import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/open_partner_store.dart';
import '../../partners/presentation/partner_details_screen.dart';

/// «متجري»: the partner's own page exactly as a member sees it, built from the same screen
/// ([PartnerDetailsScreen]) so the partner sees what the customers see, products included.
class PartnerStorefrontTab extends StatefulWidget {
  const PartnerStorefrontTab({
    super.key,
    required this.appController,
    required this.storeId,
    this.directory = const SpringPartnerDirectoryRepository(),
    this.resolve,
  });

  final JovxController appController;

  /// The partner's store id on the server; null when the account has no store.
  final Future<String?> Function() storeId;
  final PartnerDirectoryRepository directory;

  /// Replaces the lookup of the page's inputs, in tests.
  final Future<PartnerPageTarget?> Function(String storeId)? resolve;

  @override
  State<PartnerStorefrontTab> createState() => _PartnerStorefrontTabState();
}

class _PartnerStorefrontTabState extends State<PartnerStorefrontTab> {
  PartnerPageTarget? _target;
  bool _loading = true;
  bool _failed = false;
  bool _noStore = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
      _noStore = false;
    });
    try {
      final id = await widget.storeId();
      if (id == null || id.isEmpty) {
        if (mounted) setState(() => _noStore = true);
        return;
      }
      final target = await (widget.resolve?.call(id) ??
          resolvePartnerPage(widget.appController, id, directory: widget.directory));
      if (!mounted) return;
      setState(() {
        _target = target;
        _failed = target == null;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_noStore) return const Center(child: Text(JovxPartnerStoreStrings.storefrontNoStore));
    final target = _target;
    if (_failed || target == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: JovxErrorState(message: JovxPartnerStoreStrings.storefrontFailed, onRetry: _load),
      );
    }
    return PartnerDetailsScreen(
      key: const Key('partner-storefront'),
      controller: widget.appController,
      partner: target.partner,
      springPartnerId: target.springPartnerId,
      tier: target.tier,
      userLatitude: widget.appController.userLatitude,
      userLongitude: widget.appController.userLongitude,
      initialTab: PartnerPageTab.store,
    );
  }
}
