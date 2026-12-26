import 'package:flutter/widgets.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';

/// A feature-owned snapshot of the canonical lookup and its query callbacks.
///
/// Rebuild when the owning Cubit emits; Core owns only selection and overlay.
/// Scope and authorize the underlying query in the owning use case, not here.
class EntityPickerSource<T> {
  const EntityPickerSource({
    required this.options,
    this.canRead = true,
    this.canQuickAdd = true,
    this.branchFilter,
    this.statusFilter,
    this.currencyFilter,
    this.filters,
    this.sorts,
    this.initialLocalSortId,
    this.onSearchChanged,
    this.onQueryChanged,
    this.isLoading = false,
    this.loadError,
    this.onRetry,
    this.hasMore = false,
    this.onLoadMore,
    this.quickAdd,
    this.unknownItemLabel,
    this.inactiveItemLabelKey,
  });

  /// Each option carries its stable ID, display/search fields and active state.
  final List<AppEntityOption<T>> options;
  final bool canRead;
  final bool canQuickAdd;
  final AppEntityFilter<T>? branchFilter;
  final AppEntityFilter<T>? statusFilter;
  final AppEntityFilter<T>? currencyFilter;
  final List<AppEntityFilter<T>>? filters;
  final List<AppEntitySort<T>>? sorts;
  final String? initialLocalSortId;
  final ValueChanged<String>? onSearchChanged;
  final AppEntityQueryChanged? onQueryChanged;
  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final bool hasMore;
  final VoidCallback? onLoadMore;
  final AppEntityQuickAdd<T>? quickAdd;
  final String? unknownItemLabel;
  final AppKey? inactiveItemLabelKey;

  /// Named filters use the same IDs/query contract as additional filters.
  /// A named filter wins if the source also supplies that ID generically.
  List<AppEntityFilter<T>>? get resolvedFilters {
    if (branchFilter == null &&
        statusFilter == null &&
        currencyFilter == null) {
      return filters;
    }
    return <String, AppEntityFilter<T>>{
      for (final filter in filters ?? <AppEntityFilter<T>>[]) filter.id: filter,
      if (branchFilter != null) branchFilter!.id: branchFilter!,
      if (statusFilter != null) statusFilter!.id: statusFilter!,
      if (currencyFilter != null) currencyFilter!.id: currencyFilter!,
    }.values.toList(growable: false);
  }
}
