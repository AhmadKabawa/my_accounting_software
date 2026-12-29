import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_field_constraint.dart';

import 'entity_picker_source.dart';

export 'entity_picker_source.dart';
export 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart'
    show
        AppEntityOption,
        AppEntityOptionContentBuilder,
        AppEntitySelectionMode,
        AppEntityQuickAdd,
        AppEntityFilter,
        AppEntityFilterValue,
        AppEntitySort,
        AppEntitySortDirection,
        AppEntityQueryChanged;

/// Core façade for features that consume the shared entity picker without
/// depending on the catalog feature's template boundary.
class CoreEntityPickerField<T> extends StatelessWidget
    implements FormWidthAware {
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
    this.showSelectAll = false,
    this.maxSelected,
    this.filters,
    this.sorts,
    this.initialLocalSortId,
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
    this.optionContentBuilder,
    this.fieldWidth,
    this.singleLine = false,
    this.triggerLabelKey,
    this.manageAction,
  });

  /// Use the canonical source rather than distributing its query and policy
  /// arguments across consumers. The original constructor remains supported.
  factory CoreEntityPickerField.fromSource({
    Key? key,
    required EntityPickerSource<T> source,
    required ValueChanged<List<T>> onChanged,
    AppEntitySelectionMode selectionMode = AppEntitySelectionMode.single,
    List<T>? selected,
    List<T>? defaultValues,
    String? label,
    String? hint,
    String? helperText,
    String? errorText,
    bool isRequired = false,
    bool enabled = true,
    bool readOnly = false,
    bool clearable = true,
    bool showSelectAll = false,
    int? maxSelected,
    AppEntityOptionContentBuilder<T>? optionContentBuilder,
    AppFieldWidth? fieldWidth,
    bool singleLine = false,
    AppKey? triggerLabelKey,
    ({AppKey label, VoidCallback onPressed})? manageAction,
  }) => CoreEntityPickerField<T>(
    key: key,
    options: source.canRead ? source.options : <AppEntityOption<T>>[],
    onChanged: source.canRead ? onChanged : (_) {},
    selectionMode: selectionMode,
    selected: source.canRead ? selected : null,
    defaultValues: source.canRead ? defaultValues : null,
    label: label,
    hint: hint,
    helperText: helperText,
    errorText: errorText,
    isRequired: isRequired,
    enabled: enabled && source.canRead,
    readOnly: readOnly,
    clearable: clearable,
    showSelectAll: showSelectAll,
    maxSelected: maxSelected,
    filters: source.canRead ? source.resolvedFilters : null,
    sorts: source.canRead ? source.sorts : null,
    initialLocalSortId: source.canRead ? source.initialLocalSortId : null,
    quickAdd: source.canRead ? source.quickAdd : null,
    canQuickAdd: source.canRead && source.canQuickAdd,
    isLoading: source.canRead && source.isLoading,
    loadError: source.canRead ? source.loadError : null,
    onRetry: source.canRead ? source.onRetry : null,
    hasMore: source.canRead && source.hasMore,
    onLoadMore: source.canRead ? source.onLoadMore : null,
    onSearchChanged: source.canRead ? source.onSearchChanged : null,
    onQueryChanged: source.canRead ? source.onQueryChanged : null,
    unknownItemLabel: source.unknownItemLabel,
    inactiveItemLabelKey: source.inactiveItemLabelKey,
    optionContentBuilder: source.canRead ? optionContentBuilder : null,
    fieldWidth: fieldWidth,
    singleLine: singleLine,
    triggerLabelKey: triggerLabelKey,
    manageAction: source.canRead ? manageAction : null,
  );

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
  final bool showSelectAll;
  final List<AppEntityFilter<T>>? filters;
  final List<AppEntitySort<T>>? sorts;
  final String? initialLocalSortId;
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
  final bool singleLine;
  final AppKey? triggerLabelKey;
  final ({AppKey label, VoidCallback onPressed})? manageAction;
  final AppEntityOptionContentBuilder<T>? optionContentBuilder;

  @override
  final AppFieldWidth? fieldWidth;

  // Normalize legacy callers into the same source contract. This preserves
  // every existing callback and does not infer read denial from enabled.
  EntityPickerSource<T> get _sourceSnapshot => EntityPickerSource<T>(
    options: options,
    filters: filters,
    sorts: sorts,
    initialLocalSortId: initialLocalSortId,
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

  @override
  Widget build(BuildContext context) {
    final source = _sourceSnapshot;
    final field = AppEntityPicker<T>(
      options: source.options,
      optionContentBuilder: optionContentBuilder,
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
      showSelectAll: showSelectAll,
      filters: source.resolvedFilters,
      sorts: source.sorts,
      initialLocalSortId: source.initialLocalSortId,
      quickAdd: source.quickAdd,
      canQuickAdd: source.canQuickAdd,
      isLoading: source.isLoading,
      loadError: source.loadError,
      onRetry: source.onRetry,
      hasMore: source.hasMore,
      onLoadMore: source.onLoadMore,
      onSearchChanged: source.onSearchChanged,
      onQueryChanged: source.onQueryChanged,
      unknownItemLabel: source.unknownItemLabel,
      inactiveItemLabelKey: source.inactiveItemLabelKey,
      singleLine: singleLine,
      triggerLabelKey: triggerLabelKey,
      manageAction: manageAction,
    );
    return FormFieldConstraint.apply(fieldWidth, field);
  }
}
