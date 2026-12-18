import 'package:flutter/material.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/sales_units/sales_units_task_catalog.dart';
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
  SalesUnitsTab? _activeTab;
  bool _rowSheetScheduled = false;
  bool _rowSheetOpen = false;
  SalesUnitsTab? _pendingTaskTab;
  bool _panelSyncScheduled = false;
  bool _closeOnTabChange = false;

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
    _activeTab = scope.salesUnitsViewController?.state.activeTab;
    scope.salesUnitsViewController?.addListener(_onTabChanged);
    scope.salesUnitsPanelOpenersRevision.addListener(_schedulePanelSync);
  }

  void _stopListeningToScope(ProductDetailsScope scope) {
    scope.desktopSidePanel.removeListener(_onPanelChanged);
    scope.desktopSidePanelMode.removeListener(_onPanelChanged);
    scope.salesUnitsPreviewOpen.removeListener(_onPanelChanged);
    scope.salesUnitsViewController?.removeListener(_onTabChanged);
    scope.salesUnitsPanelOpenersRevision.removeListener(_schedulePanelSync);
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
    _scheduleRowSheet();
  }

  void _onPanelChanged() {
    if (mounted) setState(() {});
    _scheduleRowSheet();
  }

  void _scheduleRowSheet() {
    if (!mounted ||
        _rowSheetScheduled ||
        _rowSheetOpen ||
        context.ui.screen.isDesktop ||
        widget.scope.desktopSidePanelMode.value !=
            SalesUnitsSidePanelMode.rowEdit ||
        widget.scope.desktopSidePanel.value == null) {
      return;
    }
    _rowSheetScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _rowSheetScheduled = false;
      if (!mounted || context.ui.screen.isDesktop || _rowSheetOpen) return;
      final scope = widget.scope;
      final builder = scope.desktopSidePanel.value;
      if (builder == null ||
          scope.desktopSidePanelMode.value != SalesUnitsSidePanelMode.rowEdit)
        return;
      _rowSheetOpen = true;
      try {
        await SalesUnitsSidePanelHost.showMobileSheet<void>(
          context,
          builder: builder,
        );
      } finally {
        _rowSheetOpen = false;
        if (mounted && identical(scope.desktopSidePanel.value, builder)) {
          scope.desktopSidePanel.value = null;
          scope.salesUnitsViewController?.closeVariantDetails();
        }
      }
    });
  }

  void _onTabChanged() {
    final tab = widget.scope.salesUnitsViewController?.state.activeTab;
    if (_activeTab == tab) return;
    _activeTab = tab;
    final scope = widget.scope;
    _pendingTaskTab =
        scope.desktopSidePanel.value != null &&
            scope.desktopSidePanelMode.value == SalesUnitsSidePanelMode.tasks &&
            tab != SalesUnitsTab.summary
        ? tab
        : null;
    _closeOnTabChange = _pendingTaskTab == null;
    _schedulePanelSync();
    _onPanelChanged();
  }

  void _schedulePanelSync() {
    if (_panelSyncScheduled || !mounted) return;
    _panelSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _panelSyncScheduled = false;
      if (!mounted) return;
      final scope = widget.scope;
      final tab = _pendingTaskTab;
      if (tab != null) {
        final opener = scope.salesUnitsPanelOpeners[tab];
        if (opener != null) {
          _pendingTaskTab = null;
          opener(
            SalesUnitsTaskCatalog.resolve(
              tab,
              scope.salesUnitsViewController?.panelAction,
              available: scope.salesUnitsAvailableActions[tab],
            ),
          );
        }
      } else if (_closeOnTabChange) {
        _closeOnTabChange = false;
        scope.desktopSidePanel.value = null;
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
    final editor =
        _pendingTaskTab == null && _activeTab != SalesUnitsTab.summary
        ? widget.scope.desktopSidePanel.value
        : null;
    final showPreview =
        widget.scope.salesUnitsPreviewOpen.value && editor == null;
    final viewController = widget.scope.salesUnitsViewController;
    final showSelectionBar =
        viewController != null &&
        viewController.state.activeTab != SalesUnitsTab.summary &&
        (isDesktop || editor == null);
    final rowSheet =
        !isDesktop &&
        widget.scope.desktopSidePanelMode.value ==
            SalesUnitsSidePanelMode.rowEdit;
    final panel = rowSheet && editor != null
        ? null
        : editor == null
        ? showPreview
              ? SingleChildScrollView(
                  primary: false,
                  child: Column(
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
                      widget.previewColumnBuilder(isDesktop: isDesktop),
                    ],
                  ),
                )
              : null
        : Builder(builder: editor);

    return Stack(
      children: [
        if (panel != null)
          PositionedDirectional(
            top: isDesktop ? 0 : null,
            bottom: isDesktop ? null : 0,
            end: 0,
            width: SalesUnitsSidePanelHost.editorWidth(context),
            child: SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: SalesUnitsSidePanelHost.editorMaxHeight(context),
                ),
                child: Material(
                  color: context.ui.theme.colors.surface,
                  elevation: context.ui.shadow.md,
                  child: panel,
                ),
              ),
            ),
          ),
        if (showSelectionBar)
          if (isDesktop)
            SalesUnitsSelectionBar(
              controller: viewController,
              autoOpen: editor == null,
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
