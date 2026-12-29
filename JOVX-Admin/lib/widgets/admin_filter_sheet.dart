import 'package:flutter/material.dart';

import '../core/theme/admin_tokens.dart';

/// The choices behind the sliders button of a list. Null when dismissed; the
/// record carries the chosen value, which may itself be null («الكل»).
Future<({T value})?> showAdminFilterSheet<T>(
  BuildContext context, {
  required String title,
  required List<({T value, String label, Key key})> options,
  required T current,
}) => showModalBottomSheet<({T value})>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AdminSpace.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final option in options)
            ListTile(
              key: option.key,
              selected: option.value == current,
              title: Text(option.label),
              trailing: option.value == current
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.pop(context, (value: option.value)),
            ),
        ],
      ),
    ),
  ),
);

/// The same sheet with more than one group of choices. Picking one choice
/// closes it; the record says which group it came from.
Future<({int group, String value})?> showAdminFilterGroups(
  BuildContext context, {
  required List<({String title, Map<String, String> options, String current})>
  groups,
}) => showModalBottomSheet<({int group, String value})>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .7,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: AdminSpace.sm),
        children: [
          for (final (index, group) in groups.indexed) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AdminSpace.md),
              child: Text(
                group.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final option in group.options.entries)
              ListTile(
                key: ValueKey('filter-$index-${option.key}'),
                dense: true,
                selected: option.key == group.current,
                title: Text(option.value),
                trailing: option.key == group.current
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(
                  context,
                  (group: index, value: option.key),
                ),
              ),
          ],
        ],
      ),
    ),
  ),
);
