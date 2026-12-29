import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../domain/partner_store_repository.dart';
import 'partner_home_controller.dart';
import 'partner_product_form_screen.dart' show PartnerPickImage;
import 'partner_store_controller.dart';
import 'partner_store_form_screen.dart';
import 'partner_store_hours_sheet.dart';
import 'partner_store_logo.dart';
import 'partner_store_sections.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerStoreStrings.errors['FORBIDDEN']!,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerStoreStrings.loadFailed,
};

/// «متجري»: the store's public details and working hours, each with its own edit.
class PartnerMyStoreScreen extends StatelessWidget {
  const PartnerMyStoreScreen({super.key, required this.controller, this.locate, this.pickImage});

  final PartnerStoreController controller;

  /// Reads the phone's position for «استخدم موقعي الحالي»; tests replace it.
  final PartnerLocate? locate;

  /// Picks the logo picture; tests replace the phone's picker.
  final PartnerPickImage? pickImage;

  Future<void> _edit(BuildContext context, PartnerStore store) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerStoreFormScreen(controller: controller, store: store, locate: locate),
        ),
      ),
    );
    if (saved == true && context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.saved);
  }

  Future<void> _hours(BuildContext context, PartnerStore store) async {
    final saved = await showPartnerStoreHoursSheet(context, controller: controller, store: store);
    if (saved == true && context.mounted) showJovxSnack(context, JovxPartnerStoreStrings.hoursSaved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerStoreStrings.title),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final section = controller.stores;
        final stores = section.value;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (stores == null)
                section.failed
                    ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.load)
                    : const JovxSkeletonBar(height: 220, radius: 18)
              else ...[
                if (section.failed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: JovxErrorState(
                      message: _failureText(section.failure!),
                      onRetry: controller.load,
                      layout: JovxErrorLayout.banner,
                    ),
                  ),
                if (stores.isEmpty)
                  JovxEmptyState(icon: Icons.storefront_outlined, title: JovxPartnerStoreStrings.empty),
                for (final s in stores) ...[
                  PartnerStoreSections(
                    store: s,
                    onEdit: () => _edit(context, s),
                    onHours: () => _hours(context, s),
                    onChangeLogo: () => changeStoreLogo(context, controller, s, pickImage: pickImage),
                    onRemoveLogo: () => removeStoreLogo(context, controller, s),
                  ),
                  const SizedBox(height: 22),
                ],
              ],
            ],
          ),
        );
      },
    ),
  );
}
