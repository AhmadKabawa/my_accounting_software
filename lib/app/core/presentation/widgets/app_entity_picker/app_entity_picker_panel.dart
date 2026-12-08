part of 'app_entity_picker.dart';

class _AppEntityPanel<T> extends StatefulWidget {
  const _AppEntityPanel({
    super.key,
    required this.picker,
    required this.initialSelected,
    required this.extraOptions,
    required this.dismissedQuickAddQuery,
    required this.filterState,
    required this.sortId,
    required this.sortDescending,
    required this.onFilterStateChanged,
    required this.onSortChanged,
    required this.onOptionAdded,
    required this.onClose,
    required this.onQuickAddOpenChanged,
    required this.onPreferredHeightChanged,
  });

  final AppEntityPicker<T> picker;
  final List<T> initialSelected;
  final ValueListenable<List<AppEntityOption<T>>> extraOptions;
  final ValueNotifier<String?> dismissedQuickAddQuery;
  final Map<String, Set<String>> filterState;
  final String? sortId;
  final bool sortDescending;
  final ValueChanged<Map<String, Set<String>>> onFilterStateChanged;
  final void Function(String? id, bool descending) onSortChanged;
  final ValueChanged<AppEntityOption<T>> onOptionAdded;
  final ValueChanged<List<T>?> onClose;
  final ValueChanged<bool> onQuickAddOpenChanged;
  final ValueChanged<double> onPreferredHeightChanged;

  @override
  State<_AppEntityPanel<T>> createState() => _AppEntityPanelState<T>();
}

class _AppEntityPanelState<T> extends State<_AppEntityPanel<T>> {
  late List<T> _draft = List<T>.of(widget.initialSelected);
  late Map<String, Set<String>> _filters = <String, Set<String>>{
    for (final e in widget.filterState.entries) e.key: Set<String>.of(e.value),
  };
  late String? _sortId = widget.sortId;
  late bool _sortDescending = widget.sortDescending;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;
  bool _filtersOpen = false;
  bool _quickAddBusy = false;
  List<AppEntityOption<T>>? _cachedBase;
  List<AppEntityOption<T>>? _cachedExtra;
  List<AppEntityOption<T>>? _cachedAll;
  List<AppEntityOption<T>>? _visibleCache;
  List<AppEntityOption<T>>? _visibleCacheSource;
  List<AppEntityOption<T>> _keyboardOptions = <AppEntityOption<T>>[];
  final Map<int, GlobalKey> _optionRowKeys = <int, GlobalKey>{};
  int _keyboardIndex = -1;
  double? _reportedPreferredHeight;
  bool? _reportedQuickAddVisibility;
  int _diagnosticFrame = 0;
  final GlobalKey _diagnosticHeaderKey = GlobalKey();
  final GlobalKey _diagnosticToolbarKey = GlobalKey();
  final GlobalKey _diagnosticFiltersKey = GlobalKey();
  final GlobalKey _diagnosticSelectionKey = GlobalKey();
  final GlobalKey _diagnosticFooterKey = GlobalKey();
  final GlobalKey _diagnosticBodyKey = GlobalKey();

  String _diagnosticSize(GlobalKey key) {
    final object = key.currentContext?.findRenderObject();
    if (object is RenderBox && object.attached && object.hasSize) {
      return object.size.height.toStringAsFixed(1);
    }
    return 'unlaid';
  }

