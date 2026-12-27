import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jovx_image_upload/jovx_image_upload.dart';

import '../../../core/media/admin_image_uploads.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/platform/admin_media_picker.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import '../data/api_store_category_repository.dart';
import '../domain/store_categories.dart';
import 'store_categories_controller.dart';
import 'store_categories_strings.dart';
import 'store_category_tile.dart';

final storeCategoryRepositoryProvider = Provider<StoreCategoryRepository>(
  (ref) => ApiStoreCategoryRepository(ref.watch(jovxApiProvider)),
);

/// The store categories members see as chips on the partners page (design 1,
/// owner choice 2026-12-05): drag to reorder; the menu renames, changes the
/// icon, hides or shows, and deletes an empty category.
class StoreCategoriesScreen extends ConsumerStatefulWidget {
  /// Picks the icon file; tests pass their own.
  final Future<String?> Function() pickIcon;

  const StoreCategoriesScreen({
    super.key,
    this.pickIcon = AdminMediaPicker.pickImage,
  });

  @override
  ConsumerState<StoreCategoriesScreen> createState() =>
      StoreCategoriesScreenState();
}

class StoreCategoriesScreenState extends ConsumerState<StoreCategoriesScreen> {
  late final StoreCategoriesController controller = StoreCategoriesController(
    ref.read(storeCategoryRepositoryProvider),
  )..load();

  /// Reads again; what is shown stays until the answer arrives.
  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _report(StoreCategoryFailure? failure, String done) {
    if (!mounted) return;
    // The newest result replaces the one still shown.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (failure == null) {
      showAdminSnack(context, done);
    } else {
      showAdminSnack(
        context,
        StoreCategoriesStrings.failure(failure),
        error: true,
      );
    }
  }

  Future<void> _create() async {
    final name = await showStoreCategoryNameDialog(
      context,
      title: StoreCategoriesStrings.add,
    );
    if (name == null) return;
    _report(await controller.create(name), StoreCategoriesStrings.created);
  }

  Future<void> _act(
    AdminStoreCategory category,
    StoreCategoryAction action,
  ) async {
    switch (action) {
      case StoreCategoryAction.rename:
        final name = await showStoreCategoryNameDialog(
          context,
          title: StoreCategoriesStrings.rename,
          initial: category.name,
        );
        if (name == null || name == category.name) return;
        _report(
          await controller.rename(category.id, name),
          StoreCategoriesStrings.saved,
        );
      case StoreCategoryAction.icon:
        final image = await pickImageWithPreview(
          context,
          pick: widget.pickIcon,
          spec: AdminImageUploads.categoryIcon,
          confirmLabel: ImageUploadStrings.upload,
        );
        if (image == null || !mounted) return;
        _report(
          await controller.uploadIcon(category.id, image.value),
          StoreCategoriesStrings.iconSaved,
        );
      case StoreCategoryAction.toggleHidden:
        _report(
          await controller.setHidden(category.id, !category.hidden),
          StoreCategoriesStrings.saved,
        );
      case StoreCategoryAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(StoreCategoriesStrings.deleteTitle(category.name)),
            content: const Text(StoreCategoriesStrings.deleteBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(StoreCategoriesStrings.cancel),
              ),
              FilledButton(
                key: const Key('store-category-delete-confirm'),
                style: adminDangerButton,
                onPressed: () => Navigator.pop(context, true),
                child: const Text(StoreCategoriesStrings.delete),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        _report(
          await controller.delete(category.id),
          StoreCategoriesStrings.deleted,
        );
    }
  }

  Future<void> _move(int oldIndex, int newIndex) async {
    final failure = await controller.move(oldIndex, newIndex);
    if (failure != null) _report(failure, '');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final categories = controller.categories;
      if (controller.loading && categories.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (controller.failed && categories.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(StoreCategoriesStrings.loadFailed),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: controller.load,
                child: const Text(StoreCategoriesStrings.retry),
              ),
            ],
          ),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 12, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    StoreCategoriesStrings.dragHint,
                    style: TextStyle(color: AdminPalette.muted, fontSize: 12),
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('store-category-add'),
                  onPressed: controller.busy ? null : _create,
                  icon: const Icon(Icons.add),
                  label: const Text(StoreCategoriesStrings.add),
                ),
              ],
            ),
          ),
          if (controller.busy) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: categories.isEmpty
                ? const Center(child: Text(StoreCategoriesStrings.empty))
                : RefreshIndicator(
                    onRefresh: controller.load,
                    child: ReorderableListView.builder(
                      key: const Key('store-categories-list'),
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                      itemCount: categories.length,
                      onReorderItem: _move,
                      footer: const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          StoreCategoriesStrings.hiddenNote,
                          style: TextStyle(
                            color: AdminPalette.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return StoreCategoryTile(
                          key: ValueKey('store-category-${category.id}'),
                          category: category,
                          index: index,
                          enabled: !controller.busy,
                          onAction: (action) => _act(category, action),
                        );
                      },
                    ),
                  ),
          ),
        ],
      );
    },
  );
}
