import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import '../cubit/product_type_details/product_type_details_cubit.dart';
import '../cubit/product_type_details/product_type_details_state.dart';

/// Shared AppEntityPicker adapter for existing catalog entities linked to a
/// product type. Creation remains owned by each catalog feature's manage flow.
class ProductTypeLinkOptionPicker extends StatelessWidget {
  const ProductTypeLinkOptionPicker({
    super.key,
    required this.options,
    required this.label,
    required this.enabled,
    this.onSelected,
    this.onSelectedMany,
    this.onSelectionChanged,
    this.selectionMode = AppEntitySelectionMode.single,
    this.selected = const [],
    this.clearable = false,
    this.maxSelected,
    this.buttonTrigger = false,
    this.manageAction,
    this.quickAdd,
    this.detailLabel,
    this.formatDetail,
  }) : assert(
         onSelected != null ||
             onSelectedMany != null ||
             onSelectionChanged != null,
       );

  final List<ProductTypeLinkOption> options;
  final AppKey label;
  final bool enabled;
  final ValueChanged<int>? onSelected;
  final ValueChanged<List<int>>? onSelectedMany;
  final ValueChanged<List<int>>? onSelectionChanged;
  final AppEntitySelectionMode selectionMode;
  final List<int> selected;
  final bool clearable;
  final int? maxSelected;
  final bool buttonTrigger;
  final ({AppKey label, VoidCallback onPressed})? manageAction;
  final AppEntityQuickAdd<int>? quickAdd;
  final AppKey? detailLabel;
  final String Function(String)? formatDetail;

  @override
  Widget build(BuildContext context) {
    final details = options
        .map((item) => item.detail)
        .whereType<String>()
        .toSet();
    return CatalogEntityPickerField<int>(
      options: [
        for (final item in options)
          productTypeEntityOption(item, formatDetail: formatDetail),
      ],
      label: label.tr(context: context),
      triggerLabelKey: buttonTrigger ? ProductTypesKeys.addLink : null,
      manageAction: manageAction,
      quickAdd: quickAdd,
      selected: selected,
      clearable: clearable,
      selectionMode: selectionMode,
      maxSelected: maxSelected,
      enabled: enabled,
      filters: [
        if (detailLabel case final key? when details.isNotEmpty)
          AppEntityFilter<int>(
            id: 'detail',
            label: key.tr(context: context),
            values: [
              for (final detail in details)
                AppEntityFilterValue<int>(
                  id: detail,
                  label: formatDetail?.call(detail) ?? detail,
                  matches: (option) =>
                      (option.data as ProductTypeLinkOption?)?.detail == detail,
                ),
            ],
          ),
      ],
      sorts: [
        AppEntitySort<int>(
          id: 'name',
          label: ProductTypesKeys.sortByName.tr(context: context),
          compare: (a, b) => a.label.compareTo(b.label),
        ),
        AppEntitySort<int>(
          id: 'code',
          label: ProductTypesKeys.codeLabel.tr(context: context),
          compare: (a, b) => (a.code ?? '').compareTo(b.code ?? ''),
        ),
      ],
      onChanged: (ids) {
        onSelectionChanged?.call(ids);
        if (selectionMode == AppEntitySelectionMode.multi) {
          onSelectedMany?.call(ids);
        } else if (ids.isNotEmpty) {
          onSelected?.call(ids.first);
        }
      },
    );
  }
}

AppEntityOption<int> productTypeEntityOption(
  ProductTypeLinkOption item, {
  String Function(String)? formatDetail,
}) => AppEntityOption(
  value: item.id,
  label: item.name,
  code: item.code,
  subtitle: item.detail == null
      ? null
      : formatDetail?.call(item.detail!) ?? item.detail,
  isActive: item.isActive,
  data: item,
);

AppEntityQuickAdd<int> productTypeLinkQuickAdd({
  required String label,
  required ProductTypeDetailsCubit cubit,
  required ProductTypeDetailsSection section,
  required Future<int?> Function(BuildContext, String) create,
  String Function(String)? formatDetail,
}) => AppEntityQuickAdd(
  label: label,
  onAdd: (context, name) async {
    final id = await create(context, name);
    if (id == null || cubit.isClosed) return null;
    await cubit.loadOptions(section, force: true, showLoading: false);
    final state = cubit.state;
    if (state is! ProductTypeDetailsLoaded) return null;
    final options = switch (section) {
      ProductTypeDetailsSection.sizeGroups => state.sizeGroupOptions,
      ProductTypeDetailsSection.attributes => state.attributeOptions,
      ProductTypeDetailsSection.optionSets => state.optionSetOptions,
      ProductTypeDetailsSection.careInstructions =>
        state.careInstructionOptions,
    };
    final item = options
        .where((option) => option.id == id && option.isActive)
        .firstOrNull;
    return item == null
        ? null
        : productTypeEntityOption(item, formatDetail: formatDetail);
  },
);
