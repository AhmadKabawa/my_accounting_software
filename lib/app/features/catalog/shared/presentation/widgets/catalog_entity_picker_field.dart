export 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart'
    show AppEntityOption, AppEntitySelectionMode, AppEntityQuickAdd;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/cubit/catalog_entity_picker_cubit.dart';

/// Feature-independent composition point for catalog entity selection.
///
/// Features provide already-resolved options and own their data lifecycle,
/// permissions, persistence, and optional quick-create callback.
class CatalogEntityPickerField<T> extends StatelessWidget {
  const CatalogEntityPickerField({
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
    this.singleLine = false,
    this.triggerLabelKey,
    this.manageAction,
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
  final bool showSelectAll;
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

  /// Multi selection shows a one-line summary instead of wrapping chips.
  final bool singleLine;
  final AppKey? triggerLabelKey;
  final ({AppKey label, VoidCallback onPressed})? manageAction;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<T>.fromSource(
    source: EntityPickerSource<T>(
      options: options,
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
    ),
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
    showSelectAll: showSelectAll,
    maxSelected: maxSelected,
    singleLine: singleLine,
    triggerLabelKey: triggerLabelKey,
    manageAction: manageAction,
  );
}

/// Stateful single-selection adapter for bounded options owned by a feature.
///
/// This adapter intentionally fixes [AppEntitySelectionMode.single]; its
/// [selected] value is zero or one item and [onChanged] receives an empty or
/// one-item list. Use [CatalogEntityPickerField] directly when a feature needs
/// multi-selection. The feature supplies an option-set-scoped snapshot; this
/// widget owns only transient selection state and delegates persistence
/// through [onChanged].
class CatalogEntityPickerCubitField<T> extends StatefulWidget {
  const CatalogEntityPickerCubitField({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.label,
    this.enabled = true,
    this.readOnly = false,
    this.clearable = true,
    this.isRequired = false,
  });

  final List<AppEntityOption<T>> options;
  final List<T> selected;
  final ValueChanged<List<T>> onChanged;
  final String? label;
  final bool enabled;
  final bool readOnly;
  final bool clearable;
  final bool isRequired;

  @override
  State<CatalogEntityPickerCubitField<T>> createState() =>
      _CatalogEntityPickerCubitFieldState<T>();
}

class _CatalogEntityPickerCubitFieldState<T>
    extends State<CatalogEntityPickerCubitField<T>> {
  late final CatalogEntityPickerCubit<T> _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = CatalogEntityPickerCubit<T>(
      options: widget.options,
      selected: widget.selected.toSet(),
    );
  }

  bool _sameOptions(
    List<AppEntityOption<T>> left,
    List<AppEntityOption<T>> right,
  ) {
    if (identical(left, right)) return true;
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      final a = left[index];
      final b = right[index];
      if (a.value != b.value ||
          a.label != b.label ||
          a.subtitle != b.subtitle ||
          a.code != b.code ||
          a.isActive != b.isActive ||
          !listEquals(a.keywords, b.keywords)) {
        return false;
      }
    }
    return true;
  }

  @override
  void didUpdateWidget(covariant CatalogEntityPickerCubitField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameOptions(oldWidget.options, widget.options)) {
      _cubit.replaceOptions(widget.options);
    }
    if (!setEquals(oldWidget.selected.toSet(), widget.selected.toSet())) {
      _cubit.setSelected(widget.selected.toSet());
    }
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CatalogEntityPickerCubit<T>, CatalogEntityPickerState<T>>(
        bloc: _cubit,
        builder: (context, state) => CatalogEntityPickerField<T>(
          options: state.options,
          selected: state.selected.toList(growable: false),
          label: widget.label,
          selectionMode: AppEntitySelectionMode.single,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          clearable: widget.clearable,
          isRequired: widget.isRequired,
          onChanged: (values) {
            _cubit.setSelected(values.toSet());
            widget.onChanged(values);
          },
        ),
      );
}
