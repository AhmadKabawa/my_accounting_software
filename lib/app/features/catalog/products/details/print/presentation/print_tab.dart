import '../domain/product_print_fields.dart';
import '../../shared/product_pricing_contracts.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/print_templates/presentation/routing/print_templates_routes.dart';
import '../localization/product_print_keys.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/platform/print/print.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_image/app_image.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import '../../shared/product_details_contracts.dart';
import '../../shared/sales_units/sales_units_actions.dart';
import '../../shared/sales_units/sales_units_column_set.dart';
import '../../shared/sales_units/sales_units_column_widths.dart';
import '../../shared/sales_units/sales_units_control_state.dart';
import '../../shared/sales_units/sales_units_identity_column.dart';
import '../../shared/sales_units/sales_units_keys.dart';
import '../../shared/sales_units/sales_units_quantity_filters.dart';
import '../../shared/sales_units/sales_units_query.dart';
import '../../shared/sales_units/sales_units_row_key.dart';
import '../../shared/sales_units/sales_units_side_panel_host.dart';
import '../../shared/sales_units/sales_units_tab_spec.dart';
import '../../shared/sales_units/sales_units_table.dart';
import '../../shared/sales_units/sales_units_table_row.dart';
import '../../shared/sales_units/sales_units_variant_labels.dart';
import '../domain/product_print_loader.dart';
import '../domain/product_print_selection.dart';
import 'print_tab_cubit.dart';
part 'print_panel.part.dart';

typedef _Row = SalesUnitsTableRow<int>;

class PrintTab extends StatefulWidget {
  const PrintTab({super.key, required this.scope, required this.obtainPricing});
  final StateStreamable<PrintPricingView> Function() obtainPricing;
  final ProductDetailsScope scope;
  @override
  State<PrintTab> createState() => _PrintTabState();
}

class _PrintTabState extends State<PrintTab> {
  ProductDetailsScope get scope => widget.scope;
  late final cubit = PrintTabCubit(
    sl<ProductPrintLoader>(),
    sl<PrintTemplateRepository>(),
    sl<PrintDocumentService>(),
  );
  late final pricing = cubit.loader.canReadPrices
      ? widget.obtainPricing()
      : null;
  List<ProductVariantPricing> _rows(PrintPricingView? prices) {
    final rows = prices?.variants;
    if (rows != null && rows.isNotEmpty) return rows;
    return [
      for (final row
          in scope.latestPreviewSlice<VariantsPreviewSlice>()?.values ??
              const <Map<String, Object?>>[])
        if (row['id'] case final int id)
          ProductVariantPricing(
            variantId: id,
            sku: row['sku']?.toString() ?? '',
            isActive: row['is_active'] != false,
            quantityOnHand: null,
            hasFuturePrice: false,
            priceSource: '',
            colorName: row['product_color_name']?.toString(),
            sizeName: row['size_name']?.toString(),
          ),
    ];
  }

  Widget _withPrices({
    required Widget Function(BuildContext, PrintPricingView?) builder,
  }) {
    final source = pricing;
    if (source == null) {
      return AnimatedBuilder(
        animation: scope.previewRevision,
        builder: (context, _) => builder(context, null),
      );
    }
    return BlocBuilder<StateStreamable<PrintPricingView>, PrintPricingView>(
      bloc: source,
      builder: builder,
    );
  }

