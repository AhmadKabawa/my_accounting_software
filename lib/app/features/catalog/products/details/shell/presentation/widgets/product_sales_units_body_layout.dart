import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/work_panel/work_panel_host.dart';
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
import 'package:accounting_software/app/features/catalog/products/details/shell/presentation/widgets/product_side_rail.dart';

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
  SalesUnitsTab? _activeTab;
  bool _sheetScheduled = false;
  bool _sheetOpen = false;
  SalesUnitsTab? _pendingTaskTab;
  bool _panelSyncScheduled = false;
  bool _closeOnTabChange = false;

  @override
  void initState() {
    super.initState();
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

  void _onPanelChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleSheet({required bool preview}) {
    if (_sheetScheduled || _sheetOpen || !mounted) return;
    _sheetScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _sheetScheduled = false;
      if (!mounted || _sheetOpen) return;
      final scope = widget.scope;
      final editor = scope.desktopSidePanel.value;
      if (!preview && editor == null ||
          preview && !scope.salesUnitsPreviewOpen.value)
        return;
      _sheetOpen = true;
      try {
        await SalesUnitsSidePanelHost.showMobileSheet<void>(
          context,
          confirmDismiss: !preview,
          builder: (context) => preview
              ? ValueListenableBuilder<bool>(
                  valueListenable: scope.salesUnitsPreviewOpen,
                  builder: (context, open, _) =>
                      open ? _preview(false) : _dismissSheet(context),
                )
              : ValueListenableBuilder<WidgetBuilder?>(
                  valueListenable: scope.desktopSidePanel,
                  builder: (context, open, _) =>
                      open == null ? _dismissSheet(context) : open(context),
                ),
        );
      } finally {
        _sheetOpen = false;
        if (mounted && identical(widget.scope, scope)) {
          if (preview) scope.salesUnitsPreviewOpen.value = false;
          if (!preview && identical(scope.desktopSidePanel.value, editor)) {
            scope.desktopSidePanel.value = null;
            scope.salesUnitsViewController?.closeVariantDetails();
          }
          setState(() {});
        }
      }
    });
  }

  Widget _dismissSheet(BuildContext sheetContext) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (sheetContext.mounted &&
          ModalRoute.of(sheetContext)?.isCurrent == true) {
        Navigator.of(sheetContext).pop();
      }
    });
    return const SizedBox.shrink();
  }

  void _onTabChanged() {
    final tab = widget.scope.salesUnitsViewController?.state.activeTab;
    if (_activeTab == tab) return;
    _activeTab = tab;
    final scope = widget.scope;
    _pendingTaskTab =
        scope.desktopSidePanel.value != null &&
            scope.desktopSidePanelMode.value == SalesUnitsSidePanelMode.tasks &&
            tab != SalesUnitsTab.summary &&
            tab != SalesUnitsTab.quantity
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

  Widget _preview(bool isDesktop) => SingleChildScrollView(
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
            onPressed: () => widget.scope.salesUnitsPreviewOpen.value = false,
          ),
        ),
        widget.previewColumnBuilder(isDesktop: isDesktop),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final editor =
          _pendingTaskTab == null &&
              _activeTab != SalesUnitsTab.summary &&
              _activeTab != SalesUnitsTab.quantity
          ? widget.scope.desktopSidePanel.value
          : null;
      final showPreview =
          widget.scope.salesUnitsPreviewOpen.value && editor == null;
      final panelOpen = editor != null || showPreview;
      final dock = WorkPanelHost.canDock(context, constraints.maxWidth);
      if (panelOpen && !dock) _scheduleSheet(preview: showPreview);
      final viewController = widget.scope.salesUnitsViewController;
      // Desktop uses the same split as the other stages.
      final rail = dock && context.ui.screen.isDesktop;
      final showSelection =
          viewController != null &&
          viewController.state.activeTab != SalesUnitsTab.summary &&
          viewController.state.activeTab != SalesUnitsTab.quantity &&
          (rail ? editor == null : !panelOpen) &&
          !_sheetOpen;
      final panel = !dock
          ? null
          : editor != null
          ? Builder(builder: editor)
          : showPreview
          ? _preview(context.ui.screen.isDesktop)
          : null;
      final content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rail)
            ProductSalesUnitsPrimaryHeader(
              scope: widget.scope,
              showPreviewToggle: false,
            ),
          if (showSelection)
            SalesUnitsSelectionBar(
              controller: viewController,
              onOpen: (action) {
                final tab = viewController.state.activeTab;
                widget.scope.salesUnitsPanelOpeners[tab]?.call(action);
              },
            ),
          widget.tabs,
        ],
      );
      final Widget hosted = rail
          ? ProductSideRail(
              content: content,
              collapsed: widget.scope.previewCollapsed,
              previewOpen: widget.scope.salesUnitsPreviewOpen,
              preview: widget.previewColumnBuilder(isDesktop: true),
              editor: editor == null ? null : Builder(builder: editor),
            )
          : WorkPanelHost(content: content, panel: panel);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!rail) ProductSalesUnitsPrimaryHeader(scope: widget.scope),
          if (constraints.hasBoundedHeight) Flexible(child: hosted) else hosted,
        ],
      );
    },
  );

  @override
  void dispose() {
    _stopListeningToScope(widget.scope);
    super.dispose();
  }
}
