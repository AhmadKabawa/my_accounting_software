import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_filter_presets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_sort_presets.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/product_details_quick_add.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/lookup_query.dart';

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
  });

  final LookupFieldSpec spec;
  final LookupPickerCubit cubit;
  final List<int> value;
  final bool readOnly;
  final bool enabled;
  final Map<int, String> fallbackNames;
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
                  data: {'parentId': item.parentId},
                ),
        ];
        for (final id in value) {
          if (options.any((option) => option.value == id)) continue;
          options.add(
            AppEntityOption<int>(
              value: id,
              label:
                  fallbackNames[id] ?? CommonKeys.noValue.tr(context: context),
            ),
          );
        }
        final loading =
            state.status == LookupPickerStatus.loading ||
            state.status == LookupPickerStatus.loadingMore;
        final quickAdd = spec.quickAddLabelKey == null
            ? null
            : ProductDetailsQuickAdd.quickAdd(
                label: spec.quickAddLabelKey!.tr(context: context),
                kind: spec.kind,
                cubit: cubit,
              );
        return AppEntityPicker<int>(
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
          loadError: state.failure?.messageKey.tr(context: context),
          onRetry: readOnly ? null : cubit.retry,
          hasMore: state.hasMore,
          onLoadMore: cubit.loadMore,
          filters: filters,
          sorts: sorts,
          quickAdd: quickAdd,
          canQuickAdd: quickAdd != null,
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
