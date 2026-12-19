import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_dropdown_menu/app_dropdown_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/sort_panel.dart';
export 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/sort_panel.dart'
    show FilterBarSortOption, FilterBarSort, toggleSort, mapFilterBarSorts;
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

export 'filter_bar_style.dart';

part 'filter_bar_layout.part.dart';
part 'filter_bar_sheet.part.dart';

/// A filter chip represents an already-applied filter. Its owner controls
/// query state and data fetching; this widget only presents events and slots.
class FilterBarFilter {
  const FilterBarFilter({
    required this.id,
    required this.label,
    required this.value,
    required this.onRemove,
  });
  final Object id;
  final AppKey label;
  final String value;
  final VoidCallback onRemove;
}

/// One server-sortable field offered by the sort control.

/// The list toolbar: `[leading] [search pill] [sort] [filters] ... [trailing]`
/// in one wrapping row, then the filter row (when opened), then the active
/// filter chips with "clear all".
///
/// * [leading] is the view-mode switcher; [trailing] the page's primary
///   action. Both are slots: this widget knows nothing about them.
/// * Sort: give [sortOptions] and [onSort]; the control only reports
///   `(key, ascending)`; the owner queries the server. It appears only when
///   options exist, so a field the backend cannot sort is never offered.
/// * Filters: [filterControls] (a labelled row below the bar, opened by the
///   Filters button) or [filterPanelBuilder] (the builder owns its own apply
///   button, which is why none is drawn after it). The extra apply button is
///   drawn only for [filterControls] inside the phone sheet.
/// * [resultCount] is optional; it is shown as text, never as a chart.
/// * Give the chip that stands for the search text the id [searchFilterId]:
///   removing it (or "clear all") also empties the field.
/// * On phones: search first, then sort and filters, each in a bottom sheet.
class FilterBar extends StatefulWidget {
  /// Retained for source compatibility. Debouncing belongs to the query owner.
  static const defaultSearchDebounce = Duration.zero;

  /// Id of the [FilterBarFilter] that stands for the search text.
  static const searchFilterId = 'search';

  const FilterBar({
    super.key,
    required this.onSearchChanged,
    required this.activeFilters,
    required this.onClearAll,
    this.searchController,
    this.searchHintKey = CatalogUiKeys.search,
    this.showSearch = true,
    this.filterPanelBuilder,
    this.filterControls = const [],
    this.onApply,
    this.debounce = defaultSearchDebounce,
    this.leading,
    this.trailing,
    this.sortOptions = const [],
    this.sortKey,
    this.sortAscending = true,
    this.onSort,
    this.sorts = const [],
    this.defaultSorts = const [],
    this.onSortsChanged,
    this.maxSorts = 0,
    this.searchSuffix,
    this.searchPanel,
    this.resultCount,
  });

  final ValueChanged<String> onSearchChanged;
  final List<FilterBarFilter> activeFilters;
  final VoidCallback onClearAll;
  final TextEditingController? searchController;
  final AppKey searchHintKey;
  final bool showSearch;
  final Widget Function(BuildContext context, VoidCallback apply)?
  filterPanelBuilder;
  final List<Widget> filterControls;
  final VoidCallback? onApply;

  /// Deprecated compatibility parameter; FilterBar never debounces locally.
  final Duration debounce;

  final Widget? leading;
  final Widget? trailing;
  final List<FilterBarSortOption> sortOptions;
  final String? sortKey;
  final bool sortAscending;
  final void Function(String key, bool ascending)? onSort;

  /// Multi-sort: the active criteria in priority order. When
  /// [onSortsChanged] is set it replaces [sortKey]/[onSort].
  final List<FilterBarSort> sorts;
  final List<FilterBarSort> defaultSorts;
  final ValueChanged<List<FilterBarSort>>? onSortsChanged;
  final int maxSorts;

  /// Placed right after the search field (e.g. a refresh button).
  final Widget? searchSuffix;

  /// An optional input surface below the main search row.
  final Widget? searchPanel;
  final int? resultCount;

  @override
  State<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends State<FilterBar> {
  static const _minimumSearchWidth = AppComponentSize.compactContentMinWidth;
  late final TextEditingController _ownedController;
  late final ValueNotifier<List<FilterBarSort>> _sortsNotifier;
  bool _showEditor = false;

  TextEditingController get _controller =>
      widget.searchController ?? _ownedController;

  @override
  void initState() {
    super.initState();
    _ownedController = TextEditingController();
    _sortsNotifier = ValueNotifier([...widget.sorts]);
  }

  @override
  void didUpdateWidget(covariant FilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.sorts, widget.sorts)) {
      // An open sheet listens to this notifier; notifying during the build
      // phase would mark it dirty mid-build, so publish after the frame.
      final next = [...widget.sorts];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sortsNotifier.value = next;
      });
    }
  }

  @override
  void dispose() {
    _sortsNotifier.dispose();
    _ownedController.dispose();
    super.dispose();
  }

  void _onSortsChanged(List<FilterBarSort> sorts) {
    _sortsNotifier.value = [...sorts];
    widget.onSortsChanged?.call(sorts);
  }

  Widget _multiSortPanel({double? width}) =>
      ValueListenableBuilder<List<FilterBarSort>>(
        valueListenable: _sortsNotifier,
        builder: (context, sorts, _) => SortPanel(
          options: widget.sortOptions,
          sorts: sorts,
          defaultSorts: widget.defaultSorts,
          maxSorts: widget.maxSorts,
          width: width,
          onChanged: _onSortsChanged,
        ),
      );

  void _submitSearch() => widget.onSearchChanged(_controller.text);

  void _clearSearch() {
    _controller.clear();
    widget.onSearchChanged('');
  }

  void _clearAll() {
    _controller.clear();
    widget.onClearAll();
  }

  void _removeFilter(FilterBarFilter filter) {
    if (filter.id == FilterBar.searchFilterId) _controller.clear();
    filter.onRemove();
  }

  bool get _hasFilterEditor =>
      widget.filterPanelBuilder != null || widget.filterControls.isNotEmpty;

  bool get _multiSort => widget.onSortsChanged != null;
  bool get _hasSort =>
      widget.sortOptions.isNotEmpty && (_multiSort || widget.onSort != null);

  void _apply() => widget.onApply?.call();

  void _applyAndClose() {
    _apply();
    setState(() => _showEditor = false);
  }

  Future<void> _openFilters({required bool compact}) async {
    if (!_hasFilterEditor) return;
    if (!compact) {
      setState(() => _showEditor = !_showEditor);
      return;
    }
    final builder = widget.filterPanelBuilder;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => SingleChildScrollView(
        child: Padding(
          padding: sheet.ui.padding.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(CatalogUiKeys.filters, type: AppTextType.titleMedium),
              sheet.ui.spacing.gap(AppSpacing.md),
              if (builder != null)
                // The builder owns its apply button: no second one is drawn.
                builder(sheet, () {
                  _apply();
                  Navigator.of(sheet).pop();
                })
              else ...[
                for (final control in widget.filterControls) ...[
                  control,
                  sheet.ui.spacing.gap(AppSpacing.sm),
                ],
                AppButton(
                  CatalogUiKeys.apply,
                  onPressed: () {
                    _apply();
                    Navigator.of(sheet).pop();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSort() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheet) => _SortSheet(
        options: widget.sortOptions,
        sortKey: widget.sortKey,
        ascending: widget.sortAscending,
        onSort: (key, ascending) {
          widget.onSort!(key, ascending);
          Navigator.of(sheet).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _buildBar(context);
}
