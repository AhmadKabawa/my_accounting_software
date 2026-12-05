import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class BasicCategoriesField extends StatelessWidget {
  const BasicCategoriesField({
    super.key,
    required this.cubit,
    required this.selectedIds,
    required this.selectedNames,
    required this.primaryCategoryId,
    required this.readOnly,
    required this.onChanged,
    required this.onPrimaryChanged,
  });

  final BasicLookupCubit cubit;
  final Set<int> selectedIds;
  final Map<int, String> selectedNames;
  final int? primaryCategoryId;
  final bool readOnly;
  final void Function(Set<int> ids, Map<int, String> names) onChanged;
  final ValueChanged<int?> onPrimaryChanged;

  List<CatalogLookup> _pathOptions(
    List<CatalogLookup> options,
    Map<int, String> knownNames,
  ) {
    final byId = <int, CatalogLookup>{
      for (final item in options) item.id: item,
      for (final entry in knownNames.entries)
        if (!options.any((item) => item.id == entry.key))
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
  Widget build(BuildContext context) =>
      BlocBuilder<BasicLookupCubit, BasicLookupState>(
        bloc: cubit,
        builder: (context, state) {
          final options = _pathOptions(state.items, selectedNames);
          final selectedPrimary = options.where(
            (item) => item.id == primaryCategoryId,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.failure != null)
                // The parent block owns the full-width error banner.
                const SizedBox.shrink(),
              AppEntityPicker<int>(
                options: [
                  for (final item in options)
                    AppEntityOption<int>(
                      value: item.id,
                      label: item.name,
                      code: item.code,
                      subtitle: item.parentId == null
                          ? ProductBasicKeys.categoryTopLevel.tr(
                              context: context,
                            )
                          : ProductBasicKeys.categorySubcategory.tr(
                              context: context,
                            ),
                    ),
                ],
                selectionMode: AppEntitySelectionMode.multi,
                selected: selectedIds.toList(growable: false),
                hint: ProductBasicKeys.categoriesChooseHint.tr(
                  context: context,
                ),
                readOnly: readOnly,
                clearable: true,
                isLoading: state.status == BasicLookupStatus.loading,
                loadError: state.failure?.messageKey.tr(context: context),
                onRetry: readOnly ? null : cubit.load,
                onSearchChanged: readOnly ? null : cubit.search,
                filters: [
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
                            option.subtitle ==
                            ProductBasicKeys.categoryTopLevel.tr(
                              context: context,
                            ),
                      ),
                      AppEntityFilterValue<int>(
                        id: 'subcategory',
                        label: ProductBasicKeys.categorySubcategory.tr(
                          context: context,
                        ),
                        matches: (option) =>
                            option.subtitle ==
                            ProductBasicKeys.categorySubcategory.tr(
                              context: context,
                            ),
                      ),
                    ],
                  ),
                ],
                sorts: [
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
                    id: 'category_path',
                    label: ProductBasicKeys.categorySortPath.tr(
                      context: context,
                    ),
                    compare: (a, b) =>
                        a.label.toLowerCase().compareTo(b.label.toLowerCase()),
                  ),
                ],
                onChanged: (values) {
                  final ids = values.toSet();
                  onChanged(ids, _namesFor(ids, cubit.state.items, options));
                },
              ),
              SizedBox(height: context.ui.spacing.sm),
              SearchableDropdown<CatalogLookup>(
                options: options,
                labelKey: ProductBasicKeys.primaryCategoryLabel,
                optionLabel: (item) => item.name,
                value: selectedPrimary.isEmpty ? null : selectedPrimary.first,
                onChanged: (item) => onPrimaryChanged(item?.id),
                onQueryChanged: cubit.search,
                filterLocally: false,
                loading: state.status == BasicLookupStatus.loading,
                emptyKey: CatalogUiKeys.noOptions,
                enabled: !readOnly && selectedIds.isNotEmpty,
                clearable: false,
              ),
            ],
          );
        },
      );
}
