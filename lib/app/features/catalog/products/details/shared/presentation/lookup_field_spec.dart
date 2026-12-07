import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

enum LookupFieldSelectionMode { single, multi }

class LookupFieldSpec {
  const LookupFieldSpec({
    required this.kind,
    required this.labelKey,
    this.quickAddLabelKey,
    this.selectionMode = LookupFieldSelectionMode.single,
    this.maxSelected,
    this.clearable = true,
    this.filters = const <AppEntityFilter<int>>[],
    this.sorts = const <AppEntitySort<int>>[],
    this.optionBuilder,
    this.showFilters = true,
    this.showSort = true,
    this.showCode = true,
  });

  final CatalogLookupKind kind;
  final AppKey labelKey;
  final AppKey? quickAddLabelKey;
  final LookupFieldSelectionMode selectionMode;
  final int? maxSelected;
  final bool clearable;
  final List<AppEntityFilter<int>> filters;
  final List<AppEntitySort<int>> sorts;
  final AppEntityOption<int> Function(CatalogLookup item)? optionBuilder;
  final bool showFilters;
  final bool showSort;
  final bool showCode;
}
