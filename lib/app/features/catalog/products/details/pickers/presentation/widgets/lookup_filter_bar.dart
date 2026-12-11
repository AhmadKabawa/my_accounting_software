import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/presentation/localization/pickers_keys.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

/// Real lookup filters only: active rows and an optional category parent.
/// Parent options are remotely searched by the owner, never filtered locally.
@Deprecated('Use LookupPickerField filters from LookupFieldSpec.')
class LookupFilterBar extends StatelessWidget {
  const LookupFilterBar({
    super.key,
    required this.activeOnly,
    required this.onActiveOnlyChanged,
    this.parentOptions = const [],
    this.parent,
    this.onParentChanged,
    this.onParentQueryChanged,
    this.parentLoading = false,
    this.enabled = true,
  });

  final bool activeOnly;
  final ValueChanged<bool> onActiveOnlyChanged;
  final List<CatalogLookup> parentOptions;
  final CatalogLookup? parent;
  final ValueChanged<CatalogLookup?>? onParentChanged;
  final ValueChanged<String>? onParentQueryChanged;
  final bool parentLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: context.ui.spacing.sm,
    runSpacing: context.ui.spacing.sm,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppChipSelect<bool>(
        options: [
          AppChipOption<bool>(
            value: true,
            label: PickersKeys.activeOnly.tr(context: context),
          ),
        ],
        selected: activeOnly ? {true} : const {},
        onChanged: (selected) => onActiveOnlyChanged(selected.contains(true)),
        multiple: false,
        enabled: enabled,
      ),
      if (onParentChanged != null)
        SizedBox(
          width: context.ui.size.width(AppComponentSize.filterControlWidth),
          child: SearchableDropdown<CatalogLookup>(
            options: parentOptions,
            labelKey: PickersKeys.parentCategory,
            optionLabel: (item) => item.name,
            value: parent,
            onChanged: onParentChanged!,
            onQueryChanged: onParentQueryChanged,
            filterLocally: false,
            loading: parentLoading,
            emptyKey: PickersKeys.noOptions,
            enabled: enabled,
            clearable: true,
          ),
        ),
    ],
  );
}

// LEGACY: لا تستخدمه في كود جديد. المرجع: docs/ui/selection-components.md