  double preferredHeight(List<AppEntityOption<T>> all) {
    final rowCount = math.max(1, math.min(_keyboardOptions.length, 4));
    final compactLayout = context.ui.screen.isMobile;
    final chromeRows =
        1 +
        (compactLayout ? 2 : 1) +
        (_multi ? (compactLayout ? 2 : 1) + 1 : 0);
    final largeHeight = AppComponentSize.large.of(context);
    final mediumHeight = AppComponentSize.medium.of(context);
    final chromeHeight =
        largeHeight * chromeRows +
        context.ui.spacing.md * 2 +
        context.ui.spacing.sm +
        (_multi ? context.ui.spacing.sm : 0.0);
    final rowsHeight = mediumHeight * rowCount;
    final quickAddHeight = _showAddNewRow(all) ? mediumHeight : 0.0;
    final selectedHeight = _multi && _draft.isNotEmpty ? mediumHeight * 2 : 0.0;
    final filters = _picker.filters ?? <AppEntityFilter<T>>[];
    final filtersHeight = _filtersOpen && filters.isNotEmpty
        ? (largeHeight + mediumHeight) * filters.length +
              context.ui.spacing.xs * filters.length +
              (_activeFilterCount > 0 ? mediumHeight : 0.0) +
              context.ui.spacing.md
        : 0.0;
    return chromeHeight +
        rowsHeight +
        quickAddHeight +
        selectedHeight +
        filtersHeight;
  }

  AppEntityPicker<T> get _picker => widget.picker;

  bool get _multi => _picker.selectionMode == AppEntitySelectionMode.multi;

  bool get _canQuickAdd => _picker.quickAdd != null && _picker.canQuickAdd;

  bool get _maxReached {
    final max = _picker.maxSelected;
    return max != null && _draft.length >= max;
  }

  int get _activeFilterCount =>
      _filters.values.where((values) => values.isNotEmpty).length;

