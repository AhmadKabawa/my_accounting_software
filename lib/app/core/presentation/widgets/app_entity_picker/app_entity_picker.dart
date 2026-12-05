import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// نقاط التكيف. مؤقتاً مطابقة لقيم ScreenEngine الحالية (600 / 1200).
/// TODO(integration): استبدالها بـ ScreenEngine عند الربط.
/// المواصفة تذكر 900 للتابلت، وهذا قرار مفتوح يجب حسمه قبل الربط.
class AppEntityBreakpoints {
  AppEntityBreakpoints._();

  static const double tablet = 600;
  static const double desktop = 1200;
}

/// نص مؤقت. يجب نقله إلى نظام الترجمة (AppKey) قبل الإصدار.
class _AppEntityStrings {
  const _AppEntityStrings();

  final String placeholder = 'اختر';
  final String searchHint = 'ابحث...';
  final String empty = 'لا توجد عناصر بعد';
  final String noResults = 'لا توجد نتائج مطابقة';
  final String retry = 'إعادة المحاولة';
  final String filters = 'فلاتر';
  final String clearFilters = 'مسح الفلاتر';
  final String sort = 'ترتيب';
  final String sortDefault = 'الترتيب الافتراضي';
  final String sortDirection = 'تبديل الاتجاه';
  final String clear = 'مسح';
  final String clearAll = 'مسح الكل';
  final String selectVisible = 'تحديد الظاهر';
  final String selectedWord = 'محدد';
  final String inactive = 'غير فعال';
  final String done = 'تم';
  final String cancel = 'إلغاء';
  final String close = 'إغلاق';
}

const _AppEntityStrings _s = _AppEntityStrings();

/// طريقة الاختيار.
enum AppEntitySelectionMode { single, multi }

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
  });

  final T value;
  final String label;
  final String? subtitle;
  final String? code;

  /// العنصر غير الفعال يبقى ظاهراً لمن اختاره سابقاً، ولا يُضاف من جديد.
  final bool isActive;

  /// كلمات بديلة تدخل في البحث.
  final List<String> keywords;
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
    this.searchDebounce = const Duration(milliseconds: 300),
    this.unknownItemLabel = 'عنصر غير متوفر',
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
  final Duration searchDebounce;

  /// يظهر عندما تشير قيمة محفوظة إلى عنصر لم يعد موجوداً.
  final String unknownItemLabel;

  @override
  State<AppEntityPicker<T>> createState() => _AppEntityPickerState<T>();
}

class _AppEntityPickerState<T> extends State<AppEntityPicker<T>> {
  final GlobalKey _fieldKey = GlobalKey();
  final ValueNotifier<List<AppEntityOption<T>>> _extra =
      ValueNotifier<List<AppEntityOption<T>>>(<AppEntityOption<T>>[]);

  Map<String, Set<String>> _filterState = <String, Set<String>>{};
  String? _sortId;
  bool _sortDescending = false;
  bool _opening = false;

  List<T> get _selected => widget.selected ?? <T>[];

  @override
  void initState() {
    super.initState();
    _scheduleDefaultIfEmpty();
  }

  @override
  void didUpdateWidget(covariant AppEntityPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleDefaultIfEmpty();
  }

