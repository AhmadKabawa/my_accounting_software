import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_lookup_picker/app_lookup_picker.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

@Deprecated('Use LookupPickerField or LookupSinglePickerField.')
class LookupSinglePicker extends StatelessWidget {
  const LookupSinglePicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.onQueryChanged,
    this.loading = false,
    this.enabled = true,
    this.errorKey,
    this.onAddNew,
  });

  final List<CatalogLookup> options;
  final CatalogLookup? value;
  final ValueChanged<CatalogLookup?> onChanged;
  final ValueChanged<String> onQueryChanged;
  final bool loading;
  final bool enabled;
  final AppKey? errorKey;
  final WidgetBuilder? onAddNew;

  @override
  Widget build(BuildContext context) => AppLookupPicker<CatalogLookup>(
    options: options,
    labelKey: PickersKeys.search,
    optionLabel: (item) => item.name,
    optionSubtitle: (item) => item.code,
    mode: AppLookupSelectionMode.single,
    value: value,
    onChanged: onChanged,
    onQueryChanged: onQueryChanged,
    filterLocally: false,
    loading: loading,
    errorKey: errorKey,
    onAddNew: onAddNew,
    enabled: enabled,
  );
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
