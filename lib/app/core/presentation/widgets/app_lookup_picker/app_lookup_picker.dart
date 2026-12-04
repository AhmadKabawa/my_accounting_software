import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/catalog_ui_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/app_enums.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

enum AppLookupSelectionMode { single, multiple }

/// Controlled lookup field. Multiple selection is staged until Done.
class AppLookupPicker<T extends Object> extends StatefulWidget {
  const AppLookupPicker({
    super.key,
    required this.options,
    required this.labelKey,
    required this.optionLabel,
    required this.mode,
    this.value,
    this.selectedValues = const {},
    this.selectedItems = const [],
    this.onChanged,
    this.onMultiChanged,
    this.optionSubtitle,
    this.onQueryChanged,
    this.filterLocally = false,
    this.loading = false,
    this.errorKey,
    this.enabled = true,
    this.readOnly = false,
    this.maxSelected,
    this.onRetry,
    this.onAddNew,
  });

  final List<T> options;
  final AppKey labelKey;
  final String Function(T) optionLabel;
  final String? Function(T)? optionSubtitle;
  final AppLookupSelectionMode mode;
  final T? value;
  final Set<T> selectedValues;
  final List<T> selectedItems;
  final ValueChanged<T?>? onChanged;
  final ValueChanged<Set<T>>? onMultiChanged;
  final ValueChanged<String>? onQueryChanged;
  final bool filterLocally;
  final bool loading;
  final AppKey? errorKey;
  final bool enabled;
  final bool readOnly;
  final int? maxSelected;
  final VoidCallback? onRetry;
  final WidgetBuilder? onAddNew;

  @override
  State<AppLookupPicker<T>> createState() => _AppLookupPickerState<T>();
}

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
          child: _AppLookupMultiPanel<T>(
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
    final maxHeight = (screenHeight * 0.65).clamp(240.0, 520.0);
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
                child: _AppLookupMultiPanel<T>(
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

class _AppLookupMultiPanel<T extends Object> extends StatefulWidget {
  const _AppLookupMultiPanel({
    required this.options,
    required this.selectedItems,
    required this.selectedValues,
    required this.optionLabel,
    required this.optionSubtitle,
    required this.onQueryChanged,
    required this.filterLocally,
    required this.loading,
    required this.errorKey,
    required this.maxSelected,
    required this.onRetry,
    required this.addAction,
    required this.onCancel,
    required this.onDone,
  });

  final List<T> options;
  final List<T> selectedItems;
  final Set<T> selectedValues;
  final String Function(T) optionLabel;
  final String? Function(T)? optionSubtitle;
  final ValueChanged<String>? onQueryChanged;
  final bool filterLocally;
  final bool loading;
  final AppKey? errorKey;
  final int? maxSelected;
  final VoidCallback? onRetry;
  final WidgetBuilder? addAction;
  final VoidCallback onCancel;
  final ValueChanged<Set<T>> onDone;

  @override
  State<_AppLookupMultiPanel<T>> createState() => _AppLookupMultiPanelState<T>();
}

class _AppLookupMultiPanelState<T extends Object>
    extends State<_AppLookupMultiPanel<T>> {
  late final TextEditingController _search = TextEditingController();
  late final Set<T> _draft = {...widget.selectedValues};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final selected = <T>[
      ...widget.selectedItems.where(_draft.contains),
      ...widget.options.where(_draft.contains),
    ].toSet().toList(growable: false);
    final unselected = widget.options.where((item) {
      if (_draft.contains(item)) return false;
      if (!widget.filterLocally || query.isEmpty) return true;
      return widget.optionLabel(item).toLowerCase().contains(query) ||
          (widget.optionSubtitle?.call(item)?.toLowerCase().contains(query) ??
              false);
    }).toList(growable: false);
    final items = [...selected, ...unselected];

    return Padding(
      padding: context.ui.padding.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText.raw(
                  '${CatalogUiKeys.selected.tr(context: context)}: ${_draft.length}',
                  type: AppTextType.titleSmall,
                ),
              ),
              AppButton(
                CatalogUiKeys.clearAll,
                size: AppButtonSize.small,
                variant: AppButtonVariant.text,
                onPressed: _draft.isEmpty
                    ? null
                    : () => setState(_draft.clear),
              ),
            ],
          ),
          SizedBox(height: context.ui.spacing.sm),
          AppTextField(
            controller: _search,
            labelKey: CatalogUiKeys.search,
            prefixIcon: AppIcons.search,
            onChanged: (value) {
              widget.onQueryChanged?.call(value);
              setState(() {});
            },
          ),
          if (widget.addAction != null) widget.addAction!(context),
          SizedBox(height: context.ui.spacing.sm),
          if (widget.errorKey != null)
            InlineBanner(
              messageKey: widget.errorKey!,
              variant: InlineBannerVariant.error,
            ),
          if (widget.loading) const AppSkeleton.block(),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = _draft.contains(item);
                final limit = widget.maxSelected;
                final disabled = !isSelected &&
                    limit != null &&
                    _draft.length >= limit;
                return CheckboxListTile(
                  value: isSelected,
                  onChanged: disabled
                      ? null
                      : (value) => setState(() {
                          if (value ?? false) _draft.add(item);
                          else _draft.remove(item);
                        }),
                  title: AppText.raw(widget.optionLabel(item)),
                  subtitle: widget.optionSubtitle?.call(item) == null
                      ? null
                      : AppText.raw(widget.optionSubtitle!(item)!),
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AppButton(
                CatalogUiKeys.cancel,
                size: AppButtonSize.small,
                variant: AppButtonVariant.ghost,
                onPressed: widget.onCancel,
              ),
              SizedBox(width: context.ui.spacing.sm),
              AppButton(
                CatalogUiKeys.done,
                size: AppButtonSize.small,
                onPressed: () => widget.onDone(_draft),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
