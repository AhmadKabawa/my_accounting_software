import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import 'localization/pos_counter_keys.dart';
import '../domain/pos_final_models.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'pos_catalog_filters.dart';
import 'pos_catalog_preferences.dart';
import 'pos_controller.dart';
import 'pos_catalog_results.dart';
import 'pos_catalog_toolbar.dart';
import 'pos_catalog_variant_dialog.dart';

part 'pos_catalog_load.part.dart';

class PosCatalog extends StatefulWidget {
  const PosCatalog({
    super.key,
    required this.controller,
    required this.focus,
    required this.onAdded,
    this.scanService,
    this.onScan,
  });
  final PosController controller;
  final FocusNode focus;
  final VoidCallback onAdded;
  final ScanService? scanService;
  final ValueChanged<ScanEvent>? onScan;
  @override
  State<PosCatalog> createState() => _PosCatalogState();
}

class _PosCatalogState extends State<PosCatalog> {
  PosController get c => widget.controller;
  late final prefs = PosCatalogPreferences(c);
  final search = TextEditingController();
  List<PosCatalogProduct> products = [];
  List<PosCatalogCategory> categories = [];
  bool stale = false, limited = false;
  int generation = 0;
  int? category;
  bool available = false, favoritesOnly = false, busy = true;
  bool hasMore = false, failed = false, categoryFailed = false;
  static const _pageSize = 60;
  int _revision = 0, _offset = 0, _inputRevision = 0;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await prefs.load();
    } catch (e) {
      c.report(e);
    }
    if (!mounted) return;
    _categories();
    _load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  void _search(String value) {
    if (search.text != value) search.text = value;
    debounce?.cancel();
    _revision++;
    setState(() {
      stale = true;
      hasMore = false;
      busy = true;
      failed = false;
    });
    debounce = Timer(const Duration(milliseconds: 250), _load);
  }

  bool get _filtered =>
      available ||
      favoritesOnly ||
      category != null ||
      search.text.trim().isNotEmpty;

  void _resetFilters() {
    debounce?.cancel();
    search.clear();
    setState(() {
      category = null;
      available = false;
      favoritesOnly = false;
      _inputRevision++;
    });
    _load();
  }

  Future<bool> _submit(String value) async {
    debounce?.cancel();
    var added = false;
    await c.scans.add(() async {
      if (!mounted || !c.editable) return;
      added = await submitPosCatalogQuery(context, c, value);
    });
    if (mounted) {
      if (added) {
        widget.onAdded();
      } else if (search.text == value) {
        await _load();
      }
    }
    return added;
  }

  Future<void> _savePrefs() async {
    try {
      await prefs.save();
    } catch (e) {
      c.report(e);
    }
  }

  void _favorite(int id) {
    setState(() {
      if (!prefs.favorites.remove(id)) prefs.favorites.add(id);
    });
    if (favoritesOnly) _load();
    _savePrefs();
  }

  void _pin(int id) {
    setState(() {
      if (!prefs.pins.remove(id)) prefs.pins.add(id);
    });
    _savePrefs();
  }

  void _moveFirst(int id) {
    setState(() {
      prefs.pins.remove(id);
      prefs.pins.insert(0, id);
    });
    _savePrefs();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.scanService case final scanService?)
          AppScanInput(
            key: ValueKey(_inputRevision),
            scanService: scanService,
            onScan: widget.onScan ?? (_) {},
            focusNode: widget.focus,
            labelKey: PosCounterKeys.scan,
            enabled: c.editable,
            onQueryChanged: _search,
            onQuerySubmitted: _submit,
          )
        else
          AppTextField(
            controller: search,
            labelKey: PosCounterKeys.scan,
            prefixIcon: AppIcons.search,
            focusNode: widget.focus,
            onChanged: _search,
            onSubmitted: () => _submit(search.text),
          ),
        context.ui.spacing.gap(AppSpacing.xs),
        PosCatalogFilters(
          categories: categories,
          selected: category,
          pinned: prefs.pins,
          onCategory: (value) {
            category = value;
            _load();
          },
          onPin: _pin,
          onMoveFirst: _moveFirst,
        ),
        if (categoryFailed)
          AppButton(
            PosKeys.filtersLoadFailed,
            onPressed: _categories,
            variant: AppButtonVariant.outlined,
          ),
        context.ui.spacing.gap(AppSpacing.xs),
        PosCatalogToolbar(
          prefs: prefs,
          available: available,
          favoritesOnly: favoritesOnly,
          onAvailable: () {
            available = !available;
            _load();
          },
          onSort: () {
            prefs.bestSelling = !prefs.bestSelling;
            _savePrefs();
            _load();
          },
          onFavorites: () {
            favoritesOnly = !favoritesOnly;
            _load();
          },
          onExpand: () {
            setState(() => prefs.expanded = !prefs.expanded);
            _savePrefs();
          },
          onView: (value) {
            setState(() => prefs.view = value);
            _savePrefs();
          },
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeFocus(
                excluding: stale,
                child: IgnorePointer(
                  ignoring: stale,
                  child: PosCatalogResults(
                    key: ValueKey(generation),
                    favoritesOnly: favoritesOnly,
                    limited: limited,
                    controller: c,
                    rows: products,
                    prefs: prefs,
                    busy: busy,
                    failed: failed,
                    hasMore: hasMore,
                    onFavorite: _favorite,
                    onAdded: widget.onAdded,
                    onMore: () => _load(more: true),
                    onRetry: _load,
                    onReset: _filtered ? _resetFilters : null,
                  ),
                ),
              ),
              if (busy && (products.isNotEmpty || favoritesOnly))
                Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: Material(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppLoadingIndicator(),
                        if (favoritesOnly)
                          const Flexible(
                            child: AppText(PosCounterKeys.loadingStars),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
