import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/widgets/catalog_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';

class ProductDetailsEntityPickerFactoryImpl
    implements ProductDetailsEntityPickerFactory {
  const ProductDetailsEntityPickerFactoryImpl();

  @override
  Widget buildSingleSelection({
    required BuildContext context,
    required List<ProductDetailsEntityPickerOption> options,
    required int? selectedId,
    required String label,
    required ValueChanged<int?> onChanged,
  }) => CatalogEntityPickerField<int>(
    options: [
      for (final option in options)
        AppEntityOption<int>(
          value: option.id,
          label: option.label,
          subtitle: option.subtitle,
        ),
    ],
    selected: selectedId == null ? const [] : [selectedId],
    label: label,
    clearable: false,
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}
