import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

const inventoryPickerLimit = 100;
typedef InventorySearch = Future<Either<Failure, List<CountVariant>>> Function(
  int warehouse, String query, int? after, int? product, List<int>? favorites,
);

class CountVariant {
  const CountVariant({
    required this.id,
    required this.product,
    required this.sku,
    required this.name,
    required this.active,
    this.color,
    this.size,
    this.unit,
    this.colorId,
    this.sizeId,
    this.unitId,
  });
  final int id, product;
  final int? colorId, sizeId, unitId;
  final String sku, name;
  final String? color, size, unit;
  final bool active;
  String get label => [
    name,
    if (color != null) color!,
    if (size != null) size!,
    sku,
  ].where((s) => s.isNotEmpty).join(' / ');
}

class CountCatalog {
  const CountCatalog(
    this.variants,
    this.products,
    this.categories,
    this.categoryProducts, {this.search}
  );
  final InventorySearch? search;
  final Map<int, CountVariant> variants;
  final Map<int, String> products, categories;
  final Map<int, Set<int>> categoryProducts;
  Future<Failure?> hydrate(int warehouse, Iterable<int> ids) async {
    final lookup = search;
    if (lookup == null) return null;
    final missing = ids.where((id) => !variants.containsKey(id)).toSet().toList();
    for (var start = 0; start < missing.length; start += inventoryPickerLimit) {
      final batch = missing.skip(start).take(inventoryPickerLimit).toList();
      final result = await lookup(warehouse, '', null, null, batch);
      final error = result.fold((e) => e, (_) => null);
      if (error != null) return error;
      for (final row in result.getOrElse(() => [])) {
        variants[row.id] = row;
      }
    }
    return null;
  }

  List<CountVariant> productVariants(int product) =>
      variants.values.where((v) => v.product == product && v.active).toList();
}
