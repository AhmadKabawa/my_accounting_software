import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/keys/work_panel_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';

/// Price-list selector shared by quick edit and the product page.
class ProductPriceListField extends StatelessWidget {
  const ProductPriceListField({
    super.key,
    required this.options,
    required this.selectedId,
    required this.onChanged,
    this.enabled = true,
    this.readOnly = false,
  });

  final List<AppEntityOption<int>> options;
  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final bool enabled;
  final bool readOnly;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>.fromSource(
    source: EntityPickerSource<int>(options: options),
    selected: [?selectedId],
    label: WorkPanelKeys.priceList.tr(context: context),
    enabled: enabled,
    readOnly: readOnly,
    onChanged: (ids) => onChanged(ids.firstOrNull),
  );
}

/// Price currency. Callers preselect the list currency; the user may change it.
/// Clearing the field reports null, meaning "back to the list currency".
class ProductPriceCurrencyField extends StatelessWidget {
  const ProductPriceCurrencyField({
    super.key,
    required this.currencies,
    required this.selectedId,
    required this.onChanged,
    this.enabled = true,
    this.readOnly = false,
  });

  final List<({int id, String code})> currencies;
  final int? selectedId;
  final ValueChanged<int?> onChanged;
  final bool enabled;
  final bool readOnly;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>.fromSource(
    source: EntityPickerSource<int>(
      options: [
        for (final item in currencies)
          AppEntityOption(value: item.id, label: item.code),
      ],
    ),
    selected: [?selectedId],
    label: WorkPanelKeys.currency.tr(context: context),
    enabled: enabled,
    readOnly: readOnly,
    onChanged: (ids) => onChanged(ids.firstOrNull),
  );
}
