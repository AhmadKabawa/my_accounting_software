import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_catalog_filters.dart';
import 'pos_controller.dart';
import 'pos_catalog_product_tile.dart';

class PosCatalog extends StatefulWidget {
  const PosCatalog({
    super.key,
    required this.controller,
    required this.focus,
    required this.onAdded,
  });
  final PosController controller;
  final FocusNode focus;
  final VoidCallback onAdded;
  @override
  State<PosCatalog> createState() => _PosCatalogState();
}

class _PosCatalogState extends State<PosCatalog> {
  PosController get c => widget.controller;
  final search = TextEditingController();
  List<PosVariant> products = [];
  List<PosJson> categories = [];
  List<String> colors = [];
  List<String> sizes = [];
  bool facetsLoading = true, facetsFailed = false, loadFailed = false;
  bool retryMore = false;
  int? category;
  String? color, size;
  bool available = true, busy = true, hasMore = false;
  Timer? debounce;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    _load();
    _categories();
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _categories() async {
    setState(() {
      facetsLoading = true;
      facetsFailed = false;
    });
    try {
      final facets = await c.repo.catalogFacets(c.session!, c.basket!.listId);
      final ids = (facets['category_ids'] as List).cast<int>().toSet();
      final categoryRows = await c.repo.categories();
      if (!mounted) return;
      setState(() {
        categories = categoryRows
            .where((row) => ids.contains(row['id']))
            .toList();
        colors = (facets['colors'] as List).cast<String>().toList();
        sizes = (facets['sizes'] as List).cast<String>().toList();
      });
    } catch (e) {
      if (mounted) {
        c.report(e);
        setState(() => facetsFailed = true);
      }
    } finally {
      if (mounted) setState(() => facetsLoading = false);
    }
  }

  Future<void> _load({bool more = false}) async {
    final revision = ++_revision;
    setState(() {
      busy = true;
      loadFailed = false;
      retryMore = more;
      if (!more) {
        products = [];
        hasMore = false;
      }
    });
    try {
      final result = await c.repo.catalog(
        c.session!,
        c.basket!.listId,
        search.text.trim(),
        available: available,
        category: category,
        color: color,
        size: size,
        invoiceCurrency: c.basket!.currency,
        offset: more ? products.length : 0,
      );
      if (mounted && revision == _revision)
        setState(() {
          products = more ? [...products, ...result] : result;
          hasMore = result.length == 60;
        });
    } catch (e) {
      if (mounted && revision == _revision) {
        c.report(e);
        setState(() => loadFailed = true);
      }
    } finally {
      if (mounted && revision == _revision) setState(() => busy = false);
    }
  }

  void _search(String _) {
    debounce?.cancel();
    _revision++;
    setState(() {
      products = [];
      hasMore = false;
      busy = true;
      loadFailed = false;
    });
    debounce = Timer(const Duration(milliseconds: 250), () => _load());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AppTextField(
              controller: search,
              labelKey: PosKeys.search,
              prefixIcon: AppIcons.search,
              focusNode: widget.focus,
              onChanged: _search,
              onSubmitted: () {
                debounce?.cancel();
                _load();
              },
            ),
          ),
          SizedBox(width: context.ui.spacing.sm),
          AppButton(
            available ? PosKeys.available : PosKeys.all,
            icon: AppIcons.filter,
            onPressed: () {
              available = !available;
              _load();
            },
            variant: available
                ? AppButtonVariant.primary
                : AppButtonVariant.outlined,
          ),
        ],
      ),
      context.ui.spacing.gap(AppSpacing.sm),
      PosCatalogFilters(
        categories: categories,
        colors: colors,
        sizes: sizes,
        category: category,
        color: color,
        size: size,
        loading: facetsLoading,
        failed: facetsFailed,
        onRetry: _categories,
        onCategoryChanged: (v) {
          category = v;
          _load();
        },
        onColorChanged: (v) {
          color = v;
          _load();
        },
        onSizeChanged: (v) {
          size = v;
          _load();
        },
        onClear: () {
          category = null;
          color = null;
          size = null;
          _load();
        },
      ),
      context.ui.spacing.gap(AppSpacing.sm),
      if (busy && products.isEmpty)
        const Expanded(child: Center(child: AppLoadingIndicator()))
      else if (loadFailed && products.isEmpty)
        Expanded(
          child: Center(
            child: AppEmptyState(
              icon: AppIcons.error,
              titleKey: PosKeys.error,
              descriptionKey: PosKeys.catalogLoadFailed,
              compact: true,
              action: AppButton(
                PosKeys.retry,
                onPressed: () => _load(more: retryMore),
                icon: AppIcons.refresh,
              ),
            ),
          ),
        )
      else if (!busy && !loadFailed && products.isEmpty)
        const Expanded(
          child: Center(
            child: AppEmptyState(
              icon: AppIcons.search,
              titleKey: PosKeys.noResults,
              descriptionKey: PosKeys.search,
              compact: true,
            ),
          ),
        )
      else
        Expanded(
          child: GridView.builder(
            padding: EdgeInsets.only(
              top: context.ui.spacing.xs,
              bottom: context.ui.spacing.sm,
            ),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: AppComponentSize.gridTileWidth.of(context),
              mainAxisExtent: AppComponentSize.gridTileHeight.of(context),
              crossAxisSpacing: context.ui.spacing.sm,
              mainAxisSpacing: context.ui.spacing.sm,
            ),
            itemCount: products.length + (hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == products.length) {
                return Center(
                  child: busy
                      ? const AppLoadingIndicator()
                      : AppButton(
                          PosKeys.more,
                          icon: AppIcons.expand,
                          variant: AppButtonVariant.outlined,
                          onPressed: () => _load(more: true),
                        ),
                );
              }
              return PosCatalogProductTile(
                controller: c,
                item: products[index],
                onAdded: widget.onAdded,
              );
            },
          ),
        ),
    ],
  );
}
