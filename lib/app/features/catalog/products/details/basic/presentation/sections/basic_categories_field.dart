import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/localization/basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/local_lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/sections/basic_categories_lookup_helpers.dart';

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
    this.quickAdd,
  });

  final LookupPickerCubit cubit;
  final Set<int> selectedIds;
  final Map<int, String> selectedNames;
  final List<CatalogLookup> knownCategories;
  final int? primaryCategoryId;
  final bool readOnly;
  final void Function(Set<int> ids, Map<int, String> names) onChanged;
  final ValueChanged<int?> onPrimaryChanged;
  final AppEntityQuickAdd<int>? quickAdd;

  List<CatalogLookup> _categoryPathOptions({
    required List<CatalogLookup> options,
    required List<CatalogLookup> knownCategories,
    required Map<int, String> knownNames,
  }) {
    final byId = <int, CatalogLookup>{
      for (final item in knownCategories) item.id: item,
      for (final item in options) item.id: item,
      for (final entry in knownNames.entries)
        if (!knownCategories.any((item) => item.id == entry.key) &&
            !options.any((item) => item.id == entry.key))
          entry.key: CatalogLookup(id: entry.key, name: entry.value),
    };
    String pathFor(CatalogLookup item) {
      final names = <String>[item.name];
      final visited = <int>{item.id};
      var parentId = item.parentId;
      while (parentId != null && visited.add(parentId)) {
        final parent = byId[parentId];
        if (parent == null) break;
        names.insert(0, parent.name);
        parentId = parent.parentId;
      }
      return names.join(' › ');
    }

    return [
      for (final item in byId.values)
        CatalogLookup(
          id: item.id,
          name: pathFor(item),
          code: item.code,
          parentId: item.parentId,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, state) {
          final options = _categoryPathOptions(
            options: state.items,
            knownCategories: knownCategories,
            knownNames: selectedNames,
          );
          final selectedOptions = options
              .where((item) => selectedIds.contains(item.id))
              .toList(growable: false);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LookupPickerField(
                key: const ValueKey<String>('basic-categories-picker'),
                spec: LookupFieldSpecs.category.copyWith(
                  optionBuilder: (item) {
                    final matches = options.where(
                      (candidate) => candidate.id == item.id,
                    );
                    final path = matches.isEmpty ? null : matches.first;
                    return AppEntityOption<int>(
                      value: item.id,
                      label: path?.name ?? item.name,
                      code: item.code,
                      data: {'parentId': item.parentId},
                    );
                  },
                ),
                cubit: cubit,
                value: selectedIds.toList(growable: false),
                readOnly: readOnly,
                enabled: !readOnly,
                fallbackNames: <int, String>{
                  ...selectedNames,
                  for (final item in options) item.id: item.name,
                },
                fallbackItems: {
                  for (final item in knownCategories) item.id: item,
                },
                quickAdd: quickAdd,
                onChanged: (values) {
                  final ids = values.toSet();
                  onChanged(
                    ids,
                    buildCategoryNames(
                      ids: ids,
                      currentItems: cubit.state.items,
                      pathOptions: options,
                      selectedNames: selectedNames,
                    ),
                  );
                },
              ),
              SizedBox(height: context.ui.spacing.sm),
              LocalLookupPickerField(
                spec: LookupFieldSpecs.category.copyWith(
                  labelKey: ProductBasicKeys.primaryCategoryLabel,
                  selectionMode: LookupFieldSelectionMode.single,
                  clearable: false,
                  quickAddLabelKey: null,
                  clearQuickAddLabelKey: true,
                ),
                items: selectedOptions,
                value: primaryCategoryId == null ? const <int>[] : [primaryCategoryId!],
                fallbackNames: {
                  for (final item in selectedOptions) item.id: item.name,
                },
                fallbackItems: {
                  for (final item in selectedOptions) item.id: item,
                },
                readOnly: readOnly,
                enabled: selectedIds.isNotEmpty && !readOnly,
                onChanged: (ids) =>
                    onPrimaryChanged(ids.isEmpty ? null : ids.first),
              ),
              if (selectedIds.isNotEmpty && primaryCategoryId == null)
                InlineBanner(
                  messageKey: ProductBasicKeys.primaryCategoryRequired,
                  variant: InlineBannerVariant.error,
                ),
            ],
          );
        },
      );
}
