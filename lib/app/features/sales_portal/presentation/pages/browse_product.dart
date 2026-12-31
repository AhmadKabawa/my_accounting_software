import '../cart/portal_cart_actions.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../../domain/portal_product_models.dart';
import '../localization/portal_keys.dart';
import '../routing/sales_portal_routes.dart';
import '../widgets/product_card.dart';
import 'product_details_page.dart';

class BrowseProduct extends StatefulWidget {
  const BrowseProduct({
    super.key,
    this.onCustomer,
    required this.repository,
    required this.branch,
    required this.productId,
    required this.audience,
    required this.allowBranches,
    this.variantId,
  });
  final VoidCallback? onCustomer;
  final PortalCatalogRepository repository;
  final int branch, productId;
  final int? variantId;
  final PortalAudience audience;
  final bool allowBranches;
  @override
  State<BrowseProduct> createState() => _ProductState();
}

class _ProductState extends State<BrowseProduct> {
  PortalProductDetails? details;
  int? color, size;
  AppKey? failure, stockError;
  bool panel = false, disabled = false;
  int request = 0;
  List<PortalBranchStockRow>? rows;
  bool get customer => widget.audience == PortalAudience.customer;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final response = await widget.repository.productDetails(
      widget.branch,
      widget.productId,
      audience: widget.audience,
    );
    if (!mounted) return;
    setState(
      () => response.fold(
        (e) {
          failure =
              e is PortalRuleFailure && e.reason == PortalReason.productNotFound
              ? PortalKeys.missing
              : e.messageKey;
        },
        (product) {
          if (product.id != widget.productId) {
            failure = PortalKeys.missing;
            return;
          }
          details = product;
          final match = product.variants
              .where((v) => v.variantId == widget.variantId)
              .firstOrNull;
          color = match?.productColorId;
          size = match?.sizeId;
        },
      ),
    );
  }

  void back() {
    if (customer) {
      context.go(PortalRoutes.catalog.path);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(PortalRoutes.catalog.path);
    }
  }

  void close() {
    setState(() {
      panel = false;
      request++;
      rows = null;
      stockError = null;
    });
  }

  Future<void> branches(int id) async {
    if (customer ||
        !widget.allowBranches ||
        disabled ||
        details?.otherBranchesEnabled != true) {
      return;
    }
    final token = ++request;
    setState(() {
      panel = true;
      rows = null;
      stockError = null;
    });
    final response = await widget.repository.branchStock(widget.branch, id);
    if (!mounted || token != request) return;
    setState(
      () => response.fold((e) {
        if (e is PortalRuleFailure &&
            e.reason == PortalReason.otherBranchesDisabled) {
          disabled = true;
          panel = false;
        } else {
          stockError = e.messageKey;
        }
      }, (items) => rows = items),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = details;
    if (product == null) {
      if (failure == null) return const Center(child: AppLoadingIndicator());
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppText(failure!),
              AppButton(
                CommonKeys.retry,
                onPressed: () {
                  setState(() => failure = null);
                  load();
                },
              ),
              AppButton(PortalKeys.catalog, onPressed: back),
            ],
          ),
        ),
      );
    }
    final variants = product.variants.where((v) => v.productColorId == color);
    final matches = variants.where((v) => v.sizeId == size);
    final variant = matches.length == 1 ? matches.single : null;
    final images = product.images.where(
      (i) =>
          color == null ||
          i.productColorId == color ||
          i.productColorId == null,
    );
    final urls = <String>{
      if (color != null)
        for (final c in product.colors.where((c) => c.productColorId == color))
          ...c.imageUrls,
      if (color != null)
        for (final i in images.where((i) => i.productColorId == color)) i.url,
      for (final i in images.where((i) => i.isPrimary)) i.url,
      for (final i in images) i.url,
    };
    final page = PortalProductPage(
      name: product.name,
      brand: product.brand?.name,
      images: urls.toList(),
      onBack: back,
      color: color,
      size: size,
      onColor: (id) => setState(() {
        color = id;
        size = null;
      }),
      onSize: (id) => setState(() => size = id),
      colors: [
        for (final c in product.colors)
          AppChipOption(value: c.productColorId, label: c.name),
      ],
      sizes: [
        for (final s in product.sizes)
          AppChipOption(
            value: s.sizeId,
            label: s.name,
            enabled: variants.any((v) => v.sizeId == s.sizeId && v.selectable),
          ),
      ],
      stock: variant == null
          ? null
          : portalBadge(variant.stock, customer: customer),
      price: variant?.price == null || product.currency == null
          ? null
          : PortalPrice(minimum: variant!.price!, currency: product.currency!),
      onOtherBranches:
          !customer &&
              !disabled &&
              widget.allowBranches &&
              product.otherBranchesEnabled &&
              variant != null
          ? () => branches(variant.variantId)
          : null,
      onAdd: customer ? null : portalAddAction(context, product, variant),
      fields: _fields(context, product),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: panel,
          child: customer || widget.onCustomer == null
              ? page
              : Column(children: [
                  AppButton(PortalKeys.customerView, onPressed: widget.onCustomer),
                  Expanded(child: page),
                ]),
        ),
        if (panel && variant != null) ...[
          const ModalBarrier(dismissible: false),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppDetailsPanel(
              titleKey: PortalKeys.other,
              closeLabelKey: CommonKeys.cancel,
              onClose: close,
              flexibleBody: true,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (stockError != null) ...[
                      AppText(stockError!),
                      AppButton(
                        CommonKeys.retry,
                        onPressed: () => branches(variant.variantId),
                      ),
                    ] else if (rows == null)
                      const AppLoadingIndicator()
                    else if (rows!.isEmpty)
                      const AppText(PortalKeys.noResults)
                    else
                      for (final row in rows!)
                        Wrap(
                          children: [
                            AppText.raw(row.branchName),
                            ?portalBadge(row.stock, customer: false),
                          ],
                        ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

List<AppDetailField> _fields(BuildContext context, PortalProductDetails p) {
  final primary = PortalKeys.primary.tr(context: context);
  final values = {
    PortalKeys.category: p.category?.name,
    PortalKeys.model: p.modelCode,
    PortalKeys.description: p.description,
    PortalKeys.materials: p.materials
        .map((m) => '${m.name} ${m.percentage}%')
        .join(' · '),
    PortalKeys.fabrics: p.fabrics
        .map((f) => [f.name, if (f.isPrimary) primary, ?f.notes].join(' · '))
        .join('\n'),
    PortalKeys.care: p.care
        .map((c) => [c.name, ?c.notes].join(' · '))
        .join('\n'),
    PortalKeys.sport: p.sports.join(' · '),
    PortalKeys.season: p.seasons.join(' · '),
    PortalKeys.gender: p.genders.join(' · '),
    PortalKeys.age: p.ageGroups.join(' · '),
  };
  return [
    for (final entry in values.entries)
      if (entry.value?.isNotEmpty == true)
        AppDetailField(entry.key, AppText.raw(entry.value!)),
  ];
}
