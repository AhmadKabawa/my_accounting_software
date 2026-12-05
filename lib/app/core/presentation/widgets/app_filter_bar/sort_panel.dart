import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar_sort.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/sort_criterion_row.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

export 'filter_bar_sort.dart';

class SortPanel extends StatelessWidget {
  const SortPanel({
    super.key,
    required this.options,
    required this.sorts,
    this.defaultSorts = const [],
    required this.onChanged,
    this.maxSorts = 0,
    this.width,
  });

  final List<FilterBarSortOption> options;
  final List<FilterBarSort> sorts;
  final List<FilterBarSort> defaultSorts;
  final ValueChanged<List<FilterBarSort>> onChanged;
  final int maxSorts;
  final double? width;

  int get _limit =>
      maxSorts > 0 && maxSorts < options.length ? maxSorts : options.length;

  bool _usedElsewhere(String key, int index) =>
      sorts.indexed.any((entry) => entry.$1 != index && entry.$2.key == key);

  void _selectField(int index, String key) {
    if (_usedElsewhere(key, index) ||
        options.any((option) => option.key == key && !option.enabled)) {
      return;
    }
    final next = sorts.toList();
    if (index < next.length) {
      next[index] = FilterBarSort(key, next[index].ascending);
    } else if (index == next.length) {
      next.add(FilterBarSort(key, true));
    } else {
      return;
    }
    onChanged(next);
  }

  void _addField(String key) {
    if (sorts.length >= _limit ||
        sorts.any((sort) => sort.key == key) ||
        !options.any((option) => option.key == key && option.enabled)) {
      return;
    }
    onChanged([...sorts, FilterBarSort(key, true)]);
  }

  void _removeField(int index) {
    if (index <= 0 || index >= sorts.length) return;
    onChanged(sorts.toList()..removeAt(index));
  }

  void _toggleDirection(int index) {
    if (index >= sorts.length) return;
    final next = sorts.toList();
    next[index] = FilterBarSort(next[index].key, !next[index].ascending);
    onChanged(next);
  }

  void _moveFieldUp(int index) {
    if (index <= 0 || index >= sorts.length) return;
    final next = sorts.toList();
    final previous = next[index - 1];
    next[index - 1] = next[index];
    next[index] = previous;
    onChanged(next);
  }

  void _moveFieldDown(int index) {
    if (index < 0 || index >= sorts.length - 1) return;
    final next = sorts.toList();
    final following = next[index + 1];
    next[index + 1] = next[index];
    next[index] = following;
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final hasDuplicate =
        sorts.map((sort) => sort.key).toSet().length != sorts.length;
    final limitExceeded = sorts.length > _limit;
    final rowCount = sorts.isEmpty ? 1 : sorts.length;
    final maxWidth = context.ui.size.width(AppComponentSize.filterControlWidth);

    final fillWidth =
        width == double.infinity ||
        MediaQuery.sizeOf(context).width <
            ScreenEngine.compactContentBreakpoint;
    return SizedBox(
      width: fillWidth ? double.infinity : (width ?? maxWidth),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: fillWidth ? double.infinity : maxWidth,
        ),
        child: Padding(
          padding: context.ui.padding.all(AppSpacing.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: fillWidth
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < rowCount; index++) ...[
                if (index > 0) context.ui.spacing.gap(AppSpacing.sm),
                SortCriterionRow(
                  options: options,
                  current: index < sorts.length ? sorts[index] : null,
                  isUsedElsewhere: (key) => _usedElsewhere(key, index),
                  onSelect: (key) => _selectField(index, key),
                  onDirection:
                      index < sorts.length &&
                          !options.any(
                            (option) =>
                                option.key == sorts[index].key &&
                                !option.enabled,
                          )
                      ? () => _toggleDirection(index)
                      : null,
                  expandField: true,
                  onMoveUp: index > 0 ? () => _moveFieldUp(index) : null,
                  onMoveDown: index < sorts.length - 1
                      ? () => _moveFieldDown(index)
                      : null,
                  reserveRemoveSlot: sorts.length > 1 && index == 0,
                  onRemove: index > 0 ? () => _removeField(index) : null,
                ),
              ],
              if (options.isNotEmpty) ...[
                context.ui.spacing.gap(AppSpacing.sm),
                _addCriterionMenu(),
              ],
              if (defaultSorts.isNotEmpty) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                AppButton(
                  CatalogUiKeys.restoreDefaultSort,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: listEquals(sorts, defaultSorts)
                      ? null
                      : () => onChanged(defaultSorts),
                ),
              ],
              if (hasDuplicate || limitExceeded) ...[
                context.ui.spacing.gap(AppSpacing.xs),
                AppText(
                  hasDuplicate
                      ? CatalogUiKeys.sortFieldAlreadySelected
                      : CatalogUiKeys.sortLimitExceeded,
                  type: AppTextType.bodySmall,
                  color: context.ui.theme.colors.error,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _addCriterionMenu() {
    final available = options
        .where(
          (option) =>
              option.enabled && !sorts.any((sort) => sort.key == option.key),
        )
        .toList(growable: false);
    final canAdd = sorts.length < _limit && available.isNotEmpty;
    return AppDropdownMenu(
      minWidth: AppComponentSize.none,
      anchorBuilder: (context, toggle, open) => AppIconButton(
        AppIcons.add,
        tooltipKey: sorts.length >= _limit || available.isEmpty
            ? CatalogUiKeys.sortLimitExceeded
            : sorts.length == 1
            ? CatalogUiKeys.addSecondSortCriterion
            : CatalogUiKeys.thenBy,
        size: AppButtonSize.small,
        variant: sorts.length == 1
            ? AppButtonVariant.secondary
            : AppButtonVariant.text,
        onPressed: canAdd ? toggle : null,
      ),
      children: [
        for (final option in available)
          AppDropdownItem(
            label: option.label,
            closeOnActivate: false,
            onPressed: () => _addField(option.key),
          ),
      ],
    );
  }
}
