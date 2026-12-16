import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_entry_points.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_side_panel_host.dart';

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
  bool _mobileSheetOpen = false;
  WidgetBuilder? _lastMobileBuilder;

  @override
  void initState() {
    super.initState();
    _listenToScope(widget.scope);
  }

  void _listenToScope(ProductDetailsScope scope) {
    scope.desktopSidePanel.addListener(_onPanelChanged);
    scope.desktopSidePanelMode.addListener(_onPanelChanged);
  }

  void _stopListeningToScope(ProductDetailsScope scope) {
    scope.desktopSidePanel.removeListener(_onPanelChanged);
    scope.desktopSidePanelMode.removeListener(_onPanelChanged);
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

  @override
  Widget build(BuildContext context) {
    final panelBuilder = widget.scope.desktopSidePanel.value;
    final mode = panelBuilder == null
        ? SalesUnitsSidePanelMode.preview
        : widget.scope.desktopSidePanelMode.value ??
            SalesUnitsSidePanelMode.rowEdit;
    final panel = panelBuilder == null ? null : Builder(builder: panelBuilder);
    return SalesUnitsSidePanelHost(
      content: widget.tabs,
      mode: mode,
      previewSlot: Builder(
        builder: (context) => widget.previewColumnBuilder(isDesktop: true),
      ),
      rowEditSlot: mode == SalesUnitsSidePanelMode.rowEdit ? panel : null,
      bulkEditSlot: mode == SalesUnitsSidePanelMode.bulkEdit ? panel : null,
    );
  }

  @override
  void dispose() {
    _stopListeningToScope(widget.scope);
    super.dispose();
  }
}