  final _name = TextEditingController();
  List<int> _selected = const [];
  StreamSubscription<Object?>? _accessSubscription;
  StreamSubscription<PrintPricingView>? _pricingSubscription;
  bool _sheet = false;
  bool get available =>
      scope.productId != null && scope.salesUnitsTableController != null;
  @override
  void initState() {
    super.initState();
    if (!available) return;
    scope.salesUnitsPanelOpeners[SalesUnitsTab.print] = _open;
    scope.salesUnitsViewController?.addListener(_sync);
    if (pricing case final source?) {
      _pricingSubscription = source.stream.listen(_pricingChanged);
      _pricingChanged(source.state);
    }
    _accessSubscription = sl<AccessCubit>().stream.listen((_) {
      if (!cubit.loader.canReadPrices) {
        unawaited(cubit.refresh(invalidate: true));
      }
    });
    _sync();
    final kind = scope.requestedPrintKind ?? PrintTemplateKind.label;
    unawaited(cubit.start(kind));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      scope.salesUnitsPanelOpenersRevision.value++;
      if (scope.requestedPrintKind != null) {
        scope.requestedPrintKind = null;
        _open(null);
      }
    });
  }

  void _pricingChanged(PrintPricingView value) {
    final active = value.priceLists.where((item) => item.isActive);
    final requested = scope.requestedPrintList;
    if (requested != null && !value.loading && active.isNotEmpty) {
      scope.requestedPrintList = null;
      final item = active.where((item) => item.id == requested).firstOrNull;
      if (item != null && cubit.loader.canReadPrices) {
        unawaited(
          cubit.refresh(
            selection: ProductPrintSelection(
              priceListIds: [item.id],
              currencyIds: [item.currencyId],
            ),
          ),
        );
        return;
      }
    }
    final allowed = active.map((item) => item.id).toSet();
    if (cubit.state.selection.priceListIds.any((id) => !allowed.contains(id))) {
      unawaited(cubit.refresh(invalidate: true));
    }
  }

  void _sync() {
    final controller = scope.salesUnitsViewController;
    if (controller == null ||
        controller.state.activeTab != SalesUnitsTab.print) {
      return;
    }
    final ids = [
      for (final key in controller.state.selectedRowKeys)
        if (SalesUnitsRowKey.tryParse(key) case SavedSalesUnitsRowKey(
          :final id,
        ))
          id,
    ];
    if (_selected.join(',') == ids.join(',')) return;
    _selected = ids;
    unawaited(cubit.refresh(ids: ids));
  }

  @override
  void dispose() {
    if (available) {
      scope.salesUnitsViewController?.removeListener(_sync);
      if (scope.salesUnitsPanelOpeners[SalesUnitsTab.print] == _open) {
        scope.salesUnitsPanelOpeners.remove(SalesUnitsTab.print);
      }
      unawaited(cubit.close());
    }
    unawaited(_pricingSubscription?.cancel());
    unawaited(_accessSubscription?.cancel());
    _name.dispose();
    super.dispose();
  }

  void _open(SalesUnitsAction? action) {
    if (!mounted || _sheet) return;
    if (context.ui.screen.isDesktop) {
      scope.desktopSidePanelMode.value = SalesUnitsSidePanelMode.tasks;
      scope.desktopSidePanel.value = _panel;
    } else {
      _sheet = true;
      unawaited(
        SalesUnitsSidePanelHost.showMobileSheet<void>(
          context,
          builder: _panel,
        ).whenComplete(() {
          _sheet = false;
        }),
      );
    }
  }

  Widget _panel(BuildContext context) => _withPrices(
    builder: (context, prices) => BlocBuilder<PrintTabCubit, PrintTabState>(
      bloc: cubit,
      builder: (context, state) => _panelContent(context, state, prices),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final controller = scope.salesUnitsTableController;
    if (!available || controller == null) {
      return const InlineBanner(
        messageKey: SalesUnitsKeys.viewStateUnavailable,
        variant: InlineBannerVariant.info,
      );
    }
    return _withPrices(
      builder: (context, prices) => AnimatedBuilder(
        animation: controller.viewController.queryListenable,
        builder: (context, _) => BlocBuilder<PrintTabCubit, PrintTabState>(
          bloc: cubit,
          builder: (context, state) {
            final query = controller.viewController.state.query;
            final rows = SalesUnitsQuantityFilters.applyRows(
              _rows(prices),
              query: query,
              colorNamesByKey: SalesUnitsVariantLabels.colors(scope),
              sizeNamesById: SalesUnitsVariantLabels.sizes(scope),
            );
            final spec = _spec(state);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (prices?.failure case final failure?)
                  InlineBanner(
                    messageKey: failure.messageKey,
                    variant: InlineBannerVariant.error,
                  ),
                SalesUnitsTable<_Row>(
                  tab: spec.tab,
                  columnSet: spec.columns,
                  controller: controller,
                  loading: prices?.loading ?? false,
                  rowKeyFor: (row) => row.key,
                  rows: [
                    for (final v in rows)
                      if (query.variantRecord !=
                              SalesUnitsVariantRecordFilter.draft &&
                          (!query.brokenReferenceOnly ||
                              v.colorName == null ||
                              v.sizeName == null))
                        _Row(
                          key: SavedSalesUnitsRowKey(v.variantId),
                          data: v.variantId,
                          isActive: v.isActive,
                          identityLabel: [
                            v.colorName,
                            v.sizeName,
                            v.sku,
                          ].whereType<String>().join(' · '),
                          colorName: v.colorName,
                          sizeName: v.sizeName,
                          sku: v.sku,
                        ),
                  ],
                ),
                AppButton(K.tab, onPressed: () => _open(null)),
              ],
            );
          },
        ),
      ),
    );
  }

  SalesUnitsTabSpec<_Row> _spec(PrintTabState state) {
    final records = {
      for (final row
          in state.data?.records ?? const <ProductPrintLoadedRecord>[])
        row.variantId: row.record,
    };
    SalesUnitsColumn<_Row> column(
      String id,
      AppKey title,
      Widget Function(_Row) build,
    ) => SalesUnitsColumn(
      id: id,
      titleKey: title,
      width: SalesUnitsColumnWidths.standard,
      controlStateForRow: (_) => const SalesUnitsControlState.enabled(),
      displayCellBuilder: (_, row) => build(row),
    );
    return SalesUnitsTabSpec(
      tab: SalesUnitsTab.print,
      titleKey: K.tab,
      viewModeControl: const SalesUnitsControlState.disabled(
        SalesUnitsKeys.controlUnavailable,
      ),
      generateControl: const SalesUnitsControlState.disabled(
        SalesUnitsKeys.controlUnavailable,
      ),
      primaryActionControl: const SalesUnitsControlState.enabled(),
      primaryActionLabelKey: K.tab,
      columns: SalesUnitsColumnSet(
        identityColumn: salesUnitsIdentityColumn<int>(),
        columns: [
          column(
            'copies',
            K.copies,
            (r) => _counter(
              state.copies[r.data] ?? 1,
              (n) => cubit.setCopies([r.data!], n),
            ),
          ),
          column(
            'ready',
            K.readiness,
            (r) => AppText(
              !r.isActive ? K.inactive : state.readiness(r.data!) ?? K.select,
            ),
          ),
          column(
            'barcode',
            ProductPrintKeys.barcode,
            (r) => AppText.raw(switch (records[r.data]?['barcode']) {
              PrintBarcodeValue(:final value) => value,
              _ => SalesUnitsKeys.valueUnavailable.tr(context: context),
            }),
          ),
          column(
            'price',
            ProductPrintKeys.price,
            (r) => AppText.raw(switch (records[r.data]?['price']) {
              PrintMoneyValue value => value.formatForPrint(),
              _ => SalesUnitsKeys.valueUnavailable.tr(context: context),
            }),
          ),
          column(
            'status',
            K.status,
            (r) => AppText(
              r.isActive
                  ? SalesUnitsKeys.activeVariant
                  : SalesUnitsKeys.inactiveVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _counter(int n, ValueChanged<int> update) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppButton.raw('−', onPressed: n > 1 ? () => update(n - 1) : null),
        AppText.raw(' $n '),
        AppButton.raw(
          '+',
          onPressed: n < LabelLimits.maxCopies ? () => update(n + 1) : null,
        ),
      ],
    ),
  );
}
