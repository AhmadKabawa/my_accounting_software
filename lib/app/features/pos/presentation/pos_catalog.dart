import 'dart:async';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_controller.dart';
import 'pos_widgets.dart';
import 'pos_variant_matrix.dart';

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
        search.text,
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
      AppTextField(
        controller: search,
        labelKey: PosKeys.search,
        focusNode: widget.focus,
        onChanged: _search,
        onSubmitted: () {
          debounce?.cancel();
          _load();
        },
      ),
      Wrap(
        spacing: context.ui.spacing.sm,
        children: [
          AppButton(
            available ? PosKeys.available : PosKeys.all,
            onPressed: () {
              available = !available;
              _load();
            },
            variant: available
                ? AppButtonVariant.primary
                : AppButtonVariant.outlined,
          ),
          if (category != null || color != null || size != null)
            AppButton(
              PosKeys.clear,
              onPressed: () {
                category = null;
                color = null;
                size = null;
                _load();
              },
              variant: AppButtonVariant.outlined,
            ),
        ],
      ),
      if (facetsLoading) const Center(child: AppLoadingIndicator()),
      if (facetsFailed)
        Wrap(
          spacing: context.ui.spacing.xs,
          children: [
            const AppText(PosKeys.filtersLoadFailed),
            AppButton(
              PosKeys.retry,
              onPressed: _categories,
              icon: AppIcons.refresh,
            ),
          ],
        ),
      PosPicker<int>(
        label: PosKeys.category,
        selected: category,
        clearable: true,
        enabled: !facetsLoading && !facetsFailed,
        options: categories
            .map(
              (r) => AppEntityOption(
                value: r['id'] as int,
                label: r['name'].toString(),
              ),
            )
            .toList(),
        onChanged: (v) {
          category = v;
          _load();
        },
      ),
      Row(
        children: [
          Expanded(
            child: PosPicker<String>(
              label: PosKeys.color,
              selected: color,
              clearable: true,
              enabled: !facetsLoading && !facetsFailed,
              options: colors
                  .map((v) => AppEntityOption(value: v, label: v))
                  .toList(),
              onChanged: (v) {
                color = v;
                _load();
              },
            ),
          ),
          Expanded(
            child: PosPicker<String>(
              label: PosKeys.size,
              selected: size,
              clearable: true,
              enabled: !facetsLoading && !facetsFailed,
              options: sizes
                  .map((v) => AppEntityOption(value: v, label: v))
                  .toList(),
              onChanged: (v) {
                size = v;
                _load();
              },
            ),
          ),
        ],
      ),
      if (busy) const Center(child: AppLoadingIndicator()),
      if (loadFailed)
        Wrap(
          spacing: context.ui.spacing.xs,
          children: [
            const AppText(PosKeys.catalogLoadFailed),
            AppButton(
              PosKeys.retry,
              onPressed: () => _load(more: retryMore),
              icon: AppIcons.refresh,
            ),
          ],
        ),
      if (!busy && !loadFailed && products.isEmpty)
        const AppText(PosKeys.noResults),
      Expanded(
        child: ListView.builder(
          itemCount: products.length + (hasMore ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == products.length)
              return AppButton(
                PosKeys.more,
                onPressed: busy ? null : () => _load(more: true),
              );
            final item = products[index];
            return Padding(
              padding: EdgeInsets.only(bottom: context.ui.spacing.xs),
              child: AppCard(
                onTap: !c.editable
                    ? null
                    : () async {
                        try {
                          final chosen = await showPosMatrix(context, c, item);
                          if (chosen != null) {
                            await c.add(chosen);
                            widget.onAdded();
                          }
                        } catch (e) {
                          c.report(e);
                        }
                      },
                child: Row(
                  children: [
                    if (item.json['image_url'] case final String url)
                      SizedBox(
                        width: AppComponentSize.large.of(context),
                        height: AppComponentSize.large.of(context),
                        child: AppImage.network(
                          url,
                          fit: BoxFit.cover,
                          semanticsLabel:
                              (item.title ??
                              PosKeys.unknownProduct.tr(context: context)),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText.raw(
                            (item.title ??
                                PosKeys.unknownProduct.tr(context: context)),
                            type: AppTextType.titleMedium,
                            maxLines: 2,
                          ),
                          AppText.raw(item.details, maxLines: 2),
                          Row(
                            children: [
                              const AppText(PosKeys.stock),
                              AppText.raw(' ${item.available}'),
                            ],
                          ),
                          if (item.available.sign <= 0 &&
                              c.can('inventory.view_other_branches'))
                            AppButton(
                              PosKeys.otherBranches,
                              onPressed: () =>
                                  showOtherBranches(context, c, item),
                              variant: AppButtonVariant.text,
                            ),
                        ],
                      ),
                    ),
                    if (item.price case final price?)
                      posMoney(c, price)
                    else
                      const AppText(PosKeys.noPrice),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
