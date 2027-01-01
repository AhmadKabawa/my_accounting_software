import '../adjustments/data/count_catalog_repository.dart';
import '../adjustments/data/count_repository.dart';
import '../adjustments/domain/count_catalog.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/core/network/postgrest_helpers.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_models.dart';

part 'inventory_product_balances_remote.dart';

typedef StockRow = Map<String, dynamic>;
typedef StockUnitCost = ({Money money, CurrencyDisplay currency});

class InventoryRepository {
  const InventoryRepository(this.api);
  final IApiClient api;
  Future<Either<Failure, List<CountVariant>>> picker(
    int warehouse, String query, int? after, int? product, List<int>? favorites,
  ) => CountRepository(api).searchVariants(
    warehouse, query, after, product, favorites, const {}, activeOnly: false,
  );
  static const balanceColumns =
      'warehouse_id,warehouse_name,variant_id,sku,variant_name,product_id,product_name,quantity_available,quantity_reserved,min_quantity';
  static const transitColumns =
      'transfer_id,transfer_item_id,transfer_number,from_warehouse_id,to_warehouse_id,variant_id,sku,variant_name,quantity_in_transit,shipped_at';
  static const movementColumns =
      'id,variant_id,warehouse_id,movement_type,direction,quantity,reference_type,reference_id,movement_date';
  static String endpoint(InventoryQuery q) => q.history
      ? 'stock_movements'
      : switch (q.tab) {
          StockTab.balances => 'v_stock_available',
          StockTab.low => 'v_low_stock',
          StockTab.transit => 'v_stock_in_transit',
        };
  static Map<String, dynamic> parameters(
    InventoryQuery q,
    List<int> warehouses,
    StockLookups lookups,
  ) {
    final ids = warehouses.join(',');
    final transit = !q.history && q.tab == StockTab.transit;
    final variants = lookups.variants
        .where((v) => v.product == q.product)
        .map((v) => v.id)
        .join(',');
    final term = PostgrestValue.escapeLike(q.search.trim());
    final number = int.tryParse(q.search.trim());
    final scope = '(from_warehouse_id.in.($ids),to_warehouse_id.in.($ids))';
    final match = q.history
        ? [
            'movement_type.ilike."*$term*"',
            'reference_type.ilike."*$term*"',
            if (number != null) 'reference_id.eq.$number',
          ]
        : [
            'sku.ilike."*$term*"',
            'variant_name.ilike."*$term*"',
            if (transit)
              'transfer_number.ilike."*$term*"'
            else
              'product_name.ilike."*$term*"',
          ];
    final searchFilter = '(${match.join(',')})';
    return {
      'select': q.history
          ? movementColumns
          : transit
          ? transitColumns
          : balanceColumns,
      if (transit && term.isNotEmpty)
        'and': '(or$scope,or$searchFilter)'
      else if (transit)
        'or': scope
      else ...{
        'warehouse_id': 'in.($ids)',
        if (term.isNotEmpty) 'or': searchFilter,
      },
      if (q.history && q.direction != null)
        'direction': 'eq.${q.direction!.code}',
      if (q.variant != null)
        'variant_id': 'eq.${q.variant}'
      else if (transit && q.product != null)
        'variant_id': 'in.($variants)',
      if (!transit && !q.history && q.product != null)
        'product_id': 'eq.${q.product}',
      'order': _order(q, transit),
    };
  }

  static StockRow movementRow(Map<String, dynamic> json) {
    if (json['reference_type'] != 'STOCK_ADJ' || json['warehouse_id'] is! int) {
      return json;
    }
    final id = json['reference_id'];
    final StockAdjustmentReference source = (
      id: id is int ? id : null,
      warehouseId: json['warehouse_id'] as int,
    );
    return {...json, 'adjustment_source': source};
  }

