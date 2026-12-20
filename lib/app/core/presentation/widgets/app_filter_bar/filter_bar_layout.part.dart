part of 'filter_bar.dart';

extension _FilterBarLayout on _FilterBarState {
  Widget _searchField() => ValueListenableBuilder<TextEditingValue>(
    valueListenable: _controller,
    builder: (context, value, _) => AppTextField(
      controller: _controller,
      labelKey: CatalogUiKeys.search,
      hintKey: widget.searchHintKey,
      prefixIcon: AppIcons.search,
      textInputAction: TextInputAction.search,
      onChanged: widget.onSearchChanged,
      onSubmitted: _submitSearch,
      suffix: value.text.isEmpty
          ? null
          : AppIconButton(
              AppIcons.close,
              tooltipKey: CatalogUiKeys.clearSearch,
              onPressed: _clearSearch,
            ),
    ),
  );

  Widget _sortButton({required bool compact}) {
    if (_multiSort) {
      if (compact) {
        return AppButton(
          CatalogUiKeys.sortBy,
          icon: AppIcons.sort,
          variant: AppButtonVariant.outlined,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            useSafeArea: true,
            builder: (_) => Padding(
              padding: context.ui.padding.all(AppSpacing.md),
              child: _multiSortPanel(width: double.infinity),
            ),
          ),
        );
      }
      return AppDropdownMenu(
        minWidth: AppComponentSize.none,
        anchorBuilder: (context, toggle, open) => AppButton(
          CatalogUiKeys.sortBy,
          icon: AppIcons.sort,
          variant: AppButtonVariant.outlined,
          onPressed: toggle,
        ),
        children: [_multiSortPanel()],
      );
    }
    final button = AppButton(
      CatalogUiKeys.sortBy,
      icon: AppIcons.sort,
      variant: AppButtonVariant.outlined,
      onPressed: compact ? _openSort : () {},
    );
    // A phone keeps the bottom sheet; wider screens get a small menu.
    if (compact) return button;
    return AppDropdownMenu(
      anchorBuilder: (context, toggle, open) => AppButton(
        CatalogUiKeys.sortBy,
        icon: AppIcons.sort,
        variant: AppButtonVariant.outlined,
        onPressed: toggle,
      ),
      children: [
        for (final option in widget.sortOptions)
          AppDropdownItem(
            label: option.label,
            selected: option.key == widget.sortKey,
            trailing: option.key == widget.sortKey
                ? AppIcon(
                    widget.sortAscending
                        ? AppIcons.sortAscending
                        : AppIcons.sortDescending,
                    size: AppIconSize.md,
                    color: context.ui.theme.saasColors.onSelected,
                  )
                : null,
            onPressed: () {
              // Choosing the active field again reverses its direction.
              final same = option.key == widget.sortKey;
              widget.onSort?.call(
                option.key,
                same ? !widget.sortAscending : true,
              );
            },
          ),
      ],
    );
  }

  Widget _filtersButton({required bool compact}) => AppButton(
    CatalogUiKeys.filters,
    icon: AppIcons.filter,
    variant: AppButtonVariant.outlined,
    onPressed: () => _openFilters(compact: compact),
  );

  Widget _buildBar(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = FilterBarStyle(context);
      final width = constraints.hasBoundedWidth
          ? constraints.maxWidth
          : MediaQuery.sizeOf(context).width;
      final compact = width < ScreenEngine.compactContentBreakpoint;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            _mobileToolbar(context, compact: true)
          else
            _wideToolbar(context, style, width),
          if (!compact && _showEditor && _hasFilterEditor) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            if (widget.filterPanelBuilder != null)
              widget.filterPanelBuilder!(context, _applyAndClose)
            else
              _controlsRow(context, style),
          ],
          if (widget.searchPanel case final panel?) ...[
            SizedBox(height: context.ui.spacing.sm),
            panel,
          ],
          if (widget.activeFilters.isNotEmpty) ...[
            context.ui.spacing.gap(AppSpacing.sm),
            _activeFilters(context, style),
          ],
        ],
      );
    },
  );

  /// Phone: search; then view switcher, sort and filters; then the action.
  Widget _mobileToolbar(BuildContext context, {required bool compact}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showSearch) Row(
            children: [
              Expanded(child: _searchField()),
              if (widget.searchSuffix != null) ...[
                context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                widget.searchSuffix!,
              ],
            ],
          ),
          if (widget.leading != null ||
              _hasSort ||
              _hasFilterEditor ||
              widget.trailing != null ||
              (!widget.showSearch && widget.searchSuffix != null)) ...[
            if (widget.showSearch) context.ui.spacing.gap(AppSpacing.sm),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ?widget.leading,
                if (!widget.showSearch) ?widget.searchSuffix,
                if (_hasSort) _sortButton(compact: compact),
                if (_hasFilterEditor) _filtersButton(compact: compact),
                ?widget.trailing,
              ],
            ),
          ],
        ],
      );

  /// One wrapping row, in this order: view switcher, search pill, sort,
  /// filters, result count, primary action (at the end).
  Widget _wideToolbar(
    BuildContext context,
    FilterBarStyle style,
    double availableWidth,
  ) {
    final searchWidth = context.ui.size.width(
      AppComponentSize.searchFieldWidth,
    );
    final suffixWidth = widget.searchSuffix == null
        ? 0.0
        : context.ui.size.width(AppComponentSize.hitArea) + style.gap;
    final searchGroupWidth = math
        .min(
          searchWidth,
          math.max(
            _FilterBarState._minimumSearchWidth.of(context),
            availableWidth - suffixWidth,
          ),
        )
        .toDouble();
    final count = widget.resultCount;
    return Wrap(
      spacing: style.gap,
      runSpacing: style.gap,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ?widget.leading,
        if (widget.showSearch) SizedBox(
          width: searchGroupWidth,
          child: Row(
            children: [
              Expanded(child: _searchField()),
              if (widget.searchSuffix != null) ...[
                context.ui.spacing.gap(AppSpacing.xs, axis: Axis.horizontal),
                widget.searchSuffix!,
              ],
            ],
          ),
        ),
        if (!widget.showSearch) ?widget.searchSuffix,
        if (_hasSort) _sortButton(compact: false),
        if (_hasFilterEditor) _filtersButton(compact: false),
        if (count != null)
          AppText.raw(
            CatalogUiKeys.resultsCount.tr(
              context: context,
              namedArgs: {'count': count.toString()},
            ),
            type: AppTextType.bodySmall,
            color: style.colors.onSurfaceVariant,
          ),
        ?widget.trailing,
      ],
    );
  }

  Widget _controlsRow(BuildContext context, FilterBarStyle style) {
    final controlWidth = context.ui.size.width(
      AppComponentSize.filterControlWidth,
    );
    return Wrap(
      spacing: style.gap,
      runSpacing: style.gap,
      children: [
        for (final control in widget.filterControls)
          SizedBox(width: controlWidth, child: control),
      ],
    );
  }

  Widget _activeFilters(BuildContext context, FilterBarStyle style) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: AppText(
              CatalogUiKeys.activeFilters,
              type: AppTextType.labelMedium,
            ),
          ),
          AppButton(
            CatalogUiKeys.clearAll,
            variant: AppButtonVariant.text,
            size: AppButtonSize.small,
            onPressed: _clearAll,
          ),
        ],
      ),
      Wrap(
        spacing: style.gap,
        runSpacing: style.gap,
        children: [
          for (final filter in widget.activeFilters)
            AppBadge(
              label: CatalogUiKeys.activeFilterLabel,
              labelArgs: {
                'label': filter.label.tr(context: context),
                'value': filter.value,
              },
              size: AppBadgeSize.small,
              onRemove: () => _removeFilter(filter),
              removeLabel: CatalogUiKeys.removeFilter,
            ),
        ],
      ),
    ],
  );
}
