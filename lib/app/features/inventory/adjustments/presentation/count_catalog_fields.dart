part of 'count_editor_page.dart';

class _CountCatalogFields extends StatelessWidget {
  const _CountCatalogFields({required this.editor, required this.enabled});

  final CountEditorCubit editor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    String label(AppKey key) => key.tr(context: context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: context.ui.spacing.sm,
        children: [
          CoreEntityPickerField<int>(
            label: label(CountKeys.product),
            selected: const [],
            enabled: editor.canSave,
            options: [
              for (final e in editor.catalog.products.entries)
                AppEntityOption(value: e.key, label: e.value),
            ],
            onChanged: (v) {
              if (v.firstOrNull case final product?)
                showCountMatrix(context, editor, product);
            },
          ),
          CoreEntityPickerField<int>(
            label: label(CountKeys.addCategory),
            selected: const [],
            enabled: editor.canSave,
            options: [
              for (final e in editor.catalog.categories.entries)
                AppEntityOption(value: e.key, label: e.value),
            ],
            onChanged: (v) {
              if (v.firstOrNull case final id?) editor.category(id);
            },
          ),
          AppButton(
            CountKeys.refresh,
            icon: AppIcons.refresh,
            onPressed: enabled && editor.canEdit
                ? () async {
                    editor.setBusy(true);
                    await editor.loadBalances(refresh: true);
                    if (!editor.isClosed) editor.setBusy(false);
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
