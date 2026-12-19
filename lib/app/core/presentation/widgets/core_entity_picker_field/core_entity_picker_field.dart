import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';

export 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart'
    show
        AppEntityOption,
        AppEntitySelectionMode,
        AppEntityQuickAdd,
        AppEntityFilter,
        AppEntityFilterValue,
        AppEntitySort,
        AppEntitySortDirection,
        AppEntityQueryChanged;

/// Core façade for features that consume the shared entity picker without
/// depending on the catalog feature's template boundary.
class CoreEntityPickerField<T> extends StatelessWidget implements FormWidthAware {
  const CoreEntityPickerField({
    super.key,
    required this.options,
    required this.onChanged,
    this.selectionMode = AppEntitySelectionMode.single,
    this.selected,
    this.defaultValues,
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.isRequired = false,
    this.enabled = true,
    this.readOnly = false,
    this.clearable = true,
    this.maxSelected,
    this.filters,
    this.sorts,
    this.quickAdd,
    this.canQuickAdd = true,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
    this.hasMore = false,
    this.onLoadMore,
    this.onSearchChanged,
    this.onQueryChanged,
    this.unknownItemLabel,
    this.inactiveItemLabelKey,
    this.fieldWidth,
  });

  final List<AppEntityOption<T>> options;
  final ValueChanged<List<T>> onChanged;
  final AppEntitySelectionMode selectionMode;
  final List<T>? selected;
  final List<T>? defaultValues;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final bool isRequired;
  final bool enabled;
  final bool readOnly;
  final bool clearable;
  final int? maxSelected;
  final List<AppEntityFilter<T>>? filters;
  final List<AppEntitySort<T>>? sorts;
  final AppEntityQuickAdd<T>? quickAdd;
  final bool canQuickAdd;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final bool hasMore;
  final VoidCallback? onLoadMore;
  final ValueChanged<String>? onSearchChanged;
  final AppEntityQueryChanged? onQueryChanged;
  final String? unknownItemLabel;
  final AppKey? inactiveItemLabelKey;

  @override
  final AppFieldWidth? fieldWidth;

  @override
  Widget build(BuildContext context) {
    final field = AppEntityPicker<T>(
      options: options,
      onChanged: onChanged,
      selectionMode: selectionMode,
      selected: selected,
      defaultValues: defaultValues,
      label: label,
      hint: hint,
      helperText: helperText,
      errorText: errorText,
      isRequired: isRequired,
      enabled: enabled,
      readOnly: readOnly,
      clearable: clearable,
      maxSelected: maxSelected,
      filters: filters,
      sorts: sorts,
      quickAdd: quickAdd,
      canQuickAdd: canQuickAdd,
      isLoading: isLoading,
      loadError: loadError,
      onRetry: onRetry,
      hasMore: hasMore,
      onLoadMore: onLoadMore,
      onSearchChanged: onSearchChanged,
      onQueryChanged: onQueryChanged,
      unknownItemLabel: unknownItemLabel,
      inactiveItemLabelKey: inactiveItemLabelKey,
    );
    return FormFieldConstraint.apply(fieldWidth, field);
  }
}
