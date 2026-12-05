part of 'app_lookup_picker.dart';

class _AppLookupPickerState<T extends Object>
    extends State<AppLookupPicker<T>> {
  static const _mobileSheetHeightFactor = 0.9;
  final _triggerKey = GlobalKey();
  final _layerLink = LayerLink();
  OverlayEntry? _entry;
  ScrollPosition? _scrollPosition;
  late final TextEditingController _summaryController;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _summaryController.text = widget.displaySummary(context);
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _scrollPosition) {
      _scrollPosition?.removeListener(_handleScroll);
      _scrollPosition = position;
      _scrollPosition?.addListener(_handleScroll);
    }
  }

  @override
  void didUpdateWidget(covariant AppLookupPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedValues != widget.selectedValues ||
        oldWidget.options != widget.options ||
        oldWidget.selectedItems != widget.selectedItems) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _summaryController.text = widget.displaySummary(context);
        _entry?.markNeedsBuild();
      });
    }
    if (!widget.enabled || widget.readOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _closePanel();
      });
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_handleScroll);
    _closePanel();
    _summaryController.dispose();
    super.dispose();
  }

  Future<void> _openPanel() async {
    if (!widget.enabled || widget.readOnly || _entry != null) return;
    if (ScreenEngine.isMobile(context)) {
      final result = await showModalBottomSheet<Set<T>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheetContext) => FractionallySizedBox(
          heightFactor: _mobileSheetHeightFactor,
          child: AppLookupMultiPanel<T>(
            options: widget.options,
            selectedItems: widget.selectedItems,
            selectedValues: widget.selectedValues,
            optionLabel: widget.optionLabel,
            optionSubtitle: widget.optionSubtitle,
            onQueryChanged: widget.onQueryChanged,
            filterLocally: widget.filterLocally,
            loading: widget.loading,
            errorKey: widget.errorKey,
            emptyKey: widget.emptyKey,
            maxSelected: widget.maxSelected,
            onRetry: widget.onRetry,
            onCancel: () => Navigator.of(sheetContext).pop(),
            onDone: (values) => Navigator.of(sheetContext).pop(values),
          ),
        ),
      );
      if (result != null) widget.onMultiChanged?.call(result);
      return;
    }
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return;
    final entry = OverlayEntry(
      builder: (overlayContext) {
        final trigger =
            _triggerKey.currentContext?.findRenderObject() as RenderBox?;
        if (trigger == null || !trigger.attached) {
          return const SizedBox.shrink();
        }
        final screenHeight = MediaQuery.sizeOf(overlayContext).height;
        final top = trigger.localToGlobal(Offset.zero).dy;
        final bottom = top + trigger.size.height;
        final below = screenHeight - bottom;
        final above = top;
        final preferredHeight = SearchableDropdownStyle(
          overlayContext,
        ).maxPanelHeight;
        final showAbove = below < preferredHeight && above > below;
        final direction = Directionality.of(overlayContext);
        final availableHeight = (showAbove ? above : below)
            .clamp(0.0, screenHeight)
            .toDouble();
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closePanel,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              targetAnchor:
                  (showAbove
                          ? AlignmentDirectional.topStart
                          : AlignmentDirectional.bottomStart)
                      .resolve(direction),
              followerAnchor:
                  (showAbove
                          ? AlignmentDirectional.bottomStart
                          : AlignmentDirectional.topStart)
                      .resolve(direction),
              offset: Offset(
                0,
                showAbove ? -context.ui.spacing.xs : context.ui.spacing.xs,
              ),
              child: Material(
                elevation: context.ui.shadow.md,
                borderRadius: BorderRadius.circular(AppRadius.md.of(context)),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: trigger.size.width,
                    maxWidth: trigger.size.width,
                    maxHeight: availableHeight,
                  ),
                  child: AppLookupMultiPanel<T>(
                    options: widget.options,
                    selectedItems: widget.selectedItems,
                    selectedValues: widget.selectedValues,
                    optionLabel: widget.optionLabel,
                    optionSubtitle: widget.optionSubtitle,
                    onQueryChanged: widget.onQueryChanged,
                    filterLocally: widget.filterLocally,
                    loading: widget.loading,
                    errorKey: widget.errorKey,
                    emptyKey: widget.emptyKey,
                    maxSelected: widget.maxSelected,
                    onRetry: widget.onRetry,
                    onCancel: _closePanel,
                    onDone: (values) {
                      widget.onMultiChanged?.call(values);
                      _closePanel();
                    },
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    _entry = entry;
    Overlay.of(context).insert(entry);
  }

  void _closePanel() {
    debugPrint(
      '[picker] closePanel entry=${_entry != null}\n${StackTrace.current}',
    );
    _entry?.remove();
    _entry = null;
  }

  void _handleScroll() {
    if (_entry == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _entry == null) return;
      final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) {
        _closePanel();
        return;
      }
      final triggerRect = box.localToGlobal(Offset.zero) & box.size;
      final viewport = _scrollPosition == null
          ? null
          : RenderAbstractViewport.of(box);
      if (viewport case final RenderBox viewportBox) {
        final viewportRect =
            viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
        if (!triggerRect.overlaps(viewportRect)) {
          _closePanel();
          return;
        }
      }
      final screen = Offset.zero & MediaQuery.sizeOf(context);
      if (!triggerRect.overlaps(screen)) {
        _closePanel();
      } else {
        _entry?.markNeedsBuild();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mode == AppLookupSelectionMode.single) {
      return SearchableDropdown<T>(
        options: widget.options,
        labelKey: widget.labelKey,
        optionLabel: widget.optionLabel,
        optionSubtitle: widget.optionSubtitle,
        value: widget.value,
        onChanged: widget.onChanged ?? (_) {},
        onQueryChanged: widget.onQueryChanged,
        filterLocally: widget.filterLocally,
        loading: widget.loading,
        errorKey: widget.errorKey,
        emptyKey: widget.emptyKey,
        clearable: widget.clearable,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        onRetry: widget.onRetry,
        onAddNew: widget.onAddNew,
        showAllOption: false,
      );
    }
    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        key: _triggerKey,
        child: Semantics(
          button: true,
          enabled: widget.enabled && !widget.readOnly,
          label: widget.labelKey.tr(context: context),
          value: widget.displaySummary(context),
          child: InkWell(
            onTap: _openPanel,
            borderRadius: BorderRadius.circular(AppRadius.sm.of(context)),
            child: IgnorePointer(
              child: AppTextField(
                controller: _summaryController,
                labelKey: widget.labelKey,
                readOnly: true,
                enabled: widget.enabled,
                suffix: const AppIcon(AppIcons.expand),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
