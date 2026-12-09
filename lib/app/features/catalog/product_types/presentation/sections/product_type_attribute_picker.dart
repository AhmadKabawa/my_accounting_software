import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/dialogs/attribute_editor_launcher.dart';
import 'package:accounting_software/app/features/catalog/attributes/presentation/localization/attributes_keys.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_link_option.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_state.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';

/// Entity picker for attributes available to link to a product type.
///
/// The Attributes feature owns creation and persistence. This adapter only
/// resolves the saved ID back into the latest picker option.
class ProductTypeAttributePicker extends StatelessWidget {
  const ProductTypeAttributePicker({
    super.key,
    required this.options,
    required this.cubit,
    required this.enabled,
    required this.onSelected,
  });

  final List<ProductTypeLinkOption> options;
  final ProductTypeDetailsCubit cubit;
  final bool enabled;
  final ValueChanged<int> onSelected;

  String _dataTypeLabel(BuildContext context, String type) {
    final key = switch (type) {
      'text' => AttributesKeys.text,
      'number' => AttributesKeys.number,
      'boolean' => AttributesKeys.boolean,
      'date' => AttributesKeys.date,
      'json' => AttributesKeys.json,
      'option' => AttributesKeys.option,
      _ => null,
    };
    return key?.tr(context: context) ?? type;
  }

  @override
  Widget build(BuildContext context) {
    final dataTypes = options
        .map((item) => item.detail)
        .whereType<String>()
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return CatalogEntityPickerField<int>(
      options: [
        for (final item in options)
          AppEntityOption<int>(
            value: item.id,
            label: item.name,
            code: item.code,
            subtitle: item.detail == null
                ? null
                : _dataTypeLabel(context, item.detail!),
            isActive: item.isActive,
            data: item,
          ),
      ],
      label: ProductTypesKeys.addAttribute.tr(context: context),
      selected: const [],
      clearable: false,
      enabled: enabled,
      filters: [
        if (dataTypes.isNotEmpty)
          AppEntityFilter<int>(
            id: 'data_type',
            label: ProductTypesKeys.dataType.tr(context: context),
            values: [
              for (final type in dataTypes)
                AppEntityFilterValue<int>(
                  id: type,
                  label: _dataTypeLabel(context, type),
                  matches: (option) =>
                      (option.data as ProductTypeLinkOption?)?.detail == type,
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
        AppEntitySort<int>(
          id: 'data_type',
          label: ProductTypesKeys.dataType.tr(context: context),
          compare: (a, b) => (a.subtitle ?? '').compareTo(b.subtitle ?? ''),
        ),
      ],
      quickAdd: AppEntityQuickAdd<int>(
        label: ProductTypesKeys.quickAddAttribute.tr(context: context),
        onAdd: (pickerContext, name) async {
          final id = await showAttributeQuickCreate(
            pickerContext,
            initialName: name,
          );
          if (id == null) return null;

          await cubit.loadOptions(
            ProductTypeDetailsSection.attributes,
            force: true,
            showLoading: false,
          );
          final latest = cubit.state;
          if (latest is! ProductTypeDetailsLoaded) return null;
          for (final item in latest.attributeOptions) {
            if (item.id == id) {
              return AppEntityOption<int>(
                value: item.id,
                label: item.name,
                code: item.code,
                subtitle: item.detail,
                isActive: item.isActive,
                data: item,
              );
            }
          }
          return null;
        },
      ),
      canQuickAdd: true,
      onChanged: (ids) {
        if (ids.isNotEmpty) onSelected(ids.first);
      },
    );
  }
}
