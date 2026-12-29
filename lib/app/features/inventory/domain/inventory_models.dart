import 'package:equatable/equatable.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';

class InventoryScope extends Equatable {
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

  @override
  List<Object?> get props => [
    snapshot?.userId,
    snapshot?.isSuperAdmin,
    canRead,
    canSeeCosts,
    can(const Permission('catalog.view')),
    {
      for (final warehouse in warehouses)
        (warehouse.id, warehouse.branchId, warehouse.type),
    },
  ];
}

enum StockTab { balances, low, transit }

enum StockSort { product, quantity, date, variantCount }

enum StockDirection {
  incoming('IN'),
  outgoing('OUT');

  const StockDirection(this.code);
  final String code;
}

class InventoryQuery extends Equatable implements PagedQuery<InventoryQuery> {
  const InventoryQuery({
    this.tab = StockTab.balances,
    this.search = '',
    this.sort,
    this.ascending = true,
    this.direction,
    this.warehouse,
    this.product,
    this.variant,
    this.damaged = false,
    this.page = 1,
    this.pageSize = 25,
    this.history = false,
  });
  final StockTab tab;
  final StockSort? sort;
  final bool ascending;
  final StockDirection? direction;
  final int? warehouse, product, variant;
  final bool damaged, history;
  @override
  final int page, pageSize;
  @override
  final String search;
  @override
  bool get hasActiveFilters =>
      warehouse != null ||
      product != null ||
      (!history && variant != null) ||
      damaged ||
      search.isNotEmpty ||
      direction != null;
  InventoryQuery change({
    StockTab? tab,
    String? search,
    StockSort? sort,
    bool? ascending,
    StockDirection? direction,
    bool clearSort = false,
    bool clearDirection = false,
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
    search: search ?? this.search,
    sort: clearSort ? null : sort ?? this.sort,
    ascending: ascending ?? this.ascending,
    direction: clearDirection ? null : direction ?? this.direction,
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
  InventoryQuery withSearch(String value) => change(search: value);
  @override
  InventoryQuery cleared() => InventoryQuery(
    tab: tab,
    pageSize: pageSize,
    history: history,
    variant: history ? variant : null,
    sort: sort,
    ascending: ascending,
  );
  @override
  List<Object?> get props => [
    tab,
    search,
    sort,
    ascending,
    direction,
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
    this.stockUnit,
  });
  final int id, product;
  final String name, sku;
  final String? color, size;
  final StockUnit? stockUnit;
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

/// Source of a stock movement produced by posting a count adjustment.
typedef StockAdjustmentReference = ({int? id, int warehouseId});

typedef StockUnit = ({int id, String name});

typedef StockBalancePartition = ({
  StockUnit unit,
  Decimal available,
  Decimal reserved,
});

class StockProductBalance {
  const StockProductBalance(this.partitions, {required this.hasUnknownUnits});
  final List<StockBalancePartition> partitions;
  final bool hasUnknownUnits;
}