  AppEntitySort<T>? get _currentSort {
    final id = _sortId;
    if (id == null) return null;
    for (final s in _picker.sorts ?? <AppEntitySort<T>>[]) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Clears only the remote search term when the owning picker closes.
  /// Active filters and sorting are intentionally retained.
  void resetRemoteSearch() {
    _debounce?.cancel();
    _debounce = null;
    if (_query.trim().isEmpty) return;

    _query = '';
    _searchController.clear();
    if (_picker.onQueryChanged != null) {
      _notifyRemoteQuery();
    } else {
      _picker.onSearchChanged?.call('');
    }
    if (mounted) setState(() => _visibleCache = null);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<AppEntityOption<T>>>(
      valueListenable: widget.extraOptions,
      builder: (context, extra, _) {
        final all = _mergedOptions(_picker.options, extra);
        final visible = _visibleOptions(all);
        _keyboardOptions = visible;
        final showQuickAddRow = _showAddNewRow(all);
        final nextPreferredHeight = preferredHeight(all);
        final preferredHeightChanged =
            _reportedPreferredHeight != nextPreferredHeight;
        final quickAddVisibilityChanged =
            _reportedQuickAddVisibility != showQuickAddRow;
        if (preferredHeightChanged || quickAddVisibilityChanged) {
          _reportedPreferredHeight = nextPreferredHeight;
          _reportedQuickAddVisibility = showQuickAddRow;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted &&
                _reportedPreferredHeight == nextPreferredHeight &&
                _reportedQuickAddVisibility == showQuickAddRow) {
              widget.onPreferredHeightChanged(nextPreferredHeight);
            }
          });
        }
        if (_keyboardIndex >= visible.length) {
          _keyboardIndex = visible.isEmpty ? -1 : visible.length - 1;
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final panelPadding = context.ui.spacing.md * 2;
            final selectionHeight = AppComponentSize.medium.of(context) * 2;
            final overflow = math.max(
              0.0,
              preferredHeight(all) - constraints.maxHeight - panelPadding,
            );
            final maxSelectionHeight = math.max(
              0.0,
              selectionHeight - overflow,
            );
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final root = context.findRenderObject();
              final panelHeight = root is RenderBox && root.hasSize
                  ? root.size.height.toStringAsFixed(1)
                  : 'unlaid';
              debugPrint(
                '[ENTITY_PICKER_FRAME] frame=${++_diagnosticFrame} '
                'panel=$panelHeight constraints=${constraints.maxHeight.toStringAsFixed(1)} '
                'preferred=${nextPreferredHeight.toStringAsFixed(1)} '
                'multi=$_multi filtersOpen=$_filtersOpen '
                'activeFilters=$_activeFilterCount chips=${_filters.values.fold<int>(0, (n, values) => n + values.length)} '
                'query="$_query" draft=${_draft.length} '
                'header=${_diagnosticSize(_diagnosticHeaderKey)} '
                'toolbar=${_diagnosticSize(_diagnosticToolbarKey)} '
                'filters=${_diagnosticSize(_diagnosticFiltersKey)} '
                'selection=${_diagnosticSize(_diagnosticSelectionKey)} '
                'footer=${_diagnosticSize(_diagnosticFooterKey)} '
                'body=${_diagnosticSize(_diagnosticBodyKey)}',
              );
            });
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyedSubtree(key: _diagnosticHeaderKey, child: _header()),
                KeyedSubtree(key: _diagnosticToolbarKey, child: _toolbar()),
                if (_filtersOpen)
                  KeyedSubtree(
                    key: _diagnosticFiltersKey,
                    child: _filtersSection(),
                  ),
                if (_multi)
                  KeyedSubtree(
                    key: _diagnosticSelectionKey,
                    child: _selectionBar(
                      all,
                      visible,
                      maxSelectionHeight: maxSelectionHeight,
                    ),
                  ),
                Expanded(
                  child: KeyedSubtree(
                    key: _diagnosticBodyKey,
                    child: _body(all, visible),
                  ),
                ),
                if (_multi)
                  KeyedSubtree(key: _diagnosticFooterKey, child: _footer()),
              ],
            );
          },
        );
      },
    );
  }

  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: Text(
            _picker.label ?? _picker.hint ?? '',
            style: context.ui.text.of(AppTextType.titleMedium),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        AppIconButton(
          AppIcons.close,
          tooltipKey: MessageKeys.close,
          onPressed: () => widget.onClose(null),
        ),
      ],
    );
  }

  Widget _toolbar() {
    final filters = _picker.filters ?? <AppEntityFilter<T>>[];
    final sorts = _picker.sorts ?? <AppEntitySort<T>>[];
    final active = _activeFilterCount;
    final searchField = TextField(
      controller: _searchController,
      autofocus: _layoutOf(context) == _AppEntityLayout.desktop,
      onChanged: _onQueryChanged,
      decoration: InputDecoration(
        isDense: true,
        hintText: CatalogUiKeys.search.tr(context: context),
        prefixIcon: const AppIcon(AppIcons.search),
        suffixIcon: _query.isEmpty
            ? null
            : AppIconButton(
                AppIcons.close,
                tooltipKey: CatalogUiKeys.clearSearch,
                onPressed: _clearQuery,
              ),
        border: OutlineInputBorder(borderRadius: context.ui.radius.md),
      ),
    );
    final actions = <Widget>[
      if (_canQuickAdd)
        Semantics(
          label: _picker.quickAdd!.label,
          button: true,
          enabled: !_quickAddBusy,
          child: IconButton(
            constraints: BoxConstraints.tightFor(
              width: AppComponentSize.hitArea.of(context),
              height: AppComponentSize.hitArea.of(context),
            ),
            tooltip: _picker.quickAdd!.label,
            icon: const AppIcon(AppIcons.add),
            onPressed: _quickAddBusy || !_picker.quickAdd!.enabled
                ? null
                : _quickAdd,
          ),
        ),
      if (filters.isNotEmpty)
        Badge(
          isLabelVisible: active > 0,
          label: Text('$active'),
          child: AppIconButton(
            AppIcons.filter,
            tooltipKey: CatalogUiKeys.filters,
            variant: _filtersOpen || active > 0
                ? AppButtonVariant.primary
                : AppButtonVariant.text,
            onPressed: () => setState(() => _filtersOpen = !_filtersOpen),
          ),
        ),
      if (sorts.isNotEmpty)
        PopupMenuButton<String>(
          tooltip: CatalogUiKeys.sortBy.tr(context: context),
          icon: const AppIcon(AppIcons.sort),
          onSelected: _selectSort,
          itemBuilder: (_) => <PopupMenuEntry<String>>[
            PopupMenuItem<String>(
              value: '',
              child: Text(
                CatalogUiKeys.restoreDefaultSort.tr(context: context),
              ),
            ),
            for (final s in sorts)
              PopupMenuItem<String>(value: s.id, child: Text(s.label)),
          ],
        ),
      if (sorts.isNotEmpty && _sortId != null)
        AppIconButton(
          _sortDescending ? AppIcons.sortDescending : AppIcons.sortAscending,
          tooltipKey: CatalogUiKeys.sortDirection,
          onPressed: _toggleDirection,
        ),
    ];

    final compactToolbar = context.ui.screen.isMobile;

    return Padding(
      padding: context.ui.padding.only(bottom: AppSpacing.sm),
      child: compactToolbar
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                SizedBox(height: context.ui.spacing.xs),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: searchField),
                ...actions,
              ],
            ),
    );
  }

  Widget _filtersSection() {
    final scheme = context.ui.theme.colors;
    final filters = _picker.filters ?? <AppEntityFilter<T>>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in filters)
          Padding(
            padding: context.ui.padding.only(bottom: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.label,
                  style: context.ui.text
                      .of(AppTextType.labelMedium)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
                SizedBox(height: context.ui.spacing.xs),
                Wrap(
                  spacing: context.ui.spacing.sm,
                  runSpacing: context.ui.spacing.sm,
                  children: [
                    for (final v in f.values)
                      FilterChip(
                        label: Text(v.label),
                        selected: _filters[f.id]?.contains(v.id) ?? false,
                        onSelected: (on) => _setFilter(f.id, v.id, on),
                      ),
                  ],
                ),
              ],
            ),
          ),
        if (_activeFilterCount > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _clearFilters,
              child: Text(CatalogUiKeys.clearAll.tr(context: context)),
            ),
          ),
        Divider(height: context.ui.spacing.md),
      ],
    );
  }

  Widget _selectionBar(
    List<AppEntityOption<T>> all,
    List<AppEntityOption<T>> visible, {
    required double maxSelectionHeight,
  }) {
    final scheme = context.ui.theme.colors;
    final max = _picker.maxSelected;
    final remaining = max == null
        ? visible.length
        : math.max(0, max - _draft.length);
    final selectableVisible = math.min(
      remaining,
      visible.where((o) => o.isActive && !_draft.contains(o.value)).length,
    );
    final countLabel = max == null
        ? '${_draft.length} ${CatalogUiKeys.selected.tr(context: context)}'
        : '${_draft.length} / $max';
    final counter = Text(
      countLabel,
      style: context.ui.text
          .of(AppTextType.labelLarge)
          .copyWith(color: scheme.primary),
    );
    final actions = <Widget>[
      if (selectableVisible > 0)
        TextButton(
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.xs),
            minimumSize: Size(0, AppComponentSize.hitArea.of(context)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: () => _selectVisible(visible),
          child: Text(
            '${CatalogUiKeys.selectPage.tr(context: context)} ($selectableVisible)',
          ),
        ),
      if (_draft.isNotEmpty)
        TextButton(
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.xs),
            minimumSize: Size(0, AppComponentSize.hitArea.of(context)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: _clearDraft,
          child: Text(CatalogUiKeys.clearAll.tr(context: context)),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (context.ui.screen.isMobile) ...[
          counter,
          if (actions.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(spacing: context.ui.spacing.xs, children: actions),
            ),
        ] else
          Row(
            children: [
              Expanded(child: counter),
              ...actions,
            ],
          ),
        if (_draft.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSelectionHeight),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: context.ui.spacing.xs,
                runSpacing: context.ui.spacing.xs,
                children: [
                  for (final v in _draft)
                    InputChip(
                      label: Text(
                        _findOption(v, all)?.label ??
                            _picker.unknownItemLabel ??
                            CommonKeys.noValue.tr(context: context),
                      ),
                      onDeleted: () => _removeDraft(v),
                    ),
                ],
              ),
            ),
          ),
        SizedBox(height: context.ui.spacing.sm),
      ],
    );
  }

  bool _showAddNewRow(List<AppEntityOption<T>> all) {
    final trimmed = _query.trim();
    final dismissedQuery = widget.dismissedQuickAddQuery.value;
    return _canQuickAdd &&
        trimmed.isNotEmpty &&
        (dismissedQuery == null ||
            _normalize(dismissedQuery) != _normalize(trimmed)) &&
        !all.any((o) => _normalize(o.label) == _normalize(trimmed));
  }

  Widget _body(List<AppEntityOption<T>> all, List<AppEntityOption<T>> visible) {
    final trimmed = _query.trim();
    final showAddNewRow = _showAddNewRow(all);
    if (all.isEmpty && !showAddNewRow) {
      if (_picker.isLoading) {
        return const Center(child: AppLoadingIndicator());
      }
      if (_picker.loadError != null) {
        return _StatusView(
          message: _picker.loadError!,
          actionLabel: CatalogUiKeys.retry.tr(context: context),
          onAction: _picker.onRetry,
        );
      }
      return _StatusView(
        message: CatalogUiKeys.emptyTitle.tr(context: context),
      );
    }

    if (visible.isEmpty && !showAddNewRow) {
      return _StatusView(message: CatalogUiKeys.noOptions.tr(context: context));
    }

    final picker = _picker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showAddNewRow) _addNewRow(trimmed),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (picker.hasMore &&
                  !picker.isLoading &&
                  picker.onLoadMore != null &&
                  notification.metrics.extentAfter < 200) {
                picker.onLoadMore!();
              }
              return false;
            },
            child: ListView.builder(
              itemCount: visible.length + (picker.isLoading ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < visible.length) {
                  return _optionRow(visible[index], index);
                }
                return Padding(
                  padding: context.ui.padding.all(AppSpacing.smMd),
                  child: const Center(child: AppLoadingIndicator()),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _optionRow(AppEntityOption<T> o, int index) {
    final scheme = context.ui.theme.colors;
    final rowKey = _optionRowKeys.putIfAbsent(index, GlobalKey.new);
    final isDesktop = _layoutOf(context) == _AppEntityLayout.desktop;
    final selected = _draft.contains(o.value);
    final disabled = !selected && (!o.isActive || _maxReached);
    final single = _picker.selectionMode == AppEntitySelectionMode.single;
    final subtitle = _subtitleOf(o);

    final leadingWidgets = <Widget>[];
    if (o.leading != null) {
      leadingWidgets.add(
        ExcludeSemantics(
          child: SizedBox(
            width: context.ui.icon.md,
            height: context.ui.icon.md,
            child: o.leading,
          ),
        ),
      );
    }
    if (single) {
      leadingWidgets.add(
        selected
            ? const AppIcon(AppIcons.check, tone: AppIconTone.primary)
            : const SizedBox.shrink(),
      );
    } else {
      leadingWidgets.add(
        IgnorePointer(
          child: Checkbox(value: selected, onChanged: disabled ? null : (_) {}),
        ),
      );
    }
    final trailingWidgets = <Widget>[
      if (o.trailing != null)
        ExcludeSemantics(
          child: SizedBox(
            width: context.ui.icon.sm,
            height: context.ui.icon.sm,
            child: o.trailing,
          ),
        ),
      if (!o.isActive && _picker.inactiveItemLabelKey != null)
        Text(
          _picker.inactiveItemLabelKey!.tr(context: context),
          style: context.ui.text
              .of(AppTextType.labelSmall)
              .copyWith(color: scheme.error),
        ),
    ];
    return ListTile(
      key: rowKey,
      dense: isDesktop || _layoutOf(context) == _AppEntityLayout.tablet,
      tileColor: _keyboardIndex == index
          ? scheme.surfaceContainerHighest
          : null,
      enabled: !disabled,
      selected: selected,
      selectedTileColor: scheme.primaryContainer,
      selectedColor: scheme.onPrimaryContainer,
      onTap: disabled ? null : () => _toggle(o),
      leading: leadingWidgets.isEmpty
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: leadingWidgets),
      title: Text(
        o.label,
        style: context.ui.text.of(AppTextType.bodyLarge),
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: context.ui.text.of(AppTextType.bodySmall),
              overflow: TextOverflow.ellipsis,
            ),
      trailing: trailingWidgets.isEmpty
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: trailingWidgets),
    );
  }

  Widget _addNewRow(String name) {
    return ListTile(
      dense: true,
      minTileHeight: AppComponentSize.medium.of(context),
      minVerticalPadding: 0,
      leading: const AppIcon(AppIcons.add),
      title: Text('${_picker.quickAdd!.label}: $name'),
      enabled: _picker.quickAdd!.enabled,
      onTap: _picker.quickAdd!.enabled ? _quickAdd : null,
    );
  }

  Widget _footer() {
    return Padding(
      padding: context.ui.padding.only(top: AppSpacing.smMd),
      child: Row(
        children: [
          const Spacer(),
          TextButton(
            onPressed: () => widget.onClose(null),
            child: Text(CommonKeys.cancel.tr(context: context)),
          ),
          SizedBox(width: context.ui.spacing.sm),
          FilledButton(
            onPressed: () => widget.onClose(List<T>.of(_draft)),
            child: Text(CatalogUiKeys.done.tr(context: context)),
          ),
        ],
      ),
    );
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _visibleCache = null;
    });
    _debounce?.cancel();
    final remoteQuery = _picker.onQueryChanged;
    final legacySearch = _picker.onSearchChanged;
    if (remoteQuery == null && legacySearch == null) return;
    _debounce = Timer(_picker.searchDebounce, () {
      if (!mounted) return;
      if (remoteQuery != null) {
        _notifyRemoteQuery();
      } else {
        legacySearch!(value.trim());
      }
    });
  }

  void _clearQuery() {
    _searchController.clear();
    _onQueryChanged('');
  }

  void _setFilter(String filterId, String valueId, bool on) {
    final next = <String, Set<String>>{
      for (final e in _filters.entries) e.key: Set<String>.of(e.value),
    };
    final values = next.putIfAbsent(filterId, () => <String>{});
    if (on) {
      values.add(valueId);
    } else {
      values.remove(valueId);
    }
    next.removeWhere((_, v) => v.isEmpty);
    setState(() {
      _filters = next;
      _visibleCache = null;
    });
    widget.onFilterStateChanged(next);
    _notifyRemoteQuery();
  }

  void _clearFilters() {
    setState(() {
      _filters = <String, Set<String>>{};
      _visibleCache = null;
    });
    widget.onFilterStateChanged(<String, Set<String>>{});
    _notifyRemoteQuery();
  }

  void _selectSort(String id) {
    setState(() {
      _sortId = id.isEmpty ? null : id;
      _visibleCache = null;
    });
    widget.onSortChanged(_sortId, _sortDescending);
    _notifyRemoteQuery();
  }

  void _toggleDirection() {
    setState(() {
      _sortDescending = !_sortDescending;
      _visibleCache = null;
    });
    widget.onSortChanged(_sortId, _sortDescending);
    _notifyRemoteQuery();
  }

  void _notifyRemoteQuery() {
    _picker.onQueryChanged?.call(
      _query.trim(),
      <String, Set<String>>{
        for (final entry in _filters.entries)
          entry.key: Set<String>.unmodifiable(entry.value),
      },
      _sortId,
      _sortDescending
          ? AppEntitySortDirection.descending
          : AppEntitySortDirection.ascending,
    );
  }

  KeyEventResult handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent || _keyboardOptions.isEmpty) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
        event.logicalKey == LogicalKeyboardKey.arrowUp) {
      final delta = event.logicalKey == LogicalKeyboardKey.arrowDown ? 1 : -1;
      setState(() {
        _keyboardIndex = (_keyboardIndex + delta).clamp(
          0,
          _keyboardOptions.length - 1,
        );
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _keyboardIndex < 0) return;
        final rowContext = _optionRowKeys[_keyboardIndex]?.currentContext;
        if (rowContext != null) {
          unawaited(Scrollable.ensureVisible(rowContext, alignment: 0.5));
        }
      });
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final index = _keyboardIndex < 0 ? 0 : _keyboardIndex;
      if (index < _keyboardOptions.length) {
        _toggle(_keyboardOptions[index]);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _toggle(AppEntityOption<T> o) {
    if (!_multi) {
      if (!o.isActive) return;
      widget.onClose(<T>[o.value]);
      return;
    }
    setState(() {
      if (_draft.contains(o.value)) {
        _draft = [..._draft]..remove(o.value);
      } else if (!_maxReached && o.isActive) {
        _draft = [..._draft, o.value];
      }
    });
  }

  void _removeDraft(T value) {
    setState(() => _draft = [..._draft]..remove(value));
  }

  void _selectVisible(List<AppEntityOption<T>> visible) {
    final max = _picker.maxSelected;
    setState(() {
      final next = [..._draft];
      for (final o in visible) {
        if (!o.isActive || next.contains(o.value)) continue;
        if (max != null && next.length >= max) break;
        next.add(o.value);
      }
      _draft = next;
    });
  }

  void _clearDraft() {
    setState(() => _draft = <T>[]);
  }

  Future<void> _quickAdd() async {
    final quickAdd = _picker.quickAdd;
    if (quickAdd == null || !_canQuickAdd || _quickAddBusy) return;
    setState(() => _quickAddBusy = true);
    final name = _query.trim();
    widget.onQuickAddOpenChanged(true);
    try {
      final created = await quickAdd.onAdd(context, name);
      if (created == null || !mounted) return;

      if (!_multi) {
        widget.onOptionAdded(created);
        widget.onClose(<T>[created.value]);
        return;
      }
      widget.dismissedQuickAddQuery.value = name;
      setState(() {
        if (!_maxReached) _draft = [..._draft, created.value];
      });
      // Update the parent's option cache only after the panel state has
      // dismissed the suggestion, so a parent rebuild cannot revive the row.
      widget.onOptionAdded(created);
    } finally {
      if (mounted) setState(() => _quickAddBusy = false);
      widget.onQuickAddOpenChanged(false);
    }
  }

  bool _passesFilters(AppEntityOption<T> o) {
    for (final f in _picker.filters ?? <AppEntityFilter<T>>[]) {
      final active = _filters[f.id];
      if (active == null || active.isEmpty) continue;
      final ok = f.values.any((v) => active.contains(v.id) && v.matches(o));
      if (!ok) return false;
    }
    return true;
  }

  List<AppEntityOption<T>> _mergedOptions(
    List<AppEntityOption<T>> base,
    List<AppEntityOption<T>> extra,
  ) {
    if (identical(base, _cachedBase) && identical(extra, _cachedExtra)) {
      return _cachedAll!;
    }
    _cachedBase = base;
    _cachedExtra = extra;
    _cachedAll = _mergeOptions(base, extra);
    _visibleCache = null;
    return _cachedAll!;
  }

  List<AppEntityOption<T>> _visibleOptions(List<AppEntityOption<T>> all) {
    if (identical(all, _visibleCacheSource) && _visibleCache != null) {
      return _visibleCache!;
    }
    // Server-backed lists are already filtered and sorted by their owner.
    if (_picker.onQueryChanged != null) {
      _visibleCacheSource = all;
      return _visibleCache = all;
    }
    final q = _normalize(_query);
    final sort = _currentSort;
    final indexOf = <T, int>{};
    for (var i = 0; i < all.length; i++) {
      indexOf.putIfAbsent(all[i].value, () => i);
    }
    final result = all
        .where((o) => _passesFilters(o) && (q.isEmpty || _matchesQuery(o, q)))
        .toList();
    result.sort((a, b) {
      if (sort != null) {
        final c = _sortDescending ? sort.compare(b, a) : sort.compare(a, b);
        if (c != 0) return c;
      } else if (q.isNotEmpty) {
        final c = _matchScore(a, q).compareTo(_matchScore(b, q));
        if (c != 0) return c;
      }
      return indexOf[a.value]!.compareTo(indexOf[b.value]!);
    });
    _visibleCacheSource = all;
    return _visibleCache = result;
  }

  String? _subtitleOf(AppEntityOption<T> o) {
    final parts = <String>[
      if (o.code != null && o.code!.isNotEmpty) o.code!,
      if (o.subtitle != null && o.subtitle!.isNotEmpty) o.subtitle!,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
