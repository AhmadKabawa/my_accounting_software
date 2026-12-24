part of 'products_data_section.dart';

extension _ProductsGridExpansion on _ProductsDataSectionState {
  Future<void> _openGridExpansion(
    BuildContext context,
    Product product,
    double width,
  ) async {
    if (_gridProductId == product.id && _dockedPanel != null) {
      _closeGridExpansion();
      return;
    }
    if (_dockedPanel != null || _gridProductId != null) return;
    _update(() => _gridProductId = product.id);
    Widget panel(VoidCallback close) => ProductGridExpansionPanel(
      product: product,
      onClose: close,
      child: _expander(product),
    );
    if (WorkPanelHost.canDock(context, width)) {
      _update(() => _dockedPanel = panel(_closeGridExpansion));
    } else {
      try {
        await WorkPanelHost.showSheet<void>(
          context,
          builder: (sheetContext) =>
              panel(() => Navigator.of(sheetContext).pop()),
        );
      } finally {
        if (mounted) _update(() => _gridProductId = null);
      }
    }
  }

  void _closeGridExpansion() => _update(() {
    _dockedPanel = null;
    _gridProductId = null;
  });
}
