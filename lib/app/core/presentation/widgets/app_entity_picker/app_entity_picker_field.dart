part of 'app_entity_picker.dart';

class AppEntityPicker<T> extends StatefulWidget {
  const AppEntityPicker({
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
    this.showSelectAll = false,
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
    this.searchDebounce = AppEntityPickerTokens.searchDebounce,
    this.unknownItemLabel,
    this.inactiveItemLabelKey,
    this.singleLine = false,
    this.optionLeadingSize,
    this.valueLeadingSize,
    this.optionContentBuilder,
    this.triggerLabelKey,
    this.manageAction,
  }) : assert(
         maxSelected == null || selectionMode == AppEntitySelectionMode.multi,
         'maxSelected يصلح للاختيار المتعدد فقط',
       ),
       assert(maxSelected == null || maxSelected > 0);

  final List<AppEntityOption<T>> options;

  /// القيم الحالية. في الاختيار المفرد قائمة بعنصر واحد أو فارغة.
  final List<T>? selected;

  /// القيم الافتراضية. تُطبق عند الفراغ.
  final List<T>? defaultValues;

  final ValueChanged<List<T>> onChanged;
  final AppEntitySelectionMode selectionMode;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final bool isRequired;
  final bool enabled;
  final bool readOnly;

  /// يظهر زر X داخل الحقل لمسح القيمة فقط، ولا يحذف شيئاً من البيانات.
  final bool clearable;
  final int? maxSelected;

  /// Adds a Core-managed action that selects every currently loaded option.
  final bool showSelectAll;
  final List<AppEntityFilter<T>>? filters;
  final List<AppEntitySort<T>>? sorts;

  /// An initial order for bounded options. Remote sources own initial ordering.
  final String? initialLocalSortId;
  final AppEntityQuickAdd<T>? quickAdd;

  /// يُخفي الإضافة إذا لم يملك المستخدم الصلاحية.
  final bool canQuickAdd;

  final bool isLoading;
  final String? loadError;
  final VoidCallback? onRetry;
  final bool hasMore;
  final VoidCallback? onLoadMore;

  /// للبحث على الخادم. يُستدعى بعد التأخير المحدد.
  final ValueChanged<String>? onSearchChanged;

  /// عند توفيره تصبح نتائج الخادم مرجع البحث والفلاتر والترتيب؛
  /// لا يطبق المنتقي أي فلترة أو ترتيب محلي على [options].
  final AppEntityQueryChanged? onQueryChanged;
  final Duration searchDebounce;

  /// يظهر عندما تشير قيمة محفوظة إلى عنصر لم يعد موجوداً.
  final String? unknownItemLabel;
  final AppKey? inactiveItemLabelKey;

  /// Multi selection shows a one-line summary instead of wrapping chips.
  final bool singleLine;

  /// حجم [AppEntityOption.leading] داخل صفوف القائمة (لون، صورة، لوغو).
  /// null = حجم الأيقونة المتوسط الافتراضي (السلوك السابق).
  final double? optionLeadingSize;

  /// حجم [AppEntityOption.leading] في الحقل وفي شيبس العناصر المختارة.
  /// null = حجم الأيقونة الصغير الافتراضي (السلوك السابق).
  final double? valueLeadingSize;

  /// اختياري: يستبدل العنوان والوصف في صف القائمة بتصميم مخصص.
  final AppEntityOptionContentBuilder<T>? optionContentBuilder;

  /// Opens the same anchored panel from a compact action instead of a field.
  final AppKey? triggerLabelKey;

  /// Optional owning-feature action. Selection is discarded before launch.
  final ({AppKey label, VoidCallback onPressed})? manageAction;

  @override
  State<AppEntityPicker<T>> createState() => _AppEntityPickerState<T>();
}

