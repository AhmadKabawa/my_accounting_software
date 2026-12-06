import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/foundation/text/catalog_name_normalizer.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/message_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';

/// طريقة الاختيار.
enum AppEntitySelectionMode { single, multi }

/// اتجاه ترتيب نتائج الاختيار.
enum AppEntitySortDirection { ascending, descending }

typedef AppEntityQueryChanged =
    void Function(
      String query,
      Map<String, Set<String>> filters,
      String? sortId,
      AppEntitySortDirection direction,
    );

enum _AppEntityLayout { phone, tablet, desktop }

/// عنصر قابل للاختيار.
class AppEntityOption<T> {
  const AppEntityOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.code,
    this.isActive = true,
    this.keywords = const <String>[],
    this.data,
  });

  final T value;
  final String label;
  final String? subtitle;
  final String? code;

  /// العنصر غير الفعال يبقى ظاهراً لمن اختاره سابقاً، ولا يُضاف من جديد.
  final bool isActive;

  /// كلمات بديلة تدخل في البحث.
  final List<String> keywords;

  /// البيانات الأصلية للكيان، لاستخدامها في الفلاتر دون تحليل النص المعروض.
  final Object? data;
}

/// قيمة واحدة داخل فلتر. يطابق العنصر إذا تحقق [matches].
class AppEntityFilterValue<T> {
  const AppEntityFilterValue({
    required this.id,
    required this.label,
    required this.matches,
  });

  final String id;
  final String label;
  final bool Function(AppEntityOption<T> option) matches;
}

/// فلتر. داخل الفلتر الواحد: OR بين القيم. بين الفلاتر: AND.
class AppEntityFilter<T> {
  const AppEntityFilter({
    required this.id,
    required this.label,
    required this.values,
  });

  final String id;
  final String label;
  final List<AppEntityFilterValue<T>> values;
}

/// معيار ترتيب.
class AppEntitySort<T> {
  const AppEntitySort({
    required this.id,
    required this.label,
    required this.compare,
  });

  final String id;
  final String label;
  final int Function(AppEntityOption<T> a, AppEntityOption<T> b) compare;
}

/// الإضافة السريعة. الميزة المالكة تفتح الحوار وتعيد العنصر الجديد.
class AppEntityQuickAdd<T> {
  const AppEntityQuickAdd({required this.label, required this.onAdd});

  /// مثال: «إضافة ماركة».
  final String label;

  /// يستقبل الاسم المكتوب في البحث، ويعيد العنصر الجديد أو null عند الإلغاء.
  final Future<AppEntityOption<T>?> Function(BuildContext context, String name)
  onAdd;
}

/// مكوّن اختيار الكيانات الموحد.
///
/// القيم الافتراضية: إذا كانت الاختيارات فارغة وفيه [defaultValues]،
/// يُعاد الاختيار إليها عند المسح أو عند تأكيد قائمة فارغة.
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
    this.searchDebounce = const Duration(milliseconds: 300),
    this.unknownItemLabel,
    this.inactiveItemLabelKey,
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
  final List<AppEntityFilter<T>>? filters;
  final List<AppEntitySort<T>>? sorts;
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

  @override
  State<AppEntityPicker<T>> createState() => _AppEntityPickerState<T>();
}