  @override
  void dispose() {
    _extra.dispose();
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

  Future<void> _open() async {
    if (_opening || !mounted) return;
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final anchor = box.localToGlobal(Offset.zero) & box.size;
    final layout = _layoutOf(context);

    _opening = true;
    List<T>? result;
    try {
      if (layout == _AppEntityLayout.phone) {
        result = await showModalBottomSheet<List<T>>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.88,
            child: _panel(layout),
          ),
        );
      } else {
        result = await Navigator.of(context).push<List<T>>(
          _AppEntityPopupRoute<T>(
            anchor: anchor,
            builder: (_) => _panel(layout),
          ),
        );
      }
    } finally {
      _opening = false;
    }
    if (result != null && mounted) _commit(result);
  }

  Widget _panel(_AppEntityLayout layout) {
    return _AppEntityPanel<T>(
      picker: widget,
      initialSelected: _selected,
      extraOptions: _extra,
      filterState: _filterState,
      sortId: _sortId,
      sortDescending: _sortDescending,
      layout: layout,
      onFilterStateChanged: (value) => _filterState = value,
      onSortChanged: (id, descending) {
        _sortId = id;
        _sortDescending = descending;
      },
      onOptionAdded: (option) {
        _extra.value = <AppEntityOption<T>>[..._extra.value, option];
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final picker = widget;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final interactive = widget.enabled && !widget.readOnly;
    final hasError = widget.errorText != null;

    return ValueListenableBuilder<List<AppEntityOption<T>>>(
      valueListenable: _extra,
      builder: (context, extra, _) {
        final all = _mergeOptions(widget.options, extra);
        final selected = _selected;
        final canClear = interactive && widget.clearable && selected.isNotEmpty;
        final label = widget.label == null
            ? null
            : (widget.isRequired ? '${widget.label} *' : widget.label!);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(label, style: text.labelLarge),
              ),
            InkWell(
              key: _fieldKey,
              borderRadius: BorderRadius.circular(12),
              onTap: interactive ? _open : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: const BoxConstraints(minHeight: 52),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
                decoration: BoxDecoration(
                  color: widget.enabled
                      ? scheme.surface
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: hasError ? scheme.error : scheme.outline,
                    width: hasError ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(child: _valueView(all, text, scheme)),
                    if (widget.isLoading)
                      const Padding(
                        padding: EdgeInsetsDirectional.only(end: 4),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    if (canClear)
                      IconButton(
                        tooltip: _s.clear,
                        icon: const Icon(Icons.close),
                        onPressed: () => _commit(<T>[]),
                      ),
                    if (interactive)
                      Icon(Icons.expand_more, color: scheme.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            if (hasError || widget.helperText != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, top: 6),
                child: Text(
                  widget.errorText ?? widget.helperText!,
                  style: text.bodySmall?.copyWith(
                    color: hasError ? scheme.error : scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _valueView(
    List<AppEntityOption<T>> all,
    TextTheme text,
    ColorScheme scheme,
  ) {
    final selected = _selected;
    if (selected.isEmpty) {
      return Text(
        widget.hint ?? _s.placeholder,
        style: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
        overflow: TextOverflow.ellipsis,
      );
    }
    if (widget.selectionMode == AppEntitySelectionMode.single) {
      final option = _findOption(selected.first, all);
      final suffix = option != null && !option.isActive
          ? ' · ${_s.inactive}'
          : '';
      return Text(
        '${option?.label ?? widget.unknownItemLabel}$suffix',
        style: text.bodyLarge,
        overflow: TextOverflow.ellipsis,
      );
    }
    final labels = <String>[
      for (final v in selected)
        _findOption(v, all)?.label ?? widget.unknownItemLabel,
    ];
    final rest = labels.length - 2;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          '${selected.length} ${_s.selectedWord}',
          style: text.labelLarge?.copyWith(color: scheme.primary),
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
    required this.picker,
    required this.initialSelected,
    required this.extraOptions,
    required this.filterState,
    required this.sortId,
    required this.sortDescending,
    required this.layout,
    required this.onFilterStateChanged,
    required this.onSortChanged,
    required this.onOptionAdded,
  });

  final AppEntityPicker<T> picker;
  final List<T> initialSelected;
  final ValueListenable<List<AppEntityOption<T>>> extraOptions;
  final Map<String, Set<String>> filterState;
  final String? sortId;
  final bool sortDescending;
  final _AppEntityLayout layout;
  final ValueChanged<Map<String, Set<String>>> onFilterStateChanged;
  final void Function(String? id, bool descending) onSortChanged;
  final ValueChanged<AppEntityOption<T>> onOptionAdded;

  @override
  State<_AppEntityPanel<T>> createState() => _AppEntityPanelState<T>();
}

class _AppEntityPanelState<T> extends State<_AppEntityPanel<T>> {
  late List<T> _draft = List<T>.of(widget.initialSelected);
  late Map<String, Set<String>> _filters = <String, Set<String>>{
    for (final e in widget.filterState.entries)
      e.key: Set<String>.of(e.value),
  };
  late String? _sortId = widget.sortId;
  late bool _sortDescending = widget.sortDescending;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  Timer? _debounce;
  bool _filtersOpen = false;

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
    final text = Theme.of(context).textTheme;
    return ValueListenableBuilder<List<AppEntityOption<T>>>(
      valueListenable: widget.extraOptions,
      builder: (context, extra, _) {
        final all = _mergeOptions(_picker.options, extra);
        final visible = _visibleOptions(all);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(text),
            _toolbar(),
            if (_filtersOpen) _filtersSection(text),
            if (_multi) _selectionBar(text, all, visible),
            Expanded(child: _body(all, visible)),
            if (_multi) _footer(),
          ],
        );
      },
    );
  }

  Widget _header(TextTheme text) {
    return Row(
      children: [
        Expanded(
          child: Text(
            _picker.label ?? _picker.hint ?? '',
            style: text.titleMedium,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (widget.layout != _AppEntityLayout.phone)
          IconButton(
            tooltip: _s.close,
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop<List<T>>(null),
          ),
      ],
    );
  }

  Widget _toolbar() {
    final filters = _picker.filters ?? <AppEntityFilter<T>>[];
    final sorts = _picker.sorts ?? <AppEntitySort<T>>[];
    final active = _activeFilterCount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onQueryChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: _s.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: _s.clear,
                        icon: const Icon(Icons.close),
                        onPressed: _clearQuery,
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_canQuickAdd)
            IconButton(
              tooltip: _picker.quickAdd!.label,
              icon: const Icon(Icons.add),
              onPressed: _quickAdd,
            ),
          if (filters.isNotEmpty)
            Badge(
              isLabelVisible: active > 0,
              label: Text('$active'),
              child: IconButton(
                tooltip: _s.filters,
                isSelected: _filtersOpen,
                icon: const Icon(Icons.tune),
                onPressed: () => setState(() => _filtersOpen = !_filtersOpen),
              ),
            ),
          if (sorts.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: _s.sort,
              icon: const Icon(Icons.sort),
              onSelected: _selectSort,
              itemBuilder: (_) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: '',
                  child: Text(_s.sortDefault),
                ),
                for (final s in sorts)
                  PopupMenuItem<String>(value: s.id, child: Text(s.label)),
              ],
            ),
          if (sorts.isNotEmpty && _sortId != null)
            IconButton(
              tooltip: _s.sortDirection,
              icon: Icon(
                _sortDescending ? Icons.arrow_downward : Icons.arrow_upward,
              ),
              onPressed: _toggleDirection,
            ),
        ],
      ),
    );
  }

  Widget _filtersSection(TextTheme text) {
    final scheme = Theme.of(context).colorScheme;
    final filters = _picker.filters ?? <AppEntityFilter<T>>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final f in filters)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  f.label,
                  style: text.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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
              child: Text(_s.clearFilters),
            ),
          ),
        const Divider(height: 16),
      ],
    );
  }

  Widget _selectionBar(
    TextTheme text,
    List<AppEntityOption<T>> all,
    List<AppEntityOption<T>> visible,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final max = _picker.maxSelected;
    final remaining = max == null ? visible.length : math.max(0, max - _draft.length);
    final selectableVisible = math.min(
      remaining,
      visible.where((o) => o.isActive && !_draft.contains(o.value)).length,
    );
    final countLabel = max == null
        ? '${_draft.length} ${_s.selectedWord}'
        : '${_draft.length} / $max';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                countLabel,
                style: text.labelLarge?.copyWith(color: scheme.primary),
              ),
            ),
            if (selectableVisible > 0)
              TextButton(
                onPressed: () => _selectVisible(visible),
                child: Text('${_s.selectVisible} ($selectableVisible)'),
              ),
            if (_draft.isNotEmpty)
              TextButton(
                onPressed: _clearDraft,
                child: Text(_s.clearAll),
              ),
          ],
        ),
        if (_draft.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 96),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in _draft)
                    InputChip(
                      label: Text(
                        _findOption(v, all)?.label ??
                            _picker.unknownItemLabel,
                      ),
                      onDeleted: () => _removeDraft(v),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _body(
    List<AppEntityOption<T>> all,
    List<AppEntityOption<T>> visible,
  ) {
    if (all.isEmpty) {
      if (_picker.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (_picker.loadError != null) {
        return _StatusView(
          message: _picker.loadError!,
          actionLabel: _s.retry,
          onAction: _picker.onRetry,
        );
      }
      return _StatusView(message: _s.empty);
    }

    final trimmed = _query.trim();
    final canAddNew = _canQuickAdd &&
        trimmed.isNotEmpty &&
        !all.any((o) => _normalize(o.label) == _normalize(trimmed));
    if (visible.isEmpty && !canAddNew) {
      return _StatusView(message: _s.noResults);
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
          if (index < visible.length) return _optionRow(visible[index]);
          if (index < count) return _addNewRow(trimmed);
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }

  Widget _optionRow(AppEntityOption<T> o) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final selected = _draft.contains(o.value);
    final disabled = !selected && (!o.isActive || _maxReached);
    final single = _picker.selectionMode == AppEntitySelectionMode.single;
    final subtitle = _subtitleOf(o);

    return ListTile(
      enabled: !disabled,
      selected: selected,
      selectedTileColor: scheme.primaryContainer,
      selectedColor: scheme.onPrimaryContainer,
      onTap: disabled ? null : () => _toggle(o),
      leading: single
          ? Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            )
          : IgnorePointer(
              child: Checkbox(
                value: selected,
                onChanged: disabled ? null : (_) {},
              ),
            ),
      title: Text(
        o.label,
        style: text.bodyLarge,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: text.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: o.isActive
          ? null
          : Text(
              _s.inactive,
              style: text.labelSmall?.copyWith(color: scheme.error),
            ),
    );
  }

  Widget _addNewRow(String name) {
    return ListTile(
      leading: const Icon(Icons.add),
      title: Text('${_picker.quickAdd!.label}: $name'),
      onTap: _quickAdd,
    );
  }

  Widget _footer() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          const Spacer(),
          TextButton(
            onPressed: () => Navigator.of(context).pop<List<T>>(null),
            child: Text(_s.cancel),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).pop<List<T>>(List<T>.of(_draft)),
            child: Text(_s.done),
          ),
        ],
      ),
    );
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    final callback = _picker.onSearchChanged;
    if (callback == null) return;
    _debounce = Timer(_picker.searchDebounce, () => callback(value.trim()));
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
    setState(() => _filters = next);
    widget.onFilterStateChanged(next);
  }

  void _clearFilters() {
    setState(() => _filters = <String, Set<String>>{});
    widget.onFilterStateChanged(<String, Set<String>>{});
  }

  void _selectSort(String id) {
    setState(() => _sortId = id.isEmpty ? null : id);
    widget.onSortChanged(_sortId, _sortDescending);
  }

  void _toggleDirection() {
    setState(() => _sortDescending = !_sortDescending);
    widget.onSortChanged(_sortId, _sortDescending);
  }

  void _toggle(AppEntityOption<T> o) {
    if (!_multi) {
      if (!o.isActive) return;
      Navigator.of(context).pop<List<T>>(<T>[o.value]);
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
    if (quickAdd == null || !_canQuickAdd) return;
    final name = _query.trim();
    final created = await quickAdd.onAdd(context, name);
    if (created == null || !mounted) return;

    widget.onOptionAdded(created);
    if (!_multi) {
      Navigator.of(context).pop<List<T>>(<T>[created.value]);
      return;
    }
    if (!_maxReached) {
      setState(() => _draft = [..._draft, created.value]);
    }
    _clearQuery();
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

  List<AppEntityOption<T>> _visibleOptions(List<AppEntityOption<T>> all) {
    final q = _normalize(_query);
    final sort = _currentSort;
    final indexOf = <AppEntityOption<T>, int>{};
    for (var i = 0; i < all.length; i++) {
      indexOf[all[i]] = i;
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
      return indexOf[a]!.compareTo(indexOf[b]!);
    });
    return result;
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
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: text.labelMedium,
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
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// مسار منبثق لتابلت وديسكتوب. يفتح تحت الحقل أو فوقه حسب المساحة المتاحة.
class _AppEntityPopupRoute<T> extends PopupRoute<List<T>> {
  _AppEntityPopupRoute({required this.anchor, required this.builder});

  final Rect anchor;
  final WidgetBuilder builder;

  static const double _margin = 8;
  static const double _maxHeight = 480;
  static const double _minHeight = 160;
  static const double _minWidth = 360;
  static const double _maxWidth = 520;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => _s.close;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 150);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final screen = MediaQuery.sizeOf(context);
    final spaceBelow = screen.height - anchor.bottom - _margin;
    final spaceAbove = anchor.top - _margin;
    final openBelow = spaceBelow >= _maxHeight || spaceBelow >= spaceAbove;
    final available = openBelow ? spaceBelow : spaceAbove;
    final height = math.max(_minHeight, math.min(_maxHeight, available));

    final maxWidth = math.max(0.0, screen.width - _margin * 2);
    final preferred = math.max(anchor.width, _minWidth);
    final width = math.min(math.min(maxWidth, preferred), _maxWidth);
    final left = math.min(
      math.max(anchor.left, _margin),
      screen.width - width - _margin,
    );
    final top = openBelow ? anchor.bottom + 4 : anchor.top - 4 - height;

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: Material(
            elevation: 8,
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: builder(context),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }
}

_AppEntityLayout _layoutOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width < AppEntityBreakpoints.tablet) return _AppEntityLayout.phone;
  if (width < AppEntityBreakpoints.desktop) return _AppEntityLayout.tablet;
  return _AppEntityLayout.desktop;
}

List<AppEntityOption<V>> _mergeOptions<V>(
  List<AppEntityOption<V>> base,
  List<AppEntityOption<V>> extra,
) {
  final list = List<AppEntityOption<V>>.of(base);
  for (final e in extra) {
    if (!list.any((o) => o.value == e.value)) list.add(e);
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

String _normalize(String input) {
  return input
      .toLowerCase()
      .replaceAll('ـ', '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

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
