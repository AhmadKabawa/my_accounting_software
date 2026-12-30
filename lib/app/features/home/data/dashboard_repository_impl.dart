import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/date/date_only.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_parser.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  const DashboardRepositoryImpl(this.api);

  final IApiClient api;

  static const _sales = AppEndpoint('/rest/v1/v_sales_daily');
  static const _shift = AppEndpoint('/rest/v1/v_pos_session_summary');
  static const _stock = AppEndpoint('/rest/v1/v_low_stock');
  static const _transfers = AppEndpoint('/rest/v1/stock_transfers');
  static const _purchases = AppEndpoint('/rest/v1/purchase_invoices');
  static const _payments = AppEndpoint('/rest/v1/payments');

  @override
  Future<Either<Failure, DashboardValue>> read(
    Indicator indicator,
    DashboardScope scope,
    DateTime asOf,
  ) async {
    final branch = 'eq.${scope.branch}';
    final warehouses = 'in.(${scope.warehouses.join(',')})';
    if ((indicator == Indicator.lowStock || indicator == Indicator.inbound) &&
        scope.warehouses.isEmpty) {
      return Left(PermissionFailure());
    }
    switch (indicator) {
      case Indicator.sales:
        return _week(branch, asOf);
      case Indicator.shift:
        return _count(_shift, {
          'select': scope.showShiftSales
              ? 'pos_session_id,invoices_count'
              : 'pos_session_id',
          'branch_id': branch,
          'cashier_user_id': 'eq.${scope.user}',
          'status': 'eq.OPEN',
        }, shiftSales: scope.showShiftSales);
      case Indicator.lowStock:
        return _count(_stock, {
          'select': 'variant_id',
          'branch_id': branch,
          'warehouse_id': warehouses,
        });
      case Indicator.inbound:
        return _count(_transfers, {
          'select': 'id',
          'to_warehouse_id': warehouses,
          'status': 'eq.IN_TRANSIT',
        });
      case Indicator.purchases:
        return _count(_purchases, {
          'select': 'id',
          'branch_id': branch,
          'doc_status': 'eq.DRAFT',
        });
      case Indicator.vouchers:
        return _count(_payments, {
          'select': 'id',
          'branch_id': branch,
          'status': 'eq.DRAFT',
        });
    }
  }

  Future<Either<Failure, DashboardValue>> _count(
    AppEndpoint path,
    Map<String, String> filters, {
    bool shiftSales = false,
  }) async {
    final response = await api.getPaginated<int?>(
      path,
      parser: PaginatedParserPresets.supabase,
      queryParameters: filters,
      fromJson: (row) => shiftSales ? row['invoices_count'] as int? : null,
      page: 1,
      limit: 1,
    );
    return response.toEither().flatMap((page) {
      if (!page.totalIsExact ||
          page.isFromCache ||
          page.totalCount < 0 ||
          page.items.isEmpty != (page.totalCount == 0)) {
        return const Left(UnexpectedFailure());
      }
      if (path == _shift && page.totalCount > 1) {
        return const Left(UnexpectedFailure());
      }
      final invoices = page.items.firstOrNull;
      if (shiftSales &&
          page.totalCount > 0 &&
          (invoices == null || invoices < 0)) {
        return const Left(UnexpectedFailure());
      }
      return Right(DashboardValue(page.totalCount, shiftInvoices: invoices));
    });
  }

  Future<Either<Failure, DashboardValue>> _week(
    String branch,
    DateTime end,
  ) async {
    final from = DateOnly.toApiString(DashboardValue.start(end));
    final to = DateOnly.toApiString(end);
    final response = await api.getPaginated<DailyCount?>(
      _sales,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': 'sale_day,invoices_count',
        'branch_id': branch,
        'and': '(sale_day.gte.$from,sale_day.lte.$to)',
      },
      fromJson: (json) {
        final day = DateOnly.fromApiString(json['sale_day'] as String?);
        final count = json['invoices_count'];
        return day != null && count is int ? (day: day, count: count) : null;
      },
      page: 1,
      limit: 1000,
    );
    return response.toEither().flatMap((page) {
      if (!page.totalIsExact ||
          page.isFromCache ||
          page.totalCount != page.items.length ||
          page.items.contains(null)) {
        return const Left(UnexpectedFailure());
      }
      final sales = DashboardValue.sales(end, page.items.cast<DailyCount>());
      return sales == null ? const Left(UnexpectedFailure()) : Right(sales);
    });
  }
}
