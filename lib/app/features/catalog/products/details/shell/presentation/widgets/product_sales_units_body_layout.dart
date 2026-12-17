import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_control_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_query.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_keys.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_sales_units_primary_header.dart';

class ProductSalesUnitsBodyLayout extends StatefulWidget {
  const ProductSalesUnitsBodyLayout({
    super.key,
    required this.tabs,
    required this.scope,
    required this.previewColumnBuilder,
  });

  final Widget tabs;
  final ProductDetailsScope scope;
  final ProductPreviewColumnBuilder previewColumnBuilder;

  @override
  State<ProductSalesUnitsBodyLayout> createState() =>
      _ProductSalesUnitsBodyLayoutState();
}

class _ProductSalesUnitsBodyLayoutState
    extends State<ProductSalesUnitsBodyLayout> {
  final OverlayPortalController _overlay = OverlayPortalController();
  bool _mobileSheetOpen = false;
  WidgetBuilder? _lastMobileBuilder;

  @override
  void initState() {
    super.initState();
    _overlay.show();
    _listenToScope(widget.scope);
  }

  void _listenToScope(ProductDetailsScope scope) {
    scope.desktopSidePanel.addListener(_onPanelChanged);
    scope.desktopSidePanelMode.addListener(_onPanelChanged);
    scope.salesUnitsPreviewOpen.addListener(_onPanelChanged);
    scope.salesUnitsViewController?.addListener(_onPanelChanged);
  }

  void _stopListeningToScope(ProductDetailsScope scope) {
    scope.desktopSidePanel.removeListener(_onPanelChanged);
    scope.desktopSidePanelMode.removeListener(_onPanelChanged);
    scope.salesUnitsPreviewOpen.removeListener(_onPanelChanged);
    scope.salesUnitsViewController?.removeListener(_onPanelChanged);
  }

  @override
  void didUpdateWidget(covariant ProductSalesUnitsBodyLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scope, widget.scope)) {
      _stopListeningToScope(oldWidget.scope);
      _listenToScope(widget.scope);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleMobileSheet();
  }

  void _onPanelChanged() {
    if (mounted) setState(() {});
    _scheduleMobileSheet();
  }

  void _scheduleMobileSheet() {
    if (!mounted || context.ui.screen.isDesktop) return;
    final builder = widget.scope.desktopSidePanel.value;
    if (builder == null ||
        _mobileSheetOpen ||
        identical(builder, _lastMobileBuilder)) {
      return;
    }
    _lastMobileBuilder = builder;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || context.ui.screen.isDesktop || _mobileSheetOpen) return;
      _mobileSheetOpen = true;
      try {
        await SalesUnitsSidePanelHost.showMobileSheet<void>(
          context,
          builder: builder,
        );
      } finally {
        _mobileSheetOpen = false;
      }
    });
  }

  // Panels float above the page, so opening one never resizes the table.
  // An OverlayPortal (not a route) keeps the page's preview providers.
  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _overlay,
    overlayChildBuilder: _buildPanel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductSalesUnitsPrimaryHeader(scope: widget.scope),
        widget.tabs,
      ],
    ),
  );

  Widget _buildPanel(BuildContext overlayContext) {
    final isDesktop = context.ui.screen.isDesktop;
    // Below desktop, edit panels use the modal bottom sheet instead.
    final editor = isDesktop ? widget.scope.desktopSidePanel.value : null;
    final showPreview =
        widget.scope.salesUnitsPreviewOpen.value &&
        widget.scope.desktopSidePanel.value == null;
    final viewController = widget.scope.salesUnitsViewController;
    final showSelectionBar = viewController != null &&
        viewController.state.activeTab != SalesUnitsTab.summary;
    if (editor == null && !showPreview && !showSelectionBar) {
      return const SizedBox.shrink();
    }

    final surface = Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(context.ui.spacing.md),
          child: SingleChildScrollView(
            child: editor != null
                ? Builder(builder: editor)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: AppIconButton(
                          AppIcons.close,
                          tooltipKey: SalesUnitsKeys.hidePreview,
                          onPressed: () =>
                              widget.scope.salesUnitsPreviewOpen.value = false,
                        ),
                      ),
                      widget.previewColumnBuilder(isDesktop: true),
                    ],
                  ),
          ),
        ),
      ),
    );

    return Stack(
      children: [
        if (editor != null || showPreview)
          isDesktop
              ? PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  end: 0,
                  width: context.ui.size.width(
                    AppComponentSize.detailsPanelWidth,
                    mode: ResponsiveMode.adaptiveOnly,
                  ),
                  child: surface,
                )
              : Positioned.fill(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: 0.75,
                      child: surface,
                    ),
                  ),
                ),
        if (showSelectionBar)
          if (isDesktop)
            SalesUnitsSelectionBar(
              controller: viewController,
              onOpen: (action) {
                final tab = viewController.state.activeTab;
                widget.scope.salesUnitsPanelOpeners[tab]?.call(action);
              },
            )
          else
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  elevation: context.ui.shadow.md,
                  child: Padding(
                    padding: EdgeInsets.all(context.ui.spacing.md),
                    child: SalesUnitsSelectionBar(
                      controller: viewController,
                      onOpen: (action) {
                        final tab = viewController.state.activeTab;
                        widget.scope.salesUnitsPanelOpeners[tab]?.call(action);
                      },
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
  }

  @override
  void dispose() {
    _stopListeningToScope(widget.scope);
    super.dispose();
  }
}
