import 'dart:async';

import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_catalog_models.dart';
import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../../domain/portal_product_models.dart';
import '../cart/portal_cart_actions.dart';
import '../localization/portal_keys.dart';
import '../routing/sales_portal_routes.dart';
import '../widgets/branch_availability.dart';
import '../widgets/product_card.dart';
import '../widgets/product_facts.dart';
import '../widgets/related_products.dart';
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
  int request = 0, generation = 0;
  List<PortalProductSummary>? links = const [];
  List<PortalBranchStockRow>? rows;
  bool get customer => widget.audience == PortalAudience.customer;

  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  @override
  void didUpdateWidget(BrowseProduct oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.branch == oldWidget.branch &&
        widget.productId == oldWidget.productId &&
        widget.variantId == oldWidget.variantId &&
        widget.audience == oldWidget.audience &&
        widget.allowBranches == oldWidget.allowBranches &&
        identical(widget.repository, oldWidget.repository)) {
      return;
    }
    request++;
    details = null;
    links = const [];
    panel = disabled = false;
    color = size = null;
    rows = null;
    failure = stockError = null;
    unawaited(load());
  }

  Future<void> loadLinks(PortalProductDetails product) async {
    final token = generation;
    final result = await categoryLinks(
      repository: widget.repository,
      branch: widget.branch,
      audience: widget.audience,
      category: product.category?.id,
      product: product.id,
    );
    if (!mounted || generation != token) return;
    setState(() => links = result);
  }

  Future<void> load() async {
    final token = ++generation;
    final response = await widget.repository.productDetails(
      widget.branch,
      widget.productId,
      audience: widget.audience,
    );
    if (!mounted || token != generation) return;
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
          color = match == null && product.colors.length == 1
              ? product.colors.single.productColorId
              : match?.productColorId;
          size = match?.sizeId;
        },
      ),
    );
    if (details case final product?) {
      unawaited(loadLinks(product));
    }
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
      return DetailPageTemplate(
        titleKey: PortalKeys.product,
        sections: const [],
        breadcrumb: AppBreadcrumb(
          items: [
            AppBreadcrumbItem(label: PortalKeys.catalog, onTap: back),
            const AppBreadcrumbItem(label: PortalKeys.product),
          ],
        ),
        state: failure == null ? AppPageState.loading : AppPageState.error,
        errorKey: failure,
        onRetry: failure == null ? null : () {
          setState(() => failure = null);
          unawaited(load());
        },
      );
    }
    final variants = product.variants.where((v) => v.productColorId == color);
    final matches = variants.where((v) => v.sizeId == size);
    final variant = matches.length == 1 ? matches.single : null;
    final page = PortalProductPage(
      name: product.name,
      brand: product.brand?.name,
      category: product.category?.name,
      description: product.description,
      model: product.modelCode,
      images: productPhotos(product, color),
      alt: {
        for (final image in product.images)
          if (image.alt?.isNotEmpty == true) image.url: image.alt!,
      },
      hex: {for (final c in product.colors) c.productColorId: c.hex},
      onCustomer: customer ? null : widget.onCustomer,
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
      price: selectionPrice(
        product,
        size != null ? matches : color != null ? variants : product.variants,
      ),
      codes: customer ? const [] : variantCodes(variant),
      onOtherBranches:
          !customer &&
              !disabled &&
              widget.allowBranches &&
              product.otherBranchesEnabled &&
              variant != null
          ? () => branches(variant.variantId)
          : null,
      onAdd: customer ? null : portalAddAction(context, product, variant),
      fields: specifications(product),
      composition: composition(context, product),
      related: links?.isEmpty == true
          ? null
          : RelatedProducts(
              items: links,
              open: (id) => context.pushReplacement(PortalRoutes.productFor(id)),
              retry: () {
                setState(() => links = const []);
                unawaited(loadLinks(product));
              },
            ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(excluding: panel, child: page),
        if (panel && variant != null) ...[
          const ModalBarrier(dismissible: false),
          BranchAvailability(
            rows: rows,
            error: stockError,
            close: close,
            retry: () => branches(variant.variantId),
          ),
        ],
      ],
    );
  }
}
