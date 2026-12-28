import 'package:flutter/material.dart';

import '../../widgets/admin_filter_sheet.dart';
import '../partners_list/domain/partners_list.dart';
import '../partners_list/presentation/partners_list_strings.dart';
import 'partners_screen_strings.dart';

/// Offers the filters of the partners list. Null when dismissed; the record
/// holds a null status for «الكل».
Future<({PartnerStatus? value})?> showPartnerFilterSheet(
  BuildContext context,
  PartnerStatus? current,
) => showAdminFilterSheet<PartnerStatus?>(
  context,
  title: PartnersScreenStrings.filterTitle,
  current: current,
  options: [
    (
      value: null,
      label: PartnersScreenStrings.all,
      key: const Key('partner-filter-all'),
    ),
    for (final status in const [
      PartnerStatus.pending,
      PartnerStatus.active,
      PartnerStatus.suspended,
      PartnerStatus.terminated,
    ])
      (
        value: status,
        label: const PartnersListStrings().status(status),
        key: Key('partner-filter-${status.name}'),
      ),
  ],
);
