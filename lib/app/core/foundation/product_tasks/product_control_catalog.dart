import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon_data.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icons.dart';

/// Where a product control can be offered.
enum ProductControlSurface { quickEdit, productPage }

class ProductControlSpec {
  const ProductControlSpec(
    this.id,
    this.icon, {
    this.surfaces = const {
      ProductControlSurface.quickEdit,
      ProductControlSurface.productPage,
    },
  });

  final String id;
  final AppIconData icon;

  /// Remove a surface here to switch the control off there only.
  final Set<ProductControlSurface> surfaces;
}

/// The single list of product controls. Its order is the menu order, and its
/// icons are shared by quick edit and the product page. Saving is not defined
/// here: each surface keeps its own save behaviour.
abstract final class ProductControlCatalog {
  static const specs = <ProductControlSpec>[
    ProductControlSpec('preview', AppIcons.products),
    ProductControlSpec('unit', AppIcons.units),
    ProductControlSpec('color', AppIcons.colors),
    ProductControlSpec('size', AppIcons.sizeSystems),
    ProductControlSpec('status', AppIcons.checklist),
    ProductControlSpec('barcode', AppIcons.scan),
    ProductControlSpec('quantity', AppIcons.warehouses),
    ProductControlSpec('cost', AppIcons.cash),
    ProductControlSpec('price', AppIcons.payment),
    ProductControlSpec('print', AppIcons.tags),
  ];

  static int _indexOf(String id) {
    final index = specs.indexWhere((spec) => spec.id == id);
    return index < 0 ? specs.length : index;
  }

  static AppIconData iconOf(String id) {
    final index = _indexOf(id);
    return index < specs.length ? specs[index].icon : AppIcons.more;
  }

  static bool isOn(String id, ProductControlSurface surface) {
    final index = _indexOf(id);
    return index == specs.length || specs[index].surfaces.contains(surface);
  }

  static List<T> arrange<T>(
    Iterable<T> items,
    String Function(T) idOf,
    ProductControlSurface surface,
  ) => [
    for (final item in items)
      if (isOn(idOf(item), surface)) item,
  ]..sort((a, b) => _indexOf(idOf(a)).compareTo(_indexOf(idOf(b))));

  /// Maps a product-page sales-units action name to its control id.
  static String idForAction(String action) => switch (action) {
    'unit' || 'color' || 'size' || 'status' => action,
    'generateBarcode' || 'factoryBarcode' => 'barcode',
    'accountingCost' || 'marketCost' || 'marketCostHistory' => 'cost',
    'labels' || 'priceCards' => 'print',
    _ => 'price',
  };
}
