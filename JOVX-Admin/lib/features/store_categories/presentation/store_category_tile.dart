import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../domain/store_categories.dart';
import 'store_categories_strings.dart';

enum StoreCategoryAction { rename, icon, toggleHidden, delete }

/// One row of design 1: drag handle, icon, name, store count, state, menu.
class StoreCategoryTile extends StatelessWidget {
  final AdminStoreCategory category;
  final int index;
  final bool enabled;
  final ValueChanged<StoreCategoryAction> onAction;

  const StoreCategoryTile({
    super.key,
    required this.category,
    required this.index,
    required this.enabled,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final muted = category.hidden;
    return Material(
      color: AdminPalette.surface,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AdminPalette.line)),
        ),
        child: Row(
          children: [
            ReorderableDragStartListener(
              index: index,
              enabled: enabled,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                child: Icon(Icons.drag_indicator, color: AdminPalette.muted),
              ),
            ),
            _Icon(url: category.iconUrl, muted: muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: muted ? AdminPalette.muted : AdminPalette.ink,
                    ),
                  ),
                  Text(
                    [
                      StoreCategoriesStrings.stores(category),
                      if (category.iconUrl == null)
                        StoreCategoriesStrings.noIcon,
                    ].join(' · '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              muted
                  ? StoreCategoriesStrings.hidden
                  : StoreCategoriesStrings.visible,
              key: ValueKey('store-category-state-${category.id}'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: muted ? AdminPalette.gold : AdminPalette.brandHighlight,
              ),
            ),
            PopupMenuButton<StoreCategoryAction>(
              key: ValueKey('store-category-menu-${category.id}'),
              enabled: enabled,
              onSelected: onAction,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: StoreCategoryAction.rename,
                  child: Text(StoreCategoriesStrings.rename),
                ),
                const PopupMenuItem(
                  value: StoreCategoryAction.icon,
                  child: Text(StoreCategoriesStrings.changeIcon),
                ),
                PopupMenuItem(
                  value: StoreCategoryAction.toggleHidden,
                  child: Text(
                    muted
                        ? StoreCategoriesStrings.show
                        : StoreCategoriesStrings.hide,
                  ),
                ),
                // A category with stores is hidden, never deleted.
                PopupMenuItem(
                  value: StoreCategoryAction.delete,
                  enabled: category.deletable,
                  child: Text(
                    category.deletable
                        ? StoreCategoriesStrings.delete
                        : StoreCategoriesStrings.deleteOnlyEmpty,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  final String? url;
  final bool muted;
  const _Icon({required this.url, required this.muted});

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      url == null ? Icons.hide_image_outlined : Icons.storefront_outlined,
      color: AdminPalette.muted,
      size: 20,
    );
    return Container(
      width: 40,
      height: 40,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: muted ? AdminPalette.softGray : AdminPalette.greenSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: url == null
          ? fallback
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
    );
  }
}

/// Asks for a category name; null when cancelled.
Future<String?> showStoreCategoryNameDialog(
  BuildContext context, {
  required String title,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (context) => _NameDialog(title: title, initial: initial),
);

class _NameDialog extends StatefulWidget {
  final String title;
  final String initial;
  const _NameDialog({required this.title, required this.initial});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  void _submit() {
    final text = name.text.trim();
    if (text.isNotEmpty) Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const Key('store-category-name'),
      controller: name,
      autofocus: true,
      maxLength: 60,
      onSubmitted: (_) => _submit(),
      decoration: const InputDecoration(
        labelText: StoreCategoriesStrings.name,
        hintText: StoreCategoriesStrings.nameHint,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(StoreCategoriesStrings.cancel),
      ),
      FilledButton(
        key: const Key('store-category-name-save'),
        onPressed: _submit,
        child: const Text(StoreCategoriesStrings.save),
      ),
    ],
  );
}