class _AppEntityPickerState<T> extends State<AppEntityPicker<T>>
    with WidgetsBindingObserver {
  final GlobalKey _fieldKey = GlobalKey();
  final FocusNode _fieldFocusNode = FocusNode(
    debugLabel: 'AppEntityPicker field',
  );
  final OverlayPortalController _overlayController = OverlayPortalController();
  final Object _tapRegionGroup = Object();
  final GlobalKey<_AppEntityPanelState<T>> _panelKey =
      GlobalKey<_AppEntityPanelState<T>>();
  final GlobalKey _panelMaterialKey = GlobalKey(
    debugLabel: 'app-entity-picker-panel',
  );
  final ValueNotifier<List<AppEntityOption<T>>> _extra =
      ValueNotifier<List<AppEntityOption<T>>>(<AppEntityOption<T>>[]);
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
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
          ),
        );
      }
    });
  }

  @override
  void didUpdateWidget(covariant AppEntityPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    _extra.dispose();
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
    // Rebuild the portal immediately: addPostFrameCallback alone does not
    // schedule a frame for a jumpTo-driven scroll, so the overlay can remain
    // at its old global position while the anchor has already moved.
    setState(() {});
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
    });
  }

  void _syncPanelLayout(_AppEntityLayout currentLayout) {
    if (!_overlayController.isShowing) return;
    if (_panelOpenLayout != currentLayout) {
      _panelOpenLayout = currentLayout;
      _panelOpenBelow = null;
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
          (event.position - downPosition).distance > kTouchSlop) {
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
      if (fieldRect.top < viewportRect.top ||
          fieldRect.bottom > viewportRect.bottom) {
        return true;
      }
      searchFrom = viewport.parent;
    }
    return false;
  }

  Future<void> _open() async {
    if (!mounted || _overlayController.isShowing || _opening) return;
    _panelPreferredHeight = null;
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
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
          );
        }
      }
      if (!mounted || _overlayController.isShowing) return;
      // Ignore the visibility check queued by ensureVisible while opening.
      _scrollCheckGeneration++;
      _overlayController.show();
    } finally {
      _opening = false;
    }
  }

  void _closePanel(List<T>? result) {
    _panelOpenBelow = null;
    _panelOpenLayout = null;
    _panelPreferredHeight = null;
    _outsidePointerDowns.clear();
    _overlayController.hide();
    if (result != null) _commit(result);
    if (mounted) {
      FocusScope.of(context).requestFocus(_fieldFocusNode);
    }
  }

  Widget _buildOverlayPanel(BuildContext overlayContext) {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (_layoutOf(context) == _AppEntityLayout.phone) {
            final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
            final availableHeight = math.max(
              0.0,
              constraints.maxHeight - bottomInset,
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                ModalBarrier(
                  color: context.ui.theme.colors.scrim.withValues(alpha: 0.32),
                  dismissible: true,
                  onDismiss: () => _closePanel(null),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: availableHeight * 0.88,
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
              overlayBox == null ||
              !overlayBox.attached) {
            return const SizedBox.shrink();
          }
          final anchorGlobal = fieldBox.localToGlobal(Offset.zero);
          final anchorTopLeft = overlayBox.globalToLocal(anchorGlobal);
          final anchor = anchorTopLeft & fieldBox.size;
          final margin = context.ui.spacing.sm;
          final isTablet = _layoutOf(context) == _AppEntityLayout.tablet;
          final maxPanelHeight =
              constraints.maxHeight * (isTablet ? 0.60 : 0.72);
          final preferredHeight =
              _panelPreferredHeight ?? AppComponentSize.large.of(context) * 6;
          final spaceBelow = constraints.maxHeight - anchor.bottom - margin;
          final spaceAbove = anchor.top - margin;
          final suggestedOpenBelow =
              spaceBelow >= preferredHeight || spaceBelow >= spaceAbove;
          final openBelow = _panelOpenBelow ?? suggestedOpenBelow;
          _panelOpenBelow ??= openBelow;
          final availableHeight = math.max(
            0.0,
            openBelow ? spaceBelow : spaceAbove,
          );
          final height = math.min(
            math.min(maxPanelHeight, preferredHeight),
            availableHeight,
          );
          final availableWidth = math.max(
            0.0,
            constraints.maxWidth - margin * 2,
          );
          final preferredWidth = AppComponentSize.formDialogWidth.of(context);
          final width = math.min(availableWidth, preferredWidth);
          final isRtl = Directionality.of(context) == TextDirection.rtl;
          final left = anchor.left
              .clamp(margin, constraints.maxWidth - width - margin)
              .toDouble();
          final right = (constraints.maxWidth - anchor.right)
              .clamp(margin, constraints.maxWidth - width - margin)
              .toDouble();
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
        filterState: _filterState,
        sortId: _sortId,
        sortDescending: _sortDescending,
        onFilterStateChanged: (value) => _filterState = value,
        onSortChanged: (id, descending) {
          _sortId = id;
          _sortDescending = descending;
        },
        onOptionAdded: (option) {
          _extra.value = <AppEntityOption<T>>[..._extra.value, option];
        },
        onClose: _closePanel,
        onQuickAddOpenChanged: _handleQuickAddOpenChanged,
        onPreferredHeightChanged: (height) {
          if (!mounted || _panelPreferredHeight == height) return;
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
          final all = _mergeOptions(widget.options, extra);
          final selected = _selected;
          final canClear =
              interactive && widget.clearable && selected.isNotEmpty;
          final label = widget.label == null
              ? null
              : (widget.isRequired ? '${widget.label} *' : widget.label!);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Padding(
                  padding: context.ui.padding.only(bottom: AppSpacing.xs),
                  child: Text(
                    label,
                    style: context.ui.text.of(AppTextType.labelLarge),
                  ),
                ),
              TapRegion(
                groupId: _tapRegionGroup,
                child: InkWell(
                  key: _fieldKey,
                  focusNode: _fieldFocusNode,
                  borderRadius: context.ui.radius.md,
                  onTap: interactive ? _open : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    constraints: AppComponentSize.large.constraints(
                      context,
                      isWidth: false,
                    ),
                    padding: context.ui.padding.directional(
                      start: AppSpacing.smMd,
                      end: AppSpacing.xs,
                      top: AppSpacing.xs,
                      bottom: AppSpacing.xs,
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
                            child: SizedBox(
                              width: context.ui.icon.size(AppIconSize.sm),
                              height: context.ui.icon.size(AppIconSize.sm),
                              child: CircularProgressIndicator(
                                strokeWidth: AppBorderWidth.thick.of(context),
                              ),
                            ),
                          ),
                        if (canClear)
                          IconButton(
                            tooltip: CatalogUiKeys.clearSearch.tr(
                              context: context,
                            ),
                            icon: const AppIcon(AppIcons.close),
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
              if (hasError || widget.helperText != null)
                Padding(
                  padding: context.ui.padding.directional(
                    start: AppSpacing.smMd,
                    top: AppSpacing.xs,
                  ),
                  child: Text(
                    widget.errorText ?? widget.helperText!,
                    style: context.ui.text
                        .of(AppTextType.bodySmall)
                        .copyWith(
                          color: hasError
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                        ),
                  ),
                ),
            ],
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
      return Text(
        '${option?.label ?? widget.unknownItemLabel ?? CommonKeys.noValue.tr(context: context)}$suffix',
        style: context.ui.text.of(AppTextType.bodyLarge),
        overflow: TextOverflow.ellipsis,
      );
    }
    final labels = <String>[
      for (final v in selected)
        _findOption(v, all)?.label ??
            widget.unknownItemLabel ??
            CommonKeys.noValue.tr(context: context),
    ];
    final rest = labels.length - 2;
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
        for (final l in labels.take(2)) _MiniChip(label: l),
        if (rest > 0) _MiniChip(label: '+$rest'),
      ],
    );
  }
}

/// لوحة الاختيار: البحث والفلاتر والترتيب والقائمة وشريط الاختيارات.
class _AppEntityPanel<T> extends StatefulWidget {
  const _AppEntityPanel({
    super.key,
    required this.picker,
    required this.initialSelected,
    required this.extraOptions,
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

  double get preferredHeight {
    final rowCount = math.min(_keyboardOptions.length, 4);
    final chromeRows = _multi ? 4 : 3;
    final chromeHeight =
        AppComponentSize.large.of(context) * chromeRows +
        context.ui.spacing.md * 2;
    final rowsHeight = AppComponentSize.medium.of(context) * rowCount;
    final selectedHeight = _multi && _draft.isNotEmpty
        ? AppComponentSize.medium.of(context) * 2
        : 0.0;
    return chromeHeight + rowsHeight + selectedHeight;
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
        final nextPreferredHeight = preferredHeight;
        if (_reportedPreferredHeight != nextPreferredHeight) {
          _reportedPreferredHeight = nextPreferredHeight;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _reportedPreferredHeight == nextPreferredHeight) {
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
              preferredHeight - constraints.maxHeight - panelPadding,
            );
            final maxSelectionHeight = math.max(
              0.0,
              selectionHeight - overflow,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(),
                _toolbar(),
                if (_filtersOpen) _filtersSection(),
                if (_multi)
                  _selectionBar(
                    all,
                    visible,
                    maxSelectionHeight: maxSelectionHeight,
                  ),
                Expanded(child: _body(all, visible)),
                if (_multi) _footer(),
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
        IconButton(
          tooltip: MessageKeys.close.tr(context: context),
          icon: const AppIcon(AppIcons.close),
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
            : IconButton(
                tooltip: CatalogUiKeys.clearSelection.tr(context: context),
                icon: const AppIcon(AppIcons.close),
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
            onPressed: _quickAddBusy ? null : _quickAdd,
          ),
        ),
      if (filters.isNotEmpty)
        Badge(
          isLabelVisible: active > 0,
          label: Text('$active'),
          child: IconButton(
            tooltip: CatalogUiKeys.filters.tr(context: context),
            isSelected: _filtersOpen,
            icon: const AppIcon(AppIcons.filter),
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
        IconButton(
          tooltip: CatalogUiKeys.sortDirection.tr(context: context),
          icon: AppIcon(
            _sortDescending ? AppIcons.sortDescending : AppIcons.sortAscending,
          ),
          onPressed: _toggleDirection,
        ),
    ];

    return Padding(
      padding: context.ui.padding.only(bottom: AppSpacing.sm),
      child: context.ui.screen.isMobile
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
          onPressed: () => _selectVisible(visible),
          child: Text(
            '${CatalogUiKeys.selectPage.tr(context: context)} ($selectableVisible)',
          ),
        ),
      if (_draft.isNotEmpty)
        TextButton(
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

  Widget _body(List<AppEntityOption<T>> all, List<AppEntityOption<T>> visible) {
    final trimmed = _query.trim();
    final canAddNew =
        _canQuickAdd &&
        trimmed.isNotEmpty &&
        !all.any((o) => _normalize(o.label) == _normalize(trimmed));
    if (all.isEmpty && !canAddNew) {
      if (_picker.isLoading) {
        return const Center(child: CircularProgressIndicator());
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

    if (visible.isEmpty && !canAddNew) {
      return _StatusView(message: CatalogUiKeys.noOptions.tr(context: context));
    }

    final count = visible.length + (canAddNew ? 1 : 0);
    final picker = _picker;
    return NotificationListener<ScrollNotification>(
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
        itemCount: count + (picker.isLoading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index < visible.length) {
            return _optionRow(visible[index], index);
          }
          if (index < count) return _addNewRow(trimmed);
          return Padding(
            padding: context.ui.padding.all(AppSpacing.smMd),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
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
      leading: single
          ? (selected
                ? const AppIcon(AppIcons.check, tone: AppIconTone.primary)
                : null)
          : IgnorePointer(
              child: Checkbox(
                value: selected,
                onChanged: disabled ? null : (_) {},
              ),
            ),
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
      trailing: o.isActive || _picker.inactiveItemLabelKey == null
          ? null
          : Text(
              _picker.inactiveItemLabelKey!.tr(context: context),
              style: context.ui.text
                  .of(AppTextType.labelSmall)
                  .copyWith(color: scheme.error),
            ),
    );
  }

  Widget _addNewRow(String name) {
    return ListTile(
      leading: const AppIcon(AppIcons.add),
      title: Text('${_picker.quickAdd!.label}: $name'),
      onTap: _quickAdd,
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

      widget.onOptionAdded(created);
      if (!_multi) {
        widget.onClose(<T>[created.value]);
        return;
      }
      if (!_maxReached) {
        setState(() => _draft = [..._draft, created.value]);
      }
      _clearQuery();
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

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    return Container(
      padding: context.ui.padding.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: context.ui.radius.sm,
      ),
      child: Text(
        label,
        style: context.ui.text.of(AppTextType.labelMedium),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = context.ui.theme.colors;
    return Center(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.ui.text
                  .of(AppTextType.bodyMedium)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
            if (actionLabel != null && onAction != null) ...[
              SizedBox(height: context.ui.spacing.smMd),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tablet and desktop use a non-modal OverlayPortal anchored to the field.

_AppEntityLayout _layoutOf(BuildContext context) {
  return switch (context.ui.screen.type) {
    ScreenType.mobile => _AppEntityLayout.phone,
    ScreenType.tablet => _AppEntityLayout.tablet,
    ScreenType.desktop => _AppEntityLayout.desktop,
  };
}

List<AppEntityOption<V>> _mergeOptions<V>(
  List<AppEntityOption<V>> base,
  List<AppEntityOption<V>> extra,
) {
  final values = <V>{};
  final list = <AppEntityOption<V>>[];
  for (final option in base) {
    if (values.add(option.value)) list.add(option);
  }
  for (final option in extra) {
    if (values.add(option.value)) list.add(option);
  }
  return list;
}

AppEntityOption<V>? _findOption<V>(V value, List<AppEntityOption<V>> all) {
  for (final o in all) {
    if (o.value == value) return o;
  }
  return null;
}

bool _sameValues<V>(List<V> a, List<V> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

String _normalize(String input) => CatalogNameNormalizer.normalize(input);

/// 0 تطابق كامل، 1 بداية، 2 جزء من الاسم، 3 جزء من الكود، 4 لا تطابق في الحقول الأساسية.
int _matchScore<V>(AppEntityOption<V> o, String q) {
  final label = _normalize(o.label);
  final code = _normalize(o.code ?? '');
  if (label == q || code == q) return 0;
  if (label.startsWith(q) || code.startsWith(q)) return 1;
  if (label.contains(q)) return 2;
  if (code.contains(q)) return 3;
  return 4;
}

bool _matchesQuery<V>(AppEntityOption<V> o, String q) {
  if (_matchScore(o, q) < 4) return true;
  if (_normalize(o.subtitle ?? '').contains(q)) return true;
  return o.keywords.any((k) => _normalize(k).contains(q));
}
