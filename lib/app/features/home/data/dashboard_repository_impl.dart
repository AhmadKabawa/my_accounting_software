import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding_method.dart';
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
    DateTime asOf, {
    DashboardPeriod period = DashboardPeriod.today,
  }) async {
    final window = period.at(asOf);
    final branch = 'eq.${scope.branch}';
    final warehouses = 'in.(${scope.warehouses.join(',')})';
    if ((indicator == Indicator.lowStock || indicator == Indicator.inbound) &&
        scope.warehouses.isEmpty) {
      return Left(PermissionFailure());
    }
    switch (indicator) {
      case Indicator.sales:
        return _activity(branch, window, scope.showSalesAmounts);
      case Indicator.receipts:
      case Indicator.supplierPayments:
        final from = window.start.toUtc().toIso8601String();
        final until = window.until.toUtc().toIso8601String();
        return _count(_payments, {
          'select': 'id',
          'branch_id': branch,
          'status': 'eq.POSTED',
          'reversal_of_payment_id': 'is.null',
          'payment_type': indicator == Indicator.receipts
              ? 'eq.CUSTOMER_RECEIPT'
              : 'eq.SUPPLIER_PAYMENT',
          'and': '(payment_date.gte.$from,payment_date.lt.$until)',
        });
      case Indicator.postedPurchases:
        final from = DateOnly.toApiString(window.start);
        final to = DateOnly.toApiString(window.end);
        return _count(_purchases, {
          'select': 'id',
          'branch_id': branch,
          'doc_status': 'eq.POSTED',
          'and': '(invoice_date.gte.$from,invoice_date.lte.$to)',
        });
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

  Future<Either<Failure, DashboardValue>> _activity(
    String branch,
    DashboardWindow window,
    bool showAmounts,
  ) async {
    final from = DateOnly.toApiString(window.chartStart);
    final to = DateOnly.toApiString(window.end);
    final response = await api.getPaginated<SalesRow?>(
      _sales,
      parser: PaginatedParserPresets.supabase,
      queryParameters: {
        'select': showAmounts
            ? 'sale_day,invoices_count,currency_id,total_amount:total_amount::text'
            : 'sale_day,invoices_count',
        'branch_id': branch,
        'and': '(sale_day.gte.$from,sale_day.lte.$to)',
      },
      fromJson: (json) {
        final raw = json['sale_day'];
        final day = raw is String ? DateOnly.fromApiString(raw) : null;
        final count = json['invoices_count'];
        if (day == null ||
            count is! int ||
            count < 0 ||
            day.isBefore(window.chartStart) ||
            day.isAfter(window.end)) {
          return null;
        }
        Money? amount;
        if (showAmounts && !day.isBefore(window.start)) {
          final id = json['currency_id'];
          final text = json['total_amount'];
          if (id is! int || id <= 0 || text is! String) return null;
          try {
            amount = Money.parse(text, id);
          } on FormatException {
            return null;
          }
        }
        return (day: day, count: count, amount: amount);
      },
      page: 1,
      limit: 1000,
    );
    return response.toEither().fold((failure) => Left(failure), (page) async {
      if (!page.totalIsExact ||
          page.isFromCache ||
          page.totalCount != page.items.length ||
          page.items.contains(null)) {
        return const Left(UnexpectedFailure());
      }
      final rows = page.items.cast<SalesRow>();
      final ids = {
        for (final row in rows)
          if (row.amount case final amount?) amount.currencyId,
      };
      if (ids.isEmpty) return Right(DashboardValue.sales(window, rows)!);
      final currencies = await api.getPaginated<CurrencyDisplay?>(
        const AppEndpoint('/rest/v1/currencies'),
        parser: PaginatedParserPresets.supabase,
        queryParameters: {
          'select': 'id,code,decimal_places,rounding_method',
          'id': 'in.(${ids.join(',')})',
        },
        fromJson: (row) {
          final id = row['id'];
          final code = row['code'];
          final places = row['decimal_places'];
          final method = row['rounding_method'];
          if (id is! int ||
              !ids.contains(id) ||
              code is! String ||
              code.trim().isEmpty ||
              places is! int ||
              places < 0 ||
              places > MoneyRounding.maxDecimalPlaces ||
              method is! String) {
            return null;
          }
          try {
            return CurrencyDisplay(
              currencyId: id,
              decimalPlaces: places,
              roundingMethod: MoneyRoundingMethod.fromCode(method),
              label: code,
            );
          } on FormatException {
            return null;
          }
        },
        page: 1,
        limit: ids.length,
      );
      return currencies.toEither().flatMap((result) {
        if (!result.totalIsExact ||
            result.isFromCache ||
            result.totalCount != ids.length ||
            result.items.length != ids.length ||
            result.items.contains(null)) {
          return const Left(UnexpectedFailure());
        }
        final displays = {
          for (final item in result.items.cast<CurrencyDisplay>())
            item.currencyId: item,
        };
        final sales = DashboardValue.sales(window, rows, currencies: displays);
        return sales == null ? const Left(UnexpectedFailure()) : Right(sales);
      });
    });
  }
}
