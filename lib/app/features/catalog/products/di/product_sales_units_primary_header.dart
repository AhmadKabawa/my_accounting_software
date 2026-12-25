import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_split_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_menu/app_menu.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit_provider.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/sections/product_pricing_header.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_row_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_shell_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_task_catalog.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_text_styles.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_control_catalog.dart';

/// The section header is outside AppTabs; tab navigation therefore never
/// pushes the primary action or preview control below the tab strip.
class ProductSalesUnitsPrimaryHeader extends StatefulWidget {
  const ProductSalesUnitsPrimaryHeader({
    super.key,
    required this.scope,
    this.showPreviewToggle = true,
  });

  final ProductDetailsScope scope;

  /// Off when the side rail already carries the preview button.
  final bool showPreviewToggle;

  @override
  State<ProductSalesUnitsPrimaryHeader> createState() =>
      _ProductSalesUnitsPrimaryHeaderState();
}

class _ProductSalesUnitsPrimaryHeaderState
    extends State<ProductSalesUnitsPrimaryHeader> {
  ProductDetailsScope get scope => widget.scope;
  @override
  Widget build(BuildContext context) {
    final controller = scope.salesUnitsViewController;
    if (controller == null) return _header(context, null);
    final tableController = scope.salesUnitsTableController;
    final listenables = <Listenable>[
      controller,
      if (tableController != null) tableController,
      scope.salesUnitsPanelOpenersRevision,
    ];
    return AnimatedBuilder(
      animation: Listenable.merge(listenables),
      builder: (context, _) => _header(context, controller.state),
    );
  }

  Widget _pricingHeader(BuildContext context) {
    final controller = scope.salesUnitsViewController;
    if (!sl.isRegistered<ProductPricingCubit>()) return const SizedBox.shrink();
    final cubit = ProductPricingCubitProvider.obtain(scope);
    return BlocBuilder<ProductPricingCubit, ProductPricingState>(
      bloc: cubit,
      builder: (context, state) => ProductPricingHeader(
        state: state,
        selectedPriceListIds:
            controller?.state.query.priceListIds ?? const <int>{},
        onPriceListIdsChanged: (ids) => controller?.setPriceListFilter(ids),
        onOpenAlerts: () =>
            scope.salesUnitsAlertsOpeners[SalesUnitsTab.price]?.call(),
      ),
    );
  }

  Widget _header(BuildContext context, SalesUnitsViewState? viewState) {
    final tab = viewState?.activeTab ?? SalesUnitsTab.variants;
    final selectedSavedCount =
        viewState?.selectedRowKeys
            .where(
              (key) => SalesUnitsRowKey.tryParse(key) is SavedSalesUnitsRowKey,
            )
            .length ??
        0;
    final visibleKeys =
        scope.salesUnitsTableController?.visibleRowKeysFor(tab) ??
        const <String>{};
    final visibleSavedCount = visibleKeys
        .where((key) => SalesUnitsRowKey.tryParse(key) is SavedSalesUnitsRowKey)
        .length;
    final canManageCatalog = scope.canManage && !scope.readOnly;
    final canManagePricing =
        sl.isRegistered<AccessCubit>() &&
        sl<AccessCubit>().can(const Permission('pricing.manage'));
    final panelOpener = scope.salesUnitsPanelOpeners[tab];
    final available = scope.salesUnitsAvailableActions[tab];
    final tasks = SalesUnitsTaskCatalog.tasksFor(tab, available: available);
    final primaryLabel = switch (tab) {
      SalesUnitsTab.price => SalesUnitsShellKeys.primaryPricing.tr(
        context: context,
      ),
      SalesUnitsTab.barcode => SalesUnitsShellKeys.primaryGenerate.tr(
        context: context,
        namedArgs: {
          'count':
              (selectedSavedCount > 0 ? selectedSavedCount : visibleSavedCount)
                  .toString(),
        },
      ),
      SalesUnitsTab.print => PrintTemplateKeys.tab.tr(context: context),
      SalesUnitsTab.quantity => SalesUnitsShellKeys.primaryLabels.tr(
        context: context,
      ),
      SalesUnitsTab.summary => SalesUnitsShellKeys.primarySummary.tr(
        context: context,
      ),
      SalesUnitsTab.variants => SalesUnitsShellKeys.primaryAdd.tr(
        context: context,
      ),
    };
    final canOpenPanel = switch (tab) {
      SalesUnitsTab.print => true,
      SalesUnitsTab.summary => false,
      SalesUnitsTab.variants => canManageCatalog,
      SalesUnitsTab.price =>
        available != null
            ? tasks.isNotEmpty
            : canManagePricing || canManageCatalog,
      SalesUnitsTab.barcode =>
        available != null ? tasks.isNotEmpty : canManageCatalog,
      SalesUnitsTab.quantity => false,
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.ui.spacing.sm),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.ui.spacing.md,
        runSpacing: context.ui.spacing.sm,
        children: [
          Wrap(
            spacing: context.ui.spacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText(
                SalesUnitsShellKeys.sectionTitle,
                type: SalesUnitsTextStyles.sectionTitle,
              ),
              if (tab != SalesUnitsTab.summary)
                AppBadge(
                  label: tab == SalesUnitsTab.price
                      ? SalesUnitsShellKeys.statusImmediate
                      : tab == SalesUnitsTab.quantity
                      ? SalesUnitsShellKeys.statusReadOnly
                      : SalesUnitsShellKeys.statusDraft,
                  size: AppBadgeSize.small,
                ),
            ],
          ),
          if (tab == SalesUnitsTab.price && scope.productId != null)
            _pricingHeader(context),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tab != SalesUnitsTab.summary && tab != SalesUnitsTab.quantity)
                Tooltip(
                  message: tab == SalesUnitsTab.summary
                      ? SalesUnitsKeys.controlUnavailable.tr(context: context)
                      : primaryLabel,
                  child: AppSplitButton.raw(
                    primaryLabel,
                    size: AppButtonSize.small,
                    menuTooltipKey: SalesUnitsKeys.addMenuTooltip,
                    onPressed: !canOpenPanel
                        ? null
                        : tab == SalesUnitsTab.variants
                        ? scope.openSalesUnitsAdd
                        : panelOpener == null
                        ? null
                        : () => panelOpener(
                            SalesUnitsTaskCatalog.resolve(
                              tab,
                              null,
                              available: available,
                            ),
                          ),
                    entries: [
                      for (final task in tasks)
                        AppMenuEntry(
                          label: task.label,
                          icon: ProductControlCatalog.iconOf(
                            ProductControlCatalog.idForAction(task.action.name),
                          ),
                          onSelected: () => panelOpener?.call(task.action),
                          enabled: canOpenPanel && panelOpener != null,
                        ),
                    ],
                  ),
                ),
              SizedBox(width: context.ui.spacing.xs),
              if (widget.showPreviewToggle)
                ValueListenableBuilder<bool>(
                valueListenable: scope.salesUnitsPreviewOpen,
                builder: (context, open, _) => AppIconButton(
                  open ? AppIcons.visibilityOff : AppIcons.visibility,
                  tooltipKey: open
                      ? SalesUnitsKeys.hidePreview
                      : SalesUnitsKeys.showPreview,
                  onPressed: () => scope.salesUnitsPreviewOpen.value = !open,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
