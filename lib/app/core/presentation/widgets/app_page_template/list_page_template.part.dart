part of 'app_page_templates.dart';

/// T1 list frame: the page header, optional stats, then ONE surface card that
/// holds the toolbar/filters, the data and its footer.
///
/// Preferred slots (all optional except [titleKey] and [dataTable]):
/// | Need | Preferred | Alternative |
/// | Toolbar and filters | [toolbar] ([ListToolbarConfig]) | Legacy: [filterBar], [activeFilters], [viewModeSwitcher] |
/// | Summary cards | [stats] with [ListStatsBar] | Legacy: [actions] |
/// | Create action | [addAction] | Legacy: [primaryAction] |
/// | Header record count | [count] | No legacy alternative; still supported |
///
/// [dataTable] is the data area (normally `AppDataView`), including its
/// footer. Use the preferred slot for all new list screens.
///
/// Error contract (one place): with [state] == [AppPageState.error] and an
/// [errorKey], this template shows the banner and the retry button instead of
/// the data. A failure while stale data is still shown is [refreshErrorKey]:
/// the banner appears above the data and the data stays. Without [errorKey]
/// the old behavior stays: the [dataTable] draws its own error.
///
/// Loading shows placeholders that match [loadingViewMode].
///
/// Scroll: the whole page is one scroll inside [AppPageBody] (padding, max
/// width). The body has unbounded height, so nothing below uses `Expanded`.
/// Slots keep fixed positions, so state in the toolbar (search text) survives
/// the others appearing or disappearing.
class ListPageTemplate extends StatelessWidget {
  static const _loadingPlaceholderCount = 5;

  const ListPageTemplate({
    super.key,
    required this.titleKey,
    required this.dataTable,
    this.filterBar,
    this.toolbar,
    this.state = AppPageState.content,
    this.count,
    this.primaryAction,
    this.addAction,
    this.actions,
    this.stats,
    this.activeFilters,
    this.viewModeSwitcher,
    this.emptyState,
    this.breadcrumb,
    this.errorKey,
    this.onRetry,
    this.refreshErrorKey,
    this.loadingViewMode,
  }) : assert(
         addAction == null || primaryAction == null,
         'Pass either addAction or primaryAction, not both.',
       );

  final AppKey titleKey;
  final Widget? breadcrumb;

  /// Legacy: use [toolbar] to let the template build the filter toolbar.
  @Deprecated('Use toolbar instead.')
  final Widget? filterBar;

  /// Preferred over [filterBar]: the template builds the toolbar itself.
  final ListToolbarConfig? toolbar;
  final Widget dataTable;

  /// `error` renders [dataTable] unless [errorKey] is given.
  final AppPageState state;

  /// Optional record count displayed beside the page title.
  final int? count;

  /// Legacy: use [addAction] to build the standard permission-gated action.
  @Deprecated('Use addAction instead.')
  final Widget? primaryAction;
  final ListAddAction? addAction;

  /// Legacy: use [stats] for summary cards.
  @Deprecated('Use stats instead.')
  final Widget? actions;
  final Widget? stats;

  /// Legacy: configure active filters through [toolbar].
  @Deprecated('Configure active filters through toolbar.')
  final Widget? activeFilters;

  /// Legacy: configure view modes through [toolbar].
  @Deprecated('Configure view modes through toolbar.')
  final Widget? viewModeSwitcher;
  final Widget? emptyState;
  final AppKey? errorKey;
  final VoidCallback? onRetry;
  final AppKey? refreshErrorKey;
  final AppViewMode? loadingViewMode;

