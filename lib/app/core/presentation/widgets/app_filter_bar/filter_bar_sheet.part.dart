part of 'filter_bar.dart';

class _SortSheet extends StatefulWidget {
  const _SortSheet({
    required this.options,
    required this.sortKey,
    required this.ascending,
    required this.onSort,
  });

  final List<FilterBarSortOption> options;
  final String? sortKey;
  final bool ascending;
  final void Function(String key, bool ascending) onSort;

  @override
  State<_SortSheet> createState() => _SortSheetState();
}

class _SortSheetState extends State<_SortSheet> {
  late String? _key = widget.sortKey ?? widget.options.first.key;
  late bool _ascending = widget.ascending;

  @override
  Widget build(BuildContext context) => Padding(
    padding: context.ui.padding.all(AppSpacing.md),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(CatalogUiKeys.sortBy, type: AppTextType.titleMedium),
        context.ui.spacing.gap(AppSpacing.sm),
        for (final option in widget.options)
          AppButton(
            option.label,
            variant: option.key == _key
                ? AppButtonVariant.primary
                : AppButtonVariant.text,
            onPressed: () => setState(() => _key = option.key),
          ),
        context.ui.spacing.gap(AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: AppButton(
                CatalogUiKeys.sortAscendingLabel,
                icon: AppIcons.sortAscending,
                variant: _ascending
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
                onPressed: () => setState(() => _ascending = true),
              ),
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            Expanded(
              child: AppButton(
                CatalogUiKeys.sortDescendingLabel,
                icon: AppIcons.sortDescending,
                variant: !_ascending
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
                onPressed: () => setState(() => _ascending = false),
              ),
            ),
          ],
        ),
        context.ui.spacing.gap(AppSpacing.md),
        AppButton(
          CatalogUiKeys.done,
          onPressed: _key == null
              ? null
              : () => widget.onSort(_key!, _ascending),
        ),
      ],
    ),
  );
}
