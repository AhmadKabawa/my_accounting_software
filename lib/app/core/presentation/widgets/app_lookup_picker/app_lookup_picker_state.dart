part of 'app_lookup_picker.dart';

class _AppLookupPickerState<T extends Object> extends State<AppLookupPicker<T>> {
  final _triggerKey = GlobalKey();
  final _layerLink = LayerLink();
  OverlayEntry? _entry;
  late final TextEditingController _summaryController;

  @override
  void initState() {
    super.initState();
    _summaryController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _summaryController.text = _summary;
  }

  @override
  void didUpdateWidget(covariant AppLookupPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedValues != widget.selectedValues ||
        oldWidget.options != widget.options ||
        oldWidget.selectedItems != widget.selectedItems) {
      _summaryController.text = _summary;
      _entry?.markNeedsBuild();
    }
  }

  String get _summary {
    final selected = <T>[
      ...widget.selectedItems,
      ...widget.options.where(widget.selectedValues.contains),
    ];
    final unique = selected.toSet().toList(growable: false);
    final names = unique.take(2).map(widget.optionLabel).join('، ');
    final remaining = unique.length - 2;
    final suffix = remaining > 0 ? ' +$remaining' : '';
    return '${CatalogUiKeys.selected.tr(context: context)}: ${unique.length}'
        '${names.isEmpty ? '' : ' · $names$suffix'}';
  }

  @override
  void dispose() {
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
          heightFactor: 0.9,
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
            maxSelected: widget.maxSelected,
            onRetry: widget.onRetry,
            addAction: widget.onAddNew,
            onCancel: () => Navigator.of(sheetContext).pop(),
            onDone: (values) => Navigator.of(sheetContext).pop(values),
          ),
        ),
      );
      if (result != null) widget.onMultiChanged?.call(result);
      return;
    }
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final height = box.size.height;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final maxHeight = (screenHeight * 0.65).clamp(240.0, 520.0).toDouble();
    final showAbove = screenHeight - top - height < maxHeight && top > maxHeight;
    final entry = OverlayEntry(
      builder: (overlayContext) => Stack(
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
            targetAnchor: showAbove
                ? AlignmentDirectional.topStart
                : AlignmentDirectional.bottomStart,
            followerAnchor: showAbove
                ? AlignmentDirectional.bottomStart
                : AlignmentDirectional.topStart,
            offset: Offset(0, showAbove ? -4 : 4),
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(AppRadius.md.of(context)),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: box.size.width,
                height: maxHeight,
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
                  maxSelected: widget.maxSelected,
                  onRetry: widget.onRetry,
                  addAction: widget.onAddNew,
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
      ),
    );
    _entry = entry;
    Overlay.of(context).insert(entry);
  }

  void _closePanel() {
    _entry?.remove();
    _entry = null;
  }

  bool _onScroll(ScrollNotification notification) {
    if (_entry == null) return false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _entry == null) return;
      final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) {
        _closePanel();
        return;
      }
      final top = box.localToGlobal(Offset.zero).dy;
      final bottom = top + box.size.height;
      final height = MediaQuery.sizeOf(context).height;
      if (bottom <= 0 || top >= height) _closePanel();
      else _entry?.markNeedsBuild();
    });
    return false;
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
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        onRetry: widget.onRetry,
        onAddNew: widget.onAddNew,
        mode: SearchableDropdownMode.panel,
        showAllOption: false,
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CompositedTransformTarget(
        link: _layerLink,
        child: Container(
          key: _triggerKey,
          child: Semantics(
            button: true,
            enabled: widget.enabled && !widget.readOnly,
            label: widget.labelKey.tr(context: context),
            value: _summary,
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
      ),
    );
  }
}
