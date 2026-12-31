import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../cart/portal_cart_actions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_details_panel/app_details_panel.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_filter_bar/filter_bar.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_loading/app_loading_indicator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_config.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../domain/portal_catalog_models.dart';
import '../../domain/portal_catalog_repository.dart';
import '../../domain/portal_common.dart';
import '../../domain/portal_product_models.dart';
import '../cubit/catalog_cubit.dart';
import '../localization/portal_keys.dart';
import '../routing/sales_portal_routes.dart';
import '../widgets/browse_filters.dart';
import '../widgets/catalog_filters.dart';
import '../widgets/product_card.dart';
import '../widgets/scan_panel.dart';
import 'catalog_page.dart';

class BrowseCatalog extends StatefulWidget {
  const BrowseCatalog({
    super.key,
    this.onCustomer,
    required this.repository,
    required this.branch,
    required this.audience,
  });
  final VoidCallback? onCustomer;
  final PortalCatalogRepository repository;
  final int branch;
  final PortalAudience audience;
  @override
  State<BrowseCatalog> createState() => _CatalogState();
}

class _CatalogState extends State<BrowseCatalog> {
  late final cubit = CatalogCubit(
    widget.repository,
    widget.branch,
    widget.audience,
    flashMessages: sl<FlashMessages>(),
  );
  bool filters = false, scan = false, failed = false;
  bool get customer => widget.audience == PortalAudience.customer;
  PortalFacets? facets;
  int generation = 0;
  final catalogKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    loadFacets(cubit.initialQuery);
  }

  Future<void> loadFacets(PortalCatalogQuery query) async {
    if (customer) return;
    final ticket = ++generation;
    final response = await widget.repository.facets(
      widget.branch,
      query,
      audience: widget.audience,
    );
    if (!mounted || ticket != generation || cubit.state.query != query) return;
    setState(() {
      failed = response.isLeft();
      facets = response.fold((_) => null, (f) => f);
    });
  }

  Future<PortalScanResult?> lookup(String barcode) async {
    final response = await widget.repository.scan(
      widget.branch,
      barcode,
      audience: widget.audience,
    );
    return response.fold(
      (e) => throw e,
      (hit) => hit.found && hit.productId != null ? hit : null,
    );
  }

  void open(int id, int? variant) {
    if (scan) setState(() => scan = false);
    context.push(
      Uri(
        path: PortalRoutes.productFor(id),
        queryParameters: variant == null ? null : {'variant': '$variant'},
      ).toString(),
    );
  }

  void apply(PortalCatalogQuery query) {
    setState(() => filters = false);
    cubit.change(query);
  }

  @override
  Widget build(BuildContext context) {
    final f = facets;
    final prices = f?.priceVisible == true;
    final availability = f?.availabilityFilterEnabled == true;
    const keys = {
      PortalSort.name: 'name',
      PortalSort.newest: 'newest',
      PortalSort.priceAsc: 'price_asc',
      PortalSort.priceDesc: 'price_desc',
    };
    void sort(CatalogCubit c, String? key) {
      final value =
          keys.entries.where((e) => e.value == key).firstOrNull?.key ??
          PortalSort.name;
      c.change(c.state.query.copyWith(sort: value));
    }

    final catalog =
        PortalCatalogPage<
          PortalProductSummary,
          PortalCatalogQuery,
          CatalogCubit,
          PagedMutationKind
        >(
          key: catalogKey,
          createCubit: () => cubit,
          customer: customer,
          availability: availability,
          queryChanged: loadFacets,
          productId: (p) => p.productId,
          productName: (p) => p.name,
          card: (_, p) => PortalProductCard(
            name: p.name,
            brand: p.brand?.name,
            imageUrl: p.imageUrl,
            colors: [for (final color in p.colors) color.name],
            large: customer,
            price: (customer || prices) && p.price?.currency != null
                ? PortalPrice(
                    minimum: p.price!.min,
                    maximum: p.price!.max,
                    currency: p.price!.currency!,
                  )
                : null,
            stock: portalBadge(p.stock, customer: customer),
          ),
          amounts: (rows) => customer || !prices
              ? []
              : [
                  for (final p in rows)
                    if (p.price != null) ...[p.price!.min, p.price!.max],
                ],
          sort: CrudSortConfig(
            options: prices ? catalogSorts : catalogSorts.take(2).toList(),
            maxSorts: 1,
            current: (q) => [FilterBarSort(keys[q.sort]!, true)],
            tableKey: (q) => keys[q.sort],
            tableAscending: (_) => true,
            apply: (c, s) => sort(c, s.firstOrNull?.key),
            applyTable: (c, s) => sort(c, s.key),
          ),
          counts: (q) => cubit.totals(q, availability),
          open: (p) =>
              open(p.productId, p.matchedVariantId ?? p.singleVariantId),
          activeFilters: (slot) => chips(context, slot.state.query, f, apply),
          actions: (slot) => [
            if (!customer && widget.onCustomer != null)
              AppButton(PortalKeys.customerView, onPressed: widget.onCustomer),
            if (!customer && sl.isRegistered<AccessCubit>() &&
                sl<AccessCubit>().can(PortalRoutes.settings))
              AppButton(
                PortalKeys.policy,
                onPressed: () => context.go(PortalRoutes.policy.path),
              ),
            if (!customer) ...portalCartActions(slot.context),
            if (!customer) AppButton(
              PortalKeys.filter,
              onPressed: () => setState(() => filters = true),
            ),
            if (!customer)
              AppButton(
                PortalKeys.scan,
                onPressed: () => setState(() => scan = true),
              ),
          ],
          onPageSize: (c, size) =>
              c.change(c.state.query.withPageSize(size.clamp(1, 60))),
        );
    final layout = CatalogLayout(
      catalog: catalog,
      filtersOpen: filters,
      close: () => setState(() => filters = false),
      filters: failed
          ? AppButton(
              CommonKeys.retry,
              onPressed: () => loadFacets(cubit.state.query),
            )
          : f == null
          ? const AppLoadingIndicator()
          : BrowseFilters(
              key: ValueKey(cubit.state.query),
              facets: f,
              query: cubit.state.query,
              apply: apply,
            ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: scan,
          child: customer ? catalog : portalCartLayout(context, layout),
        ),
        if (scan) ...[
          const ModalBarrier(dismissible: false),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppDetailsPanel(
              flexibleBody: true,
              titleKey: PortalKeys.scan,
              closeLabelKey: CommonKeys.cancel,
              onClose: () => setState(() => scan = false),
              child: SingleChildScrollView(
                child: PortalScanPanel<PortalScanResult>(
                  service: sl<ScanService>(),
                  lookup: lookup,
                  onFound: (r) => open(r.productId!, r.variantId),
                  errorLabel: (e) =>
                      e is Failure ? e.messageKey : PortalKeys.unavailable,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
