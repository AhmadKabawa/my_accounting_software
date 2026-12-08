import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_single_picker_field.dart';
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

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<LookupPickerCubit, LookupPickerState>(
        bloc: cubit,
        builder: (context, state) {
          final options = buildCategoryPathOptions(
            options: state.items,
            knownCategories: knownCategories,
            knownNames: selectedNames,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LookupPickerField(
                spec: LookupFieldSpecs.category,
                cubit: cubit,
                value: selectedIds.toList(growable: false),
                readOnly: readOnly,
                enabled: !readOnly,
                fallbackNames: selectedNames,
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
              LookupSinglePickerField(
                spec: LookupFieldSpecs.category.copyWith(
                  clearable: false,
                  quickAddLabelKey: null,
                  clearQuickAddLabelKey: true,
                ),
                cubit: cubit,
                selectedId: primaryCategoryId,
                selectedName: primaryCategoryId == null
                    ? null
                    : selectedNames[primaryCategoryId],
                readOnly: readOnly,
                enabled: selectedIds.isNotEmpty,
                onChanged: (value) => onPrimaryChanged(value?.id),
              ),
            ],
          );
        },
      );
}
