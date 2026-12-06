import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicCategoriesField extends StatelessWidget {
  const BasicCategoriesField({
    super.key,
    required this.cubit,
    required this.selectedIds,
    required this.selectedNames,
    required this.knownCategories,
    required this.primaryCategoryId,
    required this.readOnly,
    required this.onChanged,
    required this.onPrimaryChanged,
  });

  final LookupPickerCubit cubit;
  final Set<int> selectedIds;
  final Map<int, String> selectedNames;
  final List<CatalogLookup> knownCategories;
  final int? primaryCategoryId;
  final bool readOnly;
  final void Function(Set<int> ids, Map<int, String> names) onChanged;
  final ValueChanged<int?> onPrimaryChanged;

  List<CatalogLookup> _pathOptions(
    List<CatalogLookup> options,
    Map<int, String> knownNames,
  ) {
    final byId = <int, CatalogLookup>{
      for (final item in knownCategories) item.id: item,
      for (final item in options) item.id: item,
      for (final entry in knownNames.entries)
        if (!knownCategories.any((item) => item.id == entry.key) &&
            !options.any((item) => item.id == entry.key))
          entry.key: CatalogLookup(id: entry.key, name: entry.value),
    };
    return [
      for (final item in byId.values)
        CatalogLookup(
          id: item.id,
          name: byId[item.parentId]?.name == null
              ? item.name
              : '${byId[item.parentId]!.name} › ${item.name}',
          code: item.code,
          parentId: item.parentId,
        ),
    ];
  }

  Map<int, String> _namesFor(
    Set<int> ids,
    List<CatalogLookup> currentItems,
    List<CatalogLookup> pathOptions,
  ) {
    final names = <int, String>{};
    for (final id in ids) {
      CatalogLookup? item;
      for (final candidate in currentItems) {
        if (candidate.id == id) {
          item = candidate;
          break;
        }
      }
      if (item != null) {
        names[id] = item.name;
        continue;
      }
      final knownName = selectedNames[id];
      if (knownName != null) {
        names[id] = knownName;
        continue;
      }
      for (final candidate in pathOptions) {
        if (candidate.id == id) {
          names[id] = candidate.name.split(' › ').last;
          break;
        }
      }
    }
    return names;
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<LookupPickerCubit, LookupPickerState>(
    bloc: cubit,
    builder: (context, state) {
      final options = _pathOptions(state.items, selectedNames);
      final selectedOptions = options
          .where((item) => selectedIds.contains(item.id))
          .toList(growable: false);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppEntityPicker<int>(
            options: [
              for (final item in options)
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: item.code,
                  subtitle: item.parentId == null
                      ? ProductBasicKeys.categoryTopLevel.tr(context: context)
                      : ProductBasicKeys.categorySubcategory.tr(
                          context: context,
                        ),
                ),
            ],
            selectionMode: AppEntitySelectionMode.multi,
            selected: selectedIds.toList(growable: false),
            hint: ProductBasicKeys.categoriesChooseHint.tr(context: context),
            readOnly: readOnly,
            clearable: true,
            isLoading:
                state.status == LookupPickerStatus.loading ||
                state.status == LookupPickerStatus.loadingMore,
            loadError: state.failure?.messageKey.tr(context: context),
            onRetry: readOnly ? null : cubit.retry,
            hasMore: state.hasMore,
            onLoadMore: cubit.loadMore,
            onSearchChanged: readOnly ? null : cubit.searchImmediately,
            filters: state.hasMore
                ? null
                : [
                    AppEntityFilter<int>(
                      id: 'category_code',
                      label: ProductBasicKeys.lookupCodeFilter.tr(
                        context: context,
                      ),
                      values: [
                        AppEntityFilterValue<int>(
                          id: 'with_code',
                          label: ProductBasicKeys.lookupHasCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty ?? false,
                        ),
                        AppEntityFilterValue<int>(
                          id: 'without_code',
                          label: ProductBasicKeys.lookupWithoutCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty != true,
                        ),
                      ],
                    ),
                    AppEntityFilter<int>(
                      id: 'category_level',
                      label: ProductBasicKeys.categoryHierarchyFilter.tr(
                        context: context,
                      ),
                      values: [
                        AppEntityFilterValue<int>(
                          id: 'top_level',
                          label: ProductBasicKeys.categoryTopLevel.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              options
                                  .firstWhere((item) => item.id == option.value)
                                  .parentId ==
                              null,
                        ),
                        AppEntityFilterValue<int>(
                          id: 'subcategory',
                          label: ProductBasicKeys.categorySubcategory.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              options
                                  .firstWhere((item) => item.id == option.value)
                                  .parentId !=
                              null,
                        ),
                      ],
                    ),
                  ],
            sorts: state.hasMore
                ? null
                : [
                    AppEntitySort<int>(
                      id: 'category_name',
                      label: ProductBasicKeys.categorySortName.tr(
                        context: context,
                      ),
                      compare: (a, b) => a.label
                          .split(' › ')
                          .last
                          .toLowerCase()
                          .compareTo(b.label.split(' › ').last.toLowerCase()),
                    ),
                    AppEntitySort<int>(
                      id: 'category_code',
                      label: ProductBasicKeys.lookupSortCode.tr(
                        context: context,
                      ),
                      compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
                        (b.code ?? '').toLowerCase(),
                      ),
                    ),
                    AppEntitySort<int>(
                      id: 'category_path',
                      label: ProductBasicKeys.categorySortPath.tr(
                        context: context,
                      ),
                      compare: (a, b) => a.label.toLowerCase().compareTo(
                        b.label.toLowerCase(),
                      ),
                    ),
                  ],
            onChanged: (values) {
              final ids = values.toSet();
              onChanged(ids, _namesFor(ids, cubit.state.items, options));
            },
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppEntityPicker<int>(
            options: [
              for (final item in selectedOptions)
                AppEntityOption<int>(
                  value: item.id,
                  label: item.name,
                  code: item.code,
                ),
            ],
            selectionMode: AppEntitySelectionMode.single,
            selected: primaryCategoryId == null
                ? const []
                : [primaryCategoryId!],
            label: ProductBasicKeys.primaryCategoryLabel.tr(context: context),
            enabled: !readOnly && selectedIds.isNotEmpty,
            clearable: false,
            onChanged: (values) =>
                onPrimaryChanged(values.isEmpty ? null : values.first),
          ),
        ],
      );
    },
  );
}
