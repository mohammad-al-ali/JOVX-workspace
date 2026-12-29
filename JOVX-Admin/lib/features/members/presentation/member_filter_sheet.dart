import 'package:flutter/material.dart';

import '../../../widgets/admin_filter_sheet.dart';
import '../domain/member_directory.dart';
import 'member_strings.dart';

/// Offers the filters of the members list; null when dismissed.
Future<MemberFilter?> showMemberFilterSheet(
  BuildContext context,
  MemberFilter current,
) async => (await showAdminFilterSheet<MemberFilter>(
  context,
  title: MemberStrings.filterTitle,
  current: current,
  options: [
    for (final filter in MemberFilter.values)
      (
        value: filter,
        label: MemberStrings.filter(filter),
        key: Key('member-filter-${filter.name}'),
      ),
  ],
))?.value;
