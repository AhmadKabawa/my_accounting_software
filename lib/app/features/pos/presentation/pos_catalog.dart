import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';

import '../domain/pos_keys.dart';
import '../domain/pos_final_models.dart';
import 'pos_catalog_filters.dart';
import 'pos_catalog_preferences.dart';
import 'pos_controller.dart';
import 'pos_catalog_results.dart';
import 'pos_catalog_toolbar.dart';
import 'pos_catalog_variant_dialog.dart';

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

  Future<void> _categories() async {
    try {
      final rows = await c.repo.catalogCategories(c.shift!.terminalId);
      if (mounted)
        setState(() {
          categories = rows;
          categoryFailed = false;
        });
    } catch (e) {
      if (mounted) {
        c.report(e);
        setState(() => categoryFailed = true);
      }
    }
  }

  Future<void> _load({bool more = false}) async {
    if (more && (busy || !hasMore)) return;
    if (!more) debounce?.cancel();
    final revision = ++_revision;
    setState(() {
      busy = true;
      failed = false;
      if (!more) {
        _offset = 0;
        hasMore = false;
      }
    });
    try {
      final rows = await c.repo.catalogProducts(
        c.shift!.terminalId,
        c.basket!.listId,
        c.basket!.currency,
        query: search.text.trim(),
        category: category,
        onlyAvailable: available,
        sort: prefs.bestSelling
            ? PosCatalogSort.bestSelling
            : PosCatalogSort.name,
        limit: _pageSize,
        offset: _offset,
      );
      if (!mounted || revision != _revision) return;
      setState(() {
        _offset += rows.length;
        products = more ? [...products, ...rows] : rows;
        hasMore = rows.length == _pageSize;
      });
    } catch (e) {
      if (mounted && revision == _revision) {
        c.report(e);
        setState(() {
          failed = true;
          if (!more) products = [];
        });
      }
    } finally {
      if (mounted && revision == _revision) setState(() => busy = false);
    }
  }

  void _search(String value) {
    if (search.text != value) search.text = value;
    debounce?.cancel();
    _revision++;
    setState(() {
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
      if (added) widget.onAdded();
      if (search.text == value &&
          (!added || widget.scanService == null && busy)) {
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
    final shown = products
        .where(
          (row) => !favoritesOnly || prefs.favorites.contains(row.productId),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.scanService case final scanService?)
          AppScanInput(
            screenId: 'pos',
            key: ValueKey(_inputRevision),
            scanService: scanService,
            onScan: widget.onScan ?? (_) {},
            focusNode: widget.focus,
            labelKey: PosKeys.scanSearch,
            enabled: c.editable,
            onQueryChanged: _search,
            onQuerySubmitted: _submit,
          )
        else
          AppTextField(
            controller: search,
            labelKey: PosKeys.scanSearch,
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
          onFavorites: () => setState(() => favoritesOnly = !favoritesOnly),
          onView: (value) {
            setState(() => prefs.view = value);
            _savePrefs();
          },
        ),
        context.ui.spacing.gap(AppSpacing.sm),
        Expanded(
          child: PosCatalogResults(
            controller: c,
            rows: shown,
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
      ],
    );
  }
}