  static String _order(InventoryQuery q, bool transit) {
    final defaultOrder = q.history
        ? 'movement_date.desc,id.desc'
        : transit
        ? 'shipped_at.desc,transfer_item_id.desc'
        : 'product_name.asc,variant_id.asc,warehouse_id.asc';
    final sort = q.sort;
    if (sort == null) return defaultOrder;
    final column = switch (sort) {
      StockSort.quantity =>
        q.history
            ? 'quantity'
            : transit
            ? 'quantity_in_transit'
            : 'quantity_available',
      StockSort.product || StockSort.variantCount =>
        q.history
            ? 'variant_id'
            : transit
            ? 'variant_name'
            : 'product_name',
      StockSort.date =>
        q.history
            ? 'movement_date'
            : transit
            ? 'shipped_at'
            : 'variant_id',
    };
    final tieBreak = q.history
        ? 'id.desc'
        : transit
        ? 'transfer_item_id.desc'
        : 'variant_id.asc,warehouse_id.asc';
    final order = q.ascending ? 'asc' : 'desc';
    return '$column.$order.nullslast,$tieBreak';
  }

  Future<Either<Failure, PaginatedResult<StockRow>>> read(
    InventoryQuery q,
    InventoryScope scope,
    StockLookups options,
  ) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    final ids = scope.ids(q);
    if (ids.isEmpty ||
        (q.tab == StockTab.transit &&
            q.product != null &&
            !options.variants.any((v) => v.product == q.product))) {
      return Right(
        PaginatedResult(
          items: const [],
          totalCount: 0,
          currentPage: q.page,
          totalPages: 1,
        ),
      );
    }
    if (!q.history && q.tab == StockTab.balances && q.sort != StockSort.quantity) {
      final products = await _fetchProductBalances(api, q, ids);
      switch (products) {
        case ApiFailure(exception: ApiException(errorCode: 'PGRST202')):
          break;
        default:
          return products.toEither();
      }
    }
    final page = await api.getPaginated<StockRow>(
      AppEndpoint('/rest/v1/${endpoint(q)}'),
      fromJson: q.history ? movementRow : (j) => j,
      queryParameters: parameters(q, ids, options),
      parser: PaginatedParserPresets.supabase,
      page: q.page,
      limit: q.pageSize,
    );
    return page.toEither();
  }

  Future<Either<Failure, PaginatedResult<StockRow>>> productVariants(
    InventoryQuery query,
    InventoryScope scope, {
    required int productId,
    required int page,
  }) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    return (await _fetchProductBalances(
      api,
      query.withPage(page),
      scope.ids(query),
      productId: productId,
    )).toEither();
  }

  Future<Either<Failure, List<StockRow>>> _all(
    String table,
    Map<String, dynamic> params,
  ) async {
    final rows = <StockRow>[];
    for (var index = 1; ; index++) {
      final result = await api.getPaginated<StockRow>(
        AppEndpoint('/rest/v1/$table'),
        fromJson: (j) => j,
        queryParameters: params,
        parser: PaginatedParserPresets.supabase,
        page: index,
        limit: 100,
      );
      switch (result) {
        case ApiFailure<PaginatedResult<StockRow>>():
          return result.toEither().map((_) => rows);
        case ApiSuccess<PaginatedResult<StockRow>>(:final data):
          rows.addAll(data.items);
          if (!data.hasNextPage) return Right(rows);
      }
    }
  }

  Future<Either<Failure, StockLookups>> lookups(
    InventoryScope scope, {
    int? variant,
  }) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    if (variant != null) return _variantLookup(variant);
    final products = await _all('products', {
      'select': 'id,name',
      'order': 'id.asc',
    });
    return products.fold<Future<Either<Failure, StockLookups>>>(
      (e) async => Left(e),
      (p) async {
        final variants = await _all('product_variants', {
          'select':
              'id,product_id,variant_name,sku,product_color_id,size_id,'
              'unit_id,unit:units(name)',
          'order': 'id.asc',
        });
        return variants.fold<Future<Either<Failure, StockLookups>>>(
          (e) async => Left(e),
          (v) async {
            final colors = await _all('product_colors', {
              'select': 'id,name',
              'order': 'id.asc',
            });
            final sizes = await _all('sizes', {
              'select': 'id,name',
              'order': 'id.asc',
            });
            return colors.fold<Either<Failure, StockLookups>>(
              (e) => Left(e),
              (c) => sizes.map((s) {
                final colorNames = {
                  for (final row in c) row['id']: row['name'] as String,
                };
                final sizeNames = {
                  for (final row in s) row['id']: row['name'] as String,
                };
                return StockLookups(
                  p
                      .map(
                        (j) =>
                            StockProduct(j['id'] as int, j['name'] as String),
                      )
                      .toList(),
                  v
                      .map(
                        (j) => StockVariant(
                          j['id'] as int,
                          j['product_id'] as int,
                          j['variant_name'] as String? ?? '',
                          j['sku'] as String,
                          color: colorNames[j['product_color_id']],
                          size: sizeNames[j['size_id']],
                          stockUnit: _stockUnit(j),
                        ),
                      )
                      .toList(),
                );
              }),
            );
          },
        );
      },
    );
  }

  Future<Either<Failure, StockLookups>> _variantLookup(int variant) async {
    final result = await api.get<StockLookups>(
      const AppEndpoint('/rest/v1/product_variants'),
      queryParameters: {
        'id': 'eq.$variant',
        'select':
            'id,product_id,variant_name,sku,product:products(name),'
            'color:product_colors(name),size:sizes(name)',
        'limit': '1',
      },
      fromJsonList: (rows) {
        if (rows.isEmpty) return const StockLookups([], []);
        final row = rows.single as Map;
        final product = row['product_id'] as int;
        String? nameOf(String field) =>
            (row[field] as Map?)?['name'] as String?;
        return StockLookups(
          [if (nameOf('product') case final name?) StockProduct(product, name)],
          [
            StockVariant(
              row['id'] as int,
              product,
              row['variant_name'] as String? ?? '',
              row['sku'] as String,
              color: nameOf('color'),
              size: nameOf('size'),
            ),
          ],
        );
      },
    );
    return result.toEither();
  }

  Future<Either<Failure, Map<int, StockUnitCost>>> costs(
    InventoryScope scope,
    List<StockRow> rows,
    bool Function() current,
  ) async {
    if (!scope.canSeeCosts || !current() || rows.isEmpty)
      return const Right({});
    final ids = rows.map((r) => r['id']).join(',');
    final costs = await _all('v_stock_movements_costs', {
      'select': 'id,unit_cost,currency_id',
      'id': 'in.($ids)',
      'warehouse_id': 'in.(${scope.warehouses.map((w) => w.id).join(',')})',
      'order': 'id.asc',
    });
    if (!current()) return const Left(PermissionFailure());
    if (costs.isLeft()) return costs.map((_) => <int, StockUnitCost>{});
    final currencies = await _all('currencies', {
      'select': 'id,code,decimal_places',
      'order': 'id.asc',
    });
    if (!current()) return const Left(PermissionFailure());
    return currencies.map((all) {
      final displays = {
        for (final currency in all)
          currency['id']: CurrencyDisplay(
            currencyId: currency['id'] as int,
            label: currency['code'] as String,
            decimalPlaces: currency['decimal_places'] as int,
          ),
      };
      return {
        for (final cost in costs.getOrElse(() => []))
          if (cost['unit_cost'] != null)
            if (displays[cost['currency_id']] case final currency?)
              cost['id'] as int: (
                money: Money.fromRaw(cost['unit_cost'], currency.currencyId),
                currency: currency,
              ),
      };
    });
  }

  static StockUnit? _stockUnit(StockRow row) {
    final id = row['unit_id'];
    final related = row['unit'];
    final name = related is Map ? related['name'] : null;
    return id is int && id > 0 && name is String && name.trim().isNotEmpty
        ? (id: id, name: name)
        : null;
  }

  /// Reads one explicitly selected product in one request. The variant list
  /// has its own pagination; a truncated detail response cannot supply totals.
  Future<Either<Failure, StockProductBalance>> productBalance(
    InventoryQuery query,
    InventoryScope scope,
    StockLookups lookups,
  ) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    final product = query.product;
    final warehouses = scope.ids(query).toSet();
    if (product == null ||
        product <= 0 ||
        query.history ||
        query.tab != StockTab.balances ||
        query.variant != null ||
        query.search.trim().isNotEmpty ||
        warehouses.isEmpty) {
      return const Left(ValidationFailure());
    }

    // CAT-10 bounds one product detail read. If the view has more
    // variant/warehouse rows, keep the paged records and omit the totals.
    const detailLimit = 500;
    final result = await api.getPaginated<StockRow>(
      const AppEndpoint('/rest/v1/v_stock_available'),
      fromJson: (json) => json,
      queryParameters: {
        'select':
            'product_id,variant_id,warehouse_id,'
            'quantity_available:quantity_available::text,'
            'quantity_reserved:quantity_reserved::text',
        'product_id': 'eq.$product',
        'warehouse_id': 'in.(${warehouses.join(',')})',
        'order': 'variant_id.asc,warehouse_id.asc',
      },
      parser: PaginatedParserPresets.supabase,
      page: 1,
      limit: detailLimit,
    );
    return result.toEither().fold(Left.new, (page) {
      if (!page.totalIsExact ||
          page.currentPage != 1 ||
          page.hasNextPage ||
          page.items.length != page.totalCount ||
          page.totalCount > detailLimit) {
        return const Left(UnexpectedFailure());
      }
      final units = {
        for (final variant in lookups.variants)
          if (variant.product == product) variant.id: variant.stockUnit,
      };
      final seen = <(int, int)>{};
      final partitions = <int, StockBalancePartition>{};
      var hasUnknownUnits = false;
      for (final row in page.items) {
        final variant = row['variant_id'];
        final warehouse = row['warehouse_id'];
        final available = Decimal.tryParse('${row['quantity_available']}');
        final reserved = Decimal.tryParse('${row['quantity_reserved']}');
        if (row['product_id'] != product ||
            variant is! int ||
            warehouse is! int ||
            !warehouses.contains(warehouse) ||
            !seen.add((variant, warehouse)) ||
            available == null ||
            reserved == null) {
          return const Left(UnexpectedFailure());
        }
        final unit = units[variant];
        if (unit == null) {
          hasUnknownUnits = true;
          continue;
        }
        final previous = partitions[unit.id];
        partitions[unit.id] = (
          unit: unit,
          available: (previous?.available ?? Decimal.zero) + available,
          reserved: (previous?.reserved ?? Decimal.zero) + reserved,
        );
      }
      final values = partitions.values.toList()
        ..sort((a, b) => a.unit.id.compareTo(b.unit.id));
      return Right(
        StockProductBalance(
          List.unmodifiable(values),
          hasUnknownUnits: hasUnknownUnits,
        ),
      );
    });
  }

  Future<Either<Failure, String>> summary(
    int variant,
    InventoryScope scope,
  ) async {
    if (!scope.canRead) return const Left(PermissionFailure());
    if (scope.warehouses.isEmpty) return const Right('0');
    final rows = await _all('v_stock_available', {
      'select': 'warehouse_id,quantity_available',
      'variant_id': 'eq.$variant',
      'warehouse_id': 'in.(${scope.warehouses.map((w) => w.id).join(',')})',
      'order': 'warehouse_id.asc',
    });
    return rows.map(
      (r) => r
          .fold(
            Decimal.zero,
            (sum, j) => sum + Decimal.parse(j['quantity_available'].toString()),
          )
          .toString(),
    );
  }
}
