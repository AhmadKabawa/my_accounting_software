import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_filter_presets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_sort_presets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class LookupPickerField extends StatelessWidget {
  const LookupPickerField({
    super.key,
    required this.spec,
    required this.cubit,
    required this.value,
    required this.readOnly,
    required this.onChanged,
    this.enabled = true,
    this.fallbackNames = const <int, String>{},
    this.loadErrorFallbackKey,
    this.quickAdd,
    this.fallbackItems = const <int, CatalogLookup>{},
  });

  final LookupFieldSpec spec;
  final LookupPickerCubit cubit;
  final List<int> value;
  final bool readOnly;
  final bool enabled;
  final Map<int, String> fallbackNames;
  final AppKey? loadErrorFallbackKey;
  final AppEntityQuickAdd<int>? quickAdd;
  final Map<int, CatalogLookup> fallbackItems;
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LookupPickerCubit, LookupPickerState>(
      bloc: cubit,
      builder: (context, state) {
        final caps = spec.kind.capabilities;
        final filters = <AppEntityFilter<int>>[
          if (spec.showFilters && spec.showCode && caps.supportsCodeFilter)
            LookupFilterPresets.code(context: context),
          if (spec.showFilters &&
              caps.supportsLevelFilter &&
              !spec.filters.any((filter) => filter.id == 'category_level'))
            LookupFilterPresets.level(context: context),
          if (spec.showFilters) ...spec.filters,
        ];
        final sorts = <AppEntitySort<int>>[
          if (spec.showSort && caps.supportsSortByName)
            LookupSortPresets.name(context: context),
          if (spec.showSort && caps.supportsSortByCode)
            LookupSortPresets.code(context: context),
          if (spec.showSort) ...spec.sorts,
        ];
        final options = <AppEntityOption<int>>[
          for (final item in state.items)
            spec.optionBuilder?.call(item) ??
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: spec.showCode ? item.code : null,
                  isActive: item.isActive,
                  data: {'parentId': item.parentId},
                ),
        ];
        for (final id in value) {
          if (options.any((option) => option.value == id)) continue;
          final knownName = state.known[id]?.name;
          final fallbackName = fallbackNames[id];
          final label =
              knownName ??
              fallbackName ??
              CommonKeys.noValue.tr(context: context);
          final fallbackItem = state.known[id] ?? fallbackItems[id];
          final fallbackOption = fallbackItem == null
              ? null
              : spec.optionBuilder?.call(
                  CatalogLookup(
                    id: fallbackItem.id,
                    name: label,
                    code: fallbackItem.code,
                    parentId: fallbackItem.parentId,
                  ),
                );
          options.add(
            fallbackOption ??
                AppEntityOption<int>(
                  value: id,
                  label: label,
                  data: fallbackItem == null
                      ? null
                      : {'parentId': fallbackItem.parentId},
                ),
          );
        }
        final loading =
            state.status == LookupPickerStatus.loading ||
            state.status == LookupPickerStatus.loadingMore;
        final quickAdd =
            this.quickAdd ??
            (spec.quickAddLabelKey == null
                ? null
                : ProductDetailsQuickAdd.quickAdd(
                    label: spec.quickAddLabelKey!.tr(context: context),
                    kind: spec.kind,
                    cubit: cubit,
                  ));
        final canQuickAdd = !readOnly && enabled && quickAdd != null;
        final loadError = state.status == LookupPickerStatus.error
            ? (state.failure?.messageKey ?? loadErrorFallbackKey)?.tr(
                context: context,
              )
            : null;
        return CatalogEntityPickerField<int>(
          key: ValueKey(spec.kind),
          options: options,
          selected: value,
          selectionMode: spec.selectionMode == LookupFieldSelectionMode.multi
              ? AppEntitySelectionMode.multi
              : AppEntitySelectionMode.single,
          maxSelected: spec.maxSelected,
          clearable: spec.clearable,
          label: spec.labelKey.tr(context: context),
          enabled: enabled,
          readOnly: readOnly,
          isLoading: loading,
          loadError: loadError,
          onRetry: readOnly ? null : cubit.retry,
          hasMore: state.hasMore,
          onLoadMore: cubit.loadMore,
          filters: filters,
          sorts: sorts,
          quickAdd: quickAdd,
          canQuickAdd: canQuickAdd,
          onSearchChanged: null,
          onQueryChanged: spec.kind.isServerPaged
              ? (search, filters, sortId, direction) {
                  final queryFilters = LookupFilterPresets.toQuery(filters);
                  final LookupSort? sort = sortId == null
                      ? null
                      : LookupSort(
                          field: sortId == 'code'
                              ? LookupSortField.code
                              : LookupSortField.name,
                          ascending:
                              direction == AppEntitySortDirection.ascending,
                        );
                  cubit.applyQuery(
                    search: search,
                    hasCode: queryFilters.hasCode,
                    level: queryFilters.level,
                    sort: sort,
                  );
                }
              : null,
          onChanged: onChanged,
        );
      },
    );
  }
}

/// Small shared adapter for catalog-backed multi-select fields in product
/// details. It keeps feature owners on the details/shared contract boundary.
class SharedCatalogPickerOption<T> {
  const SharedCatalogPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

class SharedCatalogMultiSelectPicker<T> extends StatelessWidget {
  const SharedCatalogMultiSelectPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onChanged,
    this.showSelectAll = true,
    this.clearable = false,
    this.enabled = true,
    this.readOnly = false,
    this.singleLine = false,
  });

  final List<SharedCatalogPickerOption<T>> options;
  final List<T> selected;
  final String label;
  final ValueChanged<List<T>> onChanged;
  final bool showSelectAll;
  final bool clearable;
  final bool enabled;
  final bool readOnly;

  /// Summary on one line, without the label above the field.
  final bool singleLine;

  @override
  Widget build(BuildContext context) {
    return CatalogEntityPickerField<T>(
      options: [
        for (final option in options)
          AppEntityOption<T>(
            value: option.value,
            label: option.label,
            subtitle: option.subtitle,
          ),
      ],
      selected: selected,
      selectionMode: AppEntitySelectionMode.multi,
      showSelectAll: showSelectAll,
      clearable: clearable,
      label: singleLine ? null : label,
      hint: singleLine ? label : null,
      singleLine: singleLine,
      enabled: enabled,
      readOnly: readOnly,
      onChanged: onChanged,
    );
  }
}