  static const _none = SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final above = stats ?? actions;
    final gap = context.ui.spacing.md;
    return AppPageBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            titleKey: titleKey,
            count: count,
            primaryAction: addAction != null
                ? ListAddButton(action: addAction!)
                : primaryAction,
            breadcrumb: breadcrumb,
          ),
          above != null
              ? Padding(
                  padding: context.ui.padding.only(bottom: AppSpacing.md),
                  child: above,
                )
              : _none,
          AppCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                filterBar ?? _toolbar(context),
                activeFilters != null
                    ? Padding(
                        padding: EdgeInsets.only(top: gap),
                        child: activeFilters,
                      )
                    : _none,
                viewModeSwitcher != null
                    ? Padding(
                        padding: EdgeInsets.only(top: gap),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: viewModeSwitcher,
                        ),
                      )
                    : _none,
                SizedBox(height: gap),
                refreshErrorKey != null
                    ? Padding(
                        padding: EdgeInsets.only(bottom: gap),
                        child: _PageError(
                          messageKey: refreshErrorKey!,
                          onRetry: onRetry,
                        ),
                      )
                    : _none,
                _body(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    final config = toolbar;
    if (config == null) return _none;
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasModes = config.viewModes.length > 1;
        final filterBar = FilterBar(
          searchHintKey: config.searchHintKey,
          showSearch: config.showSearch,
          debounce: config.searchDebounce,
          onSearchChanged: config.onSearchChanged,
          onClearAll: config.onClearAll,
          activeFilters: config.activeFilters,
          filterControls: config.filterControls,
          sortOptions: config.sortOptions,
          sortKey: config.sortKey,
          sortAscending: config.sortAscending,
          onSort: config.onSort,
          sorts: config.sorts,
          defaultSorts: config.defaultSorts,
          onSortsChanged: config.onSortsChanged,
          maxSorts: config.maxSorts,
          leading: hasModes && config.onViewModeChanged != null
              ? ViewModeSwitcher(
                  modes: config.viewModes,
                  selected:
                      config.viewMode ??
                      AppDataView.defaultModeFor(
                        context,
                        availableWidth: constraints.maxWidth,
                      ),
                  onChanged: config.onViewModeChanged!,
                )
              : null,
          // The search group is sized for input and compact icon controls,
          // not arbitrarily wide labelled feature actions. Wrap such actions
          // as independent toolbar items so search never overflows.
          trailing: config.extraActions.isEmpty
              ? null
              : Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: config.extraActions,
                ),
          searchSuffix:
              config.onRefresh == null && config.onSelectionModeToggle == null
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (config.onRefresh != null)
                      AppIconButton(
                        AppIcons.refresh,
                        tooltipKey: CatalogUiKeys.refresh,
                        onPressed: config.refreshing ? null : config.onRefresh,
                      ),
                    if (config.onSelectionModeToggle != null)
                      Semantics(
                        selected: config.selectionModeActive,
                        child: AppIconButton(
                          AppIcons.checklist,
                          tooltipKey: config.selectionModeActive
                              ? CatalogUiKeys.finishSelection
                              : CatalogUiKeys.select,
                          variant: config.selectionModeActive
                              ? AppButtonVariant.primary
                              : AppButtonVariant.outlined,
                          onPressed: config.onSelectionModeToggle,
                        ),
                      ),
                  ],
                ),
        );
        if (config.viewSelector == null) return filterBar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [config.viewSelector!, filterBar],
        );
      },
    );
  }

  Widget _body(BuildContext context) => switch (state) {
    AppPageState.loading => _loading(context),
    AppPageState.empty => Padding(
      padding: context.ui.padding.symmetric(vertical: AppSpacing.xl),
      child:
          emptyState ??
          AppEmptyState(
            icon: AppIcons.info,
            titleKey: CatalogUiKeys.emptyTitle,
            descriptionKey: CatalogUiKeys.emptyDescription,
          ),
    ),
    AppPageState.error when errorKey != null => _PageError(
      messageKey: errorKey!,
      onRetry: onRetry,
    ),
    AppPageState.content || AppPageState.error => dataTable,
  };

  Widget _loading(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final effectiveMode =
          loadingViewMode ??
          AppDataView.defaultModeFor(
            context,
            availableWidth: constraints.hasBoundedWidth
                ? constraints.maxWidth
                : null,
          );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < _loadingPlaceholderCount; index++)
            effectiveMode == AppViewMode.table
                ? const AppSkeleton.tableRow()
                : Padding(
                    padding: EdgeInsets.only(bottom: context.ui.spacing.md),
                    child: const AppSkeleton.card(),
                  ),
        ],
      );
    },
  );
}
