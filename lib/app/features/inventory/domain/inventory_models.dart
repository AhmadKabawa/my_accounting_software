import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

class InventoryScope {
  const InventoryScope(this.snapshot);
  final AccessSnapshot? snapshot;
  static const read = Permission('inventory.view');
  bool can(Permission permission) =>
      snapshot?.permissions.any((p) => p.covers(permission)) ?? false;
  bool get canRead => can(read);
  bool get canSeeCosts => canRead && can(const Permission('costs.view'));
  List<AccessWarehouse> get warehouses => !canRead
      ? const []
      : snapshot!.warehouses
            .where(
              (w) => (w.branchId == null || w.type == 'CENTRAL')
                  ? can(const Permission('warehouse.central.access'))
                  : snapshot!.viewableBranches.any((b) => b.id == w.branchId),
            )
            .toList();
  List<int> ids(InventoryQuery q) => warehouses
      .where(
        (w) =>
            (q.warehouse == null || w.id == q.warehouse) &&
            (!q.damaged || w.type == 'DAMAGED'),
      )
      .map((w) => w.id)
      .toList();
  String? warehouseName(int? id) =>
      warehouses.where((w) => w.id == id).firstOrNull?.name;
}

enum StockTab { balances, low, transit }

class InventoryQuery extends Equatable implements PagedQuery<InventoryQuery> {
  const InventoryQuery({
    this.tab = StockTab.balances,
    this.warehouse,
    this.product,
    this.variant,
    this.damaged = false,
    this.page = 1,
    this.pageSize = 25,
    this.history = false,
  });
  final StockTab tab;
  final int? warehouse, product, variant;
  final bool damaged, history;
  @override
  final int page, pageSize;
  @override
  String get search => '';
  @override
  bool get hasActiveFilters =>
      warehouse != null ||
      product != null ||
      (!history && variant != null) ||
      damaged;
  InventoryQuery change({
    StockTab? tab,
    int? warehouse,
    int? product,
    int? variant,
    bool? damaged,
    bool clearWarehouse = false,
    bool clearProduct = false,
    bool clearVariant = false,
    int? page,
    int? pageSize,
  }) => InventoryQuery(
    tab: tab ?? this.tab,
    warehouse: clearWarehouse ? null : warehouse ?? this.warehouse,
    product: clearProduct ? null : product ?? this.product,
    variant: clearVariant ? null : variant ?? this.variant,
    damaged: damaged ?? this.damaged,
    page: page ?? 1,
    pageSize: pageSize ?? this.pageSize,
    history: history,
  );
  @override
  InventoryQuery withPage(int value) => change(page: value);
  @override
  InventoryQuery withSearch(String value) => this;
  @override
  InventoryQuery cleared() => InventoryQuery(
    tab: tab,
    pageSize: pageSize,
    history: history,
    variant: history ? variant : null,
  );
  @override
  List<Object?> get props => [
    tab,
    warehouse,
    product,
    variant,
    damaged,
    page,
    pageSize,
    history,
  ];
}

class StockProduct {
  const StockProduct(this.id, this.name);
  final int id;
  final String name;
}

class StockVariant {
  const StockVariant(
    this.id,
    this.product,
    this.name,
    this.sku, {
    this.color,
    this.size,
  });
  final int id, product;
  final String name, sku;
  final String? color, size;
  String get displayName {
    final attributes = [
      if (color != null) color!,
      if (size != null) size!,
    ].join(' / ');
    if (attributes.isEmpty) return name.isEmpty ? sku : name;
    if (name.isEmpty || name == attributes) return attributes;
    return '$name ($attributes)';
  }
}

class StockLookups {
  const StockLookups(this.products, this.variants);
  final List<StockProduct> products;
  final List<StockVariant> variants;
  StockVariant? variant(int id) =>
      variants.where((v) => v.id == id).firstOrNull;
  String? productName(int? id) =>
      products.where((v) => v.id == id).firstOrNull?.name;
}