class _AppEntityPickerState<T> extends State<AppEntityPicker<T>>
    with WidgetsBindingObserver {
  final GlobalKey _fieldKey = GlobalKey();
  final FocusNode _fieldFocusNode = FocusNode(
    debugLabel: 'AppEntityPicker field',
  );
  final FocusScopeNode _triggerFocusScope = FocusScopeNode();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final Object _tapRegionGroup = Object();
  final GlobalKey<_AppEntityPanelState<T>> _panelKey =
      GlobalKey<_AppEntityPanelState<T>>();
  final GlobalKey _panelMaterialKey = GlobalKey(
    debugLabel: 'app-entity-picker-panel',
  );
  final ValueNotifier<List<AppEntityOption<T>>> _extra =
      ValueNotifier<List<AppEntityOption<T>>>(<AppEntityOption<T>>[]);
  final ValueNotifier<String?> _dismissedQuickAddQuery = ValueNotifier(null);
  final Map<int, Offset> _outsidePointerDowns = <int, Offset>{};
  late final ValueNotifier<AppEntityPicker<T>> _pickerWidget;

  Map<String, Set<String>> _filterState = <String, Set<String>>{};
  String? _sortId;
  bool _sortDescending = false;
  bool _opening = false;
  bool _quickAddOpen = false;
  _AppEntityLayout? _lastLayout;
  final Set<ScrollPosition> _scrollPositions = <ScrollPosition>{};
  bool _scrollCheckScheduled = false;
  int _scrollCheckGeneration = 0;
  double? _panelPreferredHeight;

  /// Height actually used by the anchored panel. While the page scrolls the
  /// panel follows its field at this height; it never shrinks — if it no
  /// longer fits on its side, it closes instead (shrinking caused overflow).
  double? _panelShownHeight;

  /// True for the overlay rebuild requested by an ancestor scroll.
  bool _scrollRelayout = false;
  bool? _panelOpenBelow;
  _AppEntityLayout? _panelOpenLayout;

  List<T> get _selected => widget.selected ?? <T>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(
      _handleGlobalPointerEvent,
    );
    final initialSort = widget.initialLocalSortId;
    if (initialSort != null &&
        widget.onSearchChanged == null &&
        widget.onQueryChanged == null &&
        (widget.sorts?.any((sort) => sort.id == initialSort) ?? false)) {
      _sortId = initialSort;
    }
    _pickerWidget = ValueNotifier<AppEntityPicker<T>>(widget);
    _scheduleDefaultIfEmpty();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextScrollPositions = <ScrollPosition>{};
    context.visitAncestorElements((element) {
      if (element is StatefulElement) {
        final state = element.state;
        if (state is ScrollableState) {
          nextScrollPositions.add(state.position);
        }
      }
      return true;
    });
    for (final position in _scrollPositions.difference(nextScrollPositions)) {
      position.removeListener(_handleAncestorScroll);
    }
    for (final position in nextScrollPositions.difference(_scrollPositions)) {
      position.addListener(_handleAncestorScroll);
    }
    _scrollPositions
      ..clear()
      ..addAll(nextScrollPositions);
    final currentLayout = _layoutOf(context);
    final previousLayout = _lastLayout;
    _lastLayout = currentLayout;
    _syncPanelLayout(currentLayout);
    if (previousLayout == null ||
        previousLayout == currentLayout ||
        currentLayout == _AppEntityLayout.phone ||
        !_overlayController.isShowing) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_overlayController.isShowing) return;
      final fieldContext = _fieldKey.currentContext;
      if (fieldContext != null) {
        unawaited(
          Scrollable.ensureVisible(
            fieldContext,
            alignment: 0.1,
            duration: AppMotion.duration(
              context,
              AppMotionDuration.entityPickerPanel,
            ),
            curve: Curves.easeInOut,
          ),
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant AppEntityPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final optionValues = widget.options.map((option) => option.value).toSet();
    final retained = _extra.value
        .where((option) => !optionValues.contains(option.value))
        .toList(growable: false);
    if (retained.length != _extra.value.length) {
      _extra.value = retained;
    }
    // Keep the overlay panel in sync without marking it dirty during the
    // parent's build phase.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _pickerWidget.value = widget;
    });
    _scheduleDefaultIfEmpty();
  }

  @override
  void dispose() {
    // OverlayPortal is removed with this State; calling hide here is invalid
    // when the portal has already detached from its Overlay.
    for (final position in _scrollPositions) {
      position.removeListener(_handleAncestorScroll);
    }
    _scrollPositions.clear();
    WidgetsBinding.instance.removeObserver(this);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _handleGlobalPointerEvent,
    );
    _outsidePointerDowns.clear();
    _fieldFocusNode.dispose();
    _triggerFocusScope.dispose();
    _extra.dispose();
    _dismissedQuickAddQuery.dispose();
    _pickerWidget.dispose();
    super.dispose();
  }

  /// إذا كانت القيمة فارغة وفيه افتراضي، يُطبق الافتراضي بعد الإطار الحالي.
  void _scheduleDefaultIfEmpty() {
    final defaults = widget.defaultValues;
    if (_selected.isNotEmpty || defaults == null || defaults.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selected.isNotEmpty) return;
      widget.onChanged(List<T>.of(defaults));
    });
  }

  void _commit(List<T> next) {
    var resolved = List<T>.of(next);
    if (widget.selectionMode == AppEntitySelectionMode.single &&
        resolved.length > 1) {
      resolved = <T>[resolved.first];
    }
    final defaults = widget.defaultValues ?? <T>[];
    if (resolved.isEmpty && defaults.isNotEmpty) {
      resolved = List<T>.of(defaults);
    }
    if (_sameValues(resolved, _selected)) return;
    widget.onChanged(resolved);
  }

  void _handleAncestorScroll() {
    if (!_overlayController.isShowing ||
        _layoutOf(context) == _AppEntityLayout.phone ||
        _scrollCheckScheduled) {
      return;
    }
    _scrollCheckScheduled = true;
    final generation = ++_scrollCheckGeneration;
    // Keep the panel state mounted until the post-layout visibility check.
    // Rebuilding the overlay first can remove an off-screen panel before
    // _closePanel has a chance to reset its remote query.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollCheckScheduled = false;
      if (!mounted ||
          !_overlayController.isShowing ||
          generation != _scrollCheckGeneration) {
        return;
      }
      final fieldObject = _fieldKey.currentContext?.findRenderObject();
      if (fieldObject is! RenderBox || !fieldObject.attached) return;
      final fieldRect =
          fieldObject.localToGlobal(Offset.zero) & fieldObject.size;
      RenderObject? searchFrom = fieldObject;
      while (searchFrom != null) {
        final viewport = RenderAbstractViewport.maybeOf(searchFrom);
        if (viewport == null) break;
        final viewportBox = viewport as RenderBox;
        if (!viewportBox.attached) break;
        final viewportRect =
            viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
        if (!viewportRect.overlaps(fieldRect)) {
          _closePanel(null);
          return;
        }
        searchFrom = viewport.parent;
      }
      if (mounted && _overlayController.isShowing) {
        setState(() {
          _scrollRelayout = true;
        });
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _syncPanelLayout(_AppEntityLayout currentLayout) {
    if (!_overlayController.isShowing) return;
    if (_panelOpenLayout != currentLayout) {
      _panelOpenLayout = currentLayout;
      _panelOpenBelow = null;
      _panelShownHeight = null;
    }
  }

  @override
  void didChangeMetrics() {
    final currentLayout = _layoutOf(context);
    _syncPanelLayout(currentLayout);
    if (!_overlayController.isShowing ||
        currentLayout == _AppEntityLayout.phone) {
      return;
    }
    _panelShownHeight = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _overlayController.isShowing) setState(() {});
    });
  }

  bool _containsGlobalPoint(GlobalKey key, Offset point) {
    final renderObject = key.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.attached) return false;
    final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    return rect.contains(point);
  }

  void _handleGlobalPointerEvent(PointerEvent event) {
    if (_quickAddOpen) {
      _outsidePointerDowns.remove(event.pointer);
      return;
    }
    if (!mounted ||
        !_overlayController.isShowing ||
        _layoutOf(context) == _AppEntityLayout.phone) {
      _outsidePointerDowns.remove(event.pointer);
      return;
    }

    if (event is PointerDownEvent) {
      if (_containsGlobalPoint(_fieldKey, event.position) ||
          _containsGlobalPoint(_panelMaterialKey, event.position)) {
        return;
      }
      _outsidePointerDowns[event.pointer] = event.position;
    } else if (event is PointerMoveEvent) {
      final downPosition = _outsidePointerDowns[event.pointer];
      if (downPosition != null &&
          (event.position - downPosition).distance >
              AppEntityPickerTokens.touchSlop) {
        _outsidePointerDowns.remove(event.pointer);
      }
    } else if (event is PointerUpEvent) {
      final outsideTap = _outsidePointerDowns.remove(event.pointer) != null;
      if (outsideTap && _overlayController.isShowing) _closePanel(null);
    } else if (event is PointerCancelEvent) {
      _outsidePointerDowns.remove(event.pointer);
    }
  }

  bool _fieldNeedsEnsureVisible() {
    final fieldObject = _fieldKey.currentContext?.findRenderObject();
    if (fieldObject is! RenderBox || !fieldObject.attached) return false;
    final fieldRect = fieldObject.localToGlobal(Offset.zero) & fieldObject.size;
    RenderObject? searchFrom = fieldObject;
    while (searchFrom != null) {
      final viewport = RenderAbstractViewport.maybeOf(searchFrom);
      if (viewport == null) break;
      final viewportBox = viewport as RenderBox;
      if (!viewportBox.attached) break;
      final viewportRect =
          viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
      if (fieldRect.top < viewportRect.top ||
          fieldRect.bottom > viewportRect.bottom) {
        return true;
      }
      searchFrom = viewport.parent;
    }
    return false;
  }

  double _initialPanelPreferredHeight(BuildContext context) {
    final compactLayout = context.ui.screen.isMobile;
    final multi = widget.selectionMode == AppEntitySelectionMode.multi;
    final largeHeight = AppComponentSize.large.of(context);
    final mediumHeight = AppComponentSize.medium.of(context);
    final chromeRows =
        1 + (compactLayout ? 2 : 1) + (multi ? (compactLayout ? 2 : 1) + 1 : 0);
    final chromeHeight =
        largeHeight * chromeRows +
        context.ui.spacing.md * 2 +
        context.ui.spacing.sm +
        (multi ? context.ui.spacing.sm : 0.0);
    final optionCount = widget.options.length + _extra.value.length;
    final rowCount = math.max(1, math.min(optionCount, 4));
    // A ListTile with a checkbox/subtitle is taller than the medium token.
    final rowHeight = math.max(mediumHeight, largeHeight);
    final selectedHeight = multi && _selected.isNotEmpty ? largeHeight : 0.0;
    return chromeHeight + rowHeight * rowCount + selectedHeight;
  }

  Future<void> _open() async {
    if (!mounted ||
        !widget.enabled ||
        widget.readOnly ||
        _overlayController.isShowing ||
        _opening)
      return;
    _panelPreferredHeight = null;
    _panelShownHeight = null;
    _scrollRelayout = false;
    _panelOpenBelow = null;
    _panelOpenLayout = _layoutOf(context);
    _opening = true;
    try {
      if (_layoutOf(context) != _AppEntityLayout.phone &&
          _fieldNeedsEnsureVisible()) {
        final fieldContext = _fieldKey.currentContext;
        if (fieldContext != null) {
          await Scrollable.ensureVisible(
            fieldContext,
            alignment: 0.1,
            duration: AppMotion.duration(
              context,
              AppMotionDuration.entityPickerPanel,
            ),
            curve: Curves.easeInOut,
          );
        }
      }
      if (!mounted ||
          !widget.enabled ||
          widget.readOnly ||
          _overlayController.isShowing)
        return;
      _panelPreferredHeight = _initialPanelPreferredHeight(context);
      // Ignore the visibility check queued by ensureVisible while opening.
      _scrollCheckGeneration++;
      _overlayController.show();
    } finally {
      _opening = false;
    }
  }

  void _closePanel(List<T>? result) {
    _panelKey.currentState?.resetRemoteSearch();
    _panelOpenBelow = null;
    _panelOpenLayout = null;
    _panelPreferredHeight = null;
    _panelShownHeight = null;
    _scrollRelayout = false;
    _outsidePointerDowns.clear();
    _overlayController.hide();
    if (result != null) _commit(result);
    if (mounted) {
      FocusScope.of(context).requestFocus(
        widget.triggerLabelKey == null ? _fieldFocusNode : _triggerFocusScope,
      );
    }
  }

  Widget _buildOverlayPanel(BuildContext overlayContext) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_layoutOf(context) == _AppEntityLayout.phone) {
            final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
            final topInset = MediaQuery.paddingOf(context).top;
            final availableHeight = math.max(
              0.0,
              constraints.maxHeight - bottomInset,
            );
            // With the keyboard open, 88% of what is left is too short for
            // header + search + list (+ selection bar + footer in multi mode).
            final phoneHeight = bottomInset > 0
                ? math.max(0.0, availableHeight - topInset)
                : availableHeight * AppEntityPickerTokens.phonePanelHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                ModalBarrier(
                  color: context.ui.theme.colors.scrim.withValues(
                    alpha: AppEntityPickerTokens.scrimOpacity,
                  ),
                  dismissible: true,
                  onDismiss: () => _closePanel(null),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: phoneHeight,
                      child: Material(
                        key: _panelMaterialKey,
                        color: context.ui.theme.colors.surface,
                        borderRadius: context.ui.radius.xl,
                        clipBehavior: Clip.antiAlias,
                        child: KeyedSubtree(
                          key: const ValueKey<String>(
                            'app-entity-picker-panel',
                          ),
                          child: SafeArea(
                            top: false,
                            child: Padding(
                              padding: context.ui.padding.all(AppSpacing.md),
                              child: _panel(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final fieldBox =
              _fieldKey.currentContext?.findRenderObject() as RenderBox?;
          // Positioned.fill is laid out in the Overlay stack, so convert
          // the field's global coordinates into that stack's local space.
          final overlayBox =
              Overlay.of(overlayContext).context.findRenderObject()
                  as RenderBox?;
          if (fieldBox == null ||
              !fieldBox.attached ||
              !fieldBox.hasSize ||
              overlayBox == null ||
              !overlayBox.attached ||
              !overlayBox.hasSize ||
              !constraints.maxWidth.isFinite ||
              !constraints.maxHeight.isFinite ||
              constraints.maxWidth <= 0 ||
              constraints.maxHeight <= 0) {
            return const SizedBox.shrink();
          }
          final anchorGlobal = fieldBox.localToGlobal(Offset.zero);
          final anchorTopLeft = overlayBox.globalToLocal(anchorGlobal);
          final anchor = anchorTopLeft & fieldBox.size;
          final anchorIsFinite =
              anchor.left.isFinite &&
              anchor.top.isFinite &&
              anchor.right.isFinite &&
              anchor.bottom.isFinite &&
              anchor.width.isFinite &&
              anchor.height.isFinite &&
              anchor.width >= 0 &&
              anchor.height >= 0;
          if (!anchorIsFinite) return const SizedBox.shrink();

          final margin = context.ui.spacing.sm;
          if (!margin.isFinite || margin < 0) {
            return const SizedBox.shrink();
          }
          final isTablet = _layoutOf(context) == _AppEntityLayout.tablet;
          final maxPanelHeight =
              constraints.maxHeight *
              (isTablet
                  ? AppEntityPickerTokens.tabletPanelHeight
                  : AppEntityPickerTokens.desktopPanelHeight);
          final preferredHeight = _panelPreferredHeight;
          if (!maxPanelHeight.isFinite ||
              preferredHeight == null ||
              !preferredHeight.isFinite ||
              maxPanelHeight <= 0 ||
              preferredHeight <= 0) {
            return const SizedBox.shrink();
          }
          final spaceBelow = constraints.maxHeight - anchor.bottom - margin;
          final spaceAbove = anchor.top - margin;
          if (!spaceBelow.isFinite || !spaceAbove.isFinite) {
            return const SizedBox.shrink();
          }
          // Never size the panel below a usable minimum: the old estimate
          // could produce a panel shorter than its own header + search bar.
          final minPanelHeight = math.min(
            maxPanelHeight,
            AppComponentSize.large.of(context) *
                AppEntityPickerTokens.minPanelRows,
          );
          final targetHeight = preferredHeight
              .clamp(minPanelHeight, maxPanelHeight)
              .toDouble();
          final suggestedOpenBelow =
              spaceBelow >= targetHeight || spaceBelow >= spaceAbove;
          final openBelow = _panelOpenBelow ?? suggestedOpenBelow;
          _panelOpenBelow ??= openBelow;
          final availableHeight = math.max(
            0.0,
            openBelow ? spaceBelow : spaceAbove,
          );
          var height = math.min(targetHeight, availableHeight);
          final scrollRelayout = _scrollRelayout;
          _scrollRelayout = false;
          final shownHeight = _panelShownHeight;
          if (scrollRelayout &&
              shownHeight != null &&
              height < shownHeight - 0.5) {
            // The page scrolled and the panel no longer fits on its side.
            // Close it instead of shrinking it into an overflow. Keep the
            // previous height for this last frame so the panel state stays
            // mounted until _closePanel resets its remote search.
            height = shownHeight;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _overlayController.isShowing) _closePanel(null);
            });
          } else {
            _panelShownHeight = height;
          }
          final availableWidth = math.max(
            0.0,
            constraints.maxWidth - margin * 2,
          );
          final preferredWidth = AppComponentSize.formDialogWidth.of(context);
          final width = math.min(availableWidth, preferredWidth);
          if (!height.isFinite ||
              !width.isFinite ||
              height <= 0 ||
              width <= 0) {
            return const SizedBox.shrink();
          }

          double safePosition(double value) {
            final lower = math.min(margin, constraints.maxWidth);
            final upper = math.max(
              lower,
              math.min(
                constraints.maxWidth,
                constraints.maxWidth - width - margin,
              ),
            );
            final candidate = value.isFinite ? value : lower;
            return candidate.clamp(lower, upper).toDouble();
          }

          final isRtl = Directionality.of(context) == TextDirection.rtl;
          final left = safePosition(anchor.left);
          final right = safePosition(constraints.maxWidth - anchor.right);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                left: isRtl ? null : left,
                right: isRtl ? right : null,
                top: openBelow ? anchor.bottom + context.ui.spacing.xs : null,
                bottom: openBelow
                    ? null
                    : constraints.maxHeight -
                          anchor.top +
                          context.ui.spacing.xs,
                width: width,
                height: height,
                child: TapRegion(
                  groupId: _tapRegionGroup,
                  child: Material(
                    key: _panelMaterialKey,
                    elevation: AppElevation.lg.of(context),
                    color: context.ui.theme.colors.surface,
                    borderRadius: context.ui.radius.xl,
                    clipBehavior: Clip.antiAlias,
                    child: Focus(
                      onKeyEvent: (_, event) {
                        if (event is! KeyDownEvent) {
                          return KeyEventResult.ignored;
                        }
                        if (event.logicalKey == LogicalKeyboardKey.escape) {
                          _closePanel(null);
                          return KeyEventResult.handled;
                        }
                        return _panelKey.currentState?.handleKeyEvent(event) ??
                            KeyEventResult.ignored;
                      },
                      child: KeyedSubtree(
                        key: const ValueKey<String>('app-entity-picker-panel'),
                        child: Padding(
                          padding: context.ui.padding.all(AppSpacing.md),
                          child: _panel(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _panel() {
    return ValueListenableBuilder<AppEntityPicker<T>>(
      valueListenable: _pickerWidget,
      builder: (context, picker, _) => _AppEntityPanel<T>(
        key: _panelKey,
        picker: picker,
        initialSelected: _selected,
        extraOptions: _extra,
        dismissedQuickAddQuery: _dismissedQuickAddQuery,
        filterState: _filterState,
        sortId: _sortId,
        sortDescending: _sortDescending,
        onFilterStateChanged: (value) => _filterState = value,
        onSortChanged: (id, descending) {
          _sortId = id;
          _sortDescending = descending;
        },
        onOptionAdded: (option) {
          final retained = _extra.value
              .where((existing) => existing.value != option.value)
              .toList(growable: false);
          _extra.value = <AppEntityOption<T>>[...retained, option];
        },
        onClose: _closePanel,
        onQuickAddOpenChanged: _handleQuickAddOpenChanged,
        onPreferredHeightChanged: (height) {
          // Grow only: shrinking on every keystroke made the panel jump and
          // left it too short when results were few.
          if (!mounted || height <= (_panelPreferredHeight ?? 0.0)) return;
          _panelPreferredHeight = height;
          if (_overlayController.isShowing) setState(() {});
        },
      ),
    );
  }

  void _handleQuickAddOpenChanged(bool isOpen) {
    if (!mounted) return;
    _quickAddOpen = isOpen;
    if (isOpen) _outsidePointerDowns.clear();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    final interactive = widget.enabled && !widget.readOnly;
    final hasError = widget.errorText != null;

    return OverlayPortal(
      controller: _overlayController,
      overlayChildBuilder: _buildOverlayPanel,
      child: ValueListenableBuilder<List<AppEntityOption<T>>>(
        valueListenable: _extra,
        builder: (context, extra, _) {
          if (widget.triggerLabelKey case final label?) {
            return FocusScope(
              key: _fieldKey,
              node: _triggerFocusScope,
              child: TapRegion(
                groupId: _tapRegionGroup,
                child: AppButton(
                  label,
                  icon: AppIcons.add,
                  size: AppButtonSize.small,
                  onPressed: interactive ? _open : null,
                ),
              ),
            );
          }
          final all = _mergeOptions(widget.options, extra);
          final selected = _selected;
          final canClear =
              interactive && widget.clearable && selected.isNotEmpty;
          return AppFieldShell(
            label: widget.label,
            isRequired: widget.isRequired,
            helperText: widget.helperText,
            errorText: widget.errorText,
            child: TapRegion(
              groupId: _tapRegionGroup,
              child: InkWell(
                key: _fieldKey,
                focusNode: _fieldFocusNode,
                borderRadius: context.ui.radius.md,
                onTap: interactive ? _open : null,
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotionDuration.fast),
                  constraints: BoxConstraints(
                    minHeight: AppFieldShell.boxHeight(context),
                  ),
                  padding: context.ui.padding.directional(
                    start: AppSpacing.smMd,
                    end: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: widget.enabled
                        ? scheme.surface
                        : scheme.surfaceContainerHighest,
                    borderRadius: context.ui.radius.md,
                    border: Border.all(
                      color: hasError ? scheme.error : scheme.outline,
                      width:
                          (hasError
                                  ? AppBorderWidth.thick
                                  : AppBorderWidth.thin)
                              .of(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _valueView(context, all, scheme)),
                      if (widget.isLoading)
                        Padding(
                          padding: context.ui.padding.directional(
                            end: AppSpacing.xs,
                          ),
                          child: const AppLoadingIndicator(),
                        ),
                      if (canClear)
                        AppIconButton(
                          AppIcons.close,
                          tooltipKey: CatalogUiKeys.clearSelection,
                          onPressed: () => _commit(<T>[]),
                        ),
                      if (interactive)
                        AppIcon(
                          AppIcons.expand,
                          color: scheme.onSurfaceVariant,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _valueView(
    BuildContext context,
    List<AppEntityOption<T>> all,
    ColorScheme scheme,
  ) {
    final selected = _selected;
    if (selected.isEmpty) {
      return Text(
        widget.hint ?? CatalogUiKeys.chooseOption.tr(context: context),
        style: context.ui.text
            .of(AppTextType.bodyLarge)
            .copyWith(color: scheme.onSurfaceVariant),
        overflow: TextOverflow.ellipsis,
      );
    }
    if (widget.selectionMode == AppEntitySelectionMode.single) {
      final option = _findOption(selected.first, all);
      final inactiveLabel = widget.inactiveItemLabelKey?.tr(context: context);
      final suffix = option != null && !option.isActive && inactiveLabel != null
          ? ' · $inactiveLabel'
          : '';
      final label =
          '${option?.label ?? widget.unknownItemLabel ?? CommonKeys.noValue.tr(context: context)}$suffix';
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (option?.leading != null) ...[
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: widget.valueLeadingSize ?? context.ui.icon.sm,
                child: option!.leading,
              ),
            ),
            SizedBox(width: context.ui.spacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: context.ui.text.of(AppTextType.bodyLarge),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (option?.trailing != null)
            ExcludeSemantics(
              child: SizedBox(
                width: context.ui.icon.sm,
                height: context.ui.icon.sm,
                child: option!.trailing,
              ),
            ),
        ],
      );
    }
    final selectedOptions = <AppEntityOption<T>>[
      for (final v in selected)
        _findOption(v, all) ??
            AppEntityOption<T>(
              value: v,
              label:
                  widget.unknownItemLabel ??
                  CommonKeys.noValue.tr(context: context),
            ),
    ];
    if (widget.singleLine) {
      final names = selectedOptions.map((option) => option.label).join(' · ');
      return Text(
        '${selected.length} ${CatalogUiKeys.selected.tr(context: context)} · $names',
        style: context.ui.text.of(AppTextType.bodyMedium),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    final rest = selectedOptions.length - 2;
    return Wrap(
      spacing: context.ui.spacing.xs,
      runSpacing: context.ui.spacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${selected.length} ${CatalogUiKeys.selected.tr(context: context)}',
          style: context.ui.text
              .of(AppTextType.labelLarge)
              .copyWith(color: scheme.primary),
        ),
        for (final option in selectedOptions.take(2))
          _MiniChip(
            label: option.label,
            leading: option.leading,
            trailing: option.trailing,
            leadingSize: widget.valueLeadingSize,
          ),
        if (rest > 0) _MiniChip(label: '+$rest'),
      ],
    );
  }
}

/// لوحة الاختيار: البحث والفلاتر والترتيب والقائمة وشريط الاختيارات.
