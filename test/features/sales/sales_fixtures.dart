import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';

import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/sales/domain/sales_history.dart';
import 'package:accounting_software/app/features/sales/domain/sales_query.dart';
import 'package:accounting_software/app/features/sales/domain/sales_repository.dart';
import 'package:accounting_software/app/features/sales/domain/sales_return.dart';

Money dollars(String value) => Money.parse(value, 1);

final fixtureDate = DateTime.utc(2026, 12, 26, 10);
final invoice = salesInvoiceFixture();

SalesHistoryRow salesInvoiceFixture({
  int? customerId = 3,
  String? customer = 'زينة',
}) => (
  id: 11,
  saleId: 11,
  branchId: 2,
  customerId: customerId,
  sessionId: 4,
  number: 'INV-1234',
  invoiceNumber: 'INV-1234',
  customer: customer,
  cashier: 'Ahmad',
  branch: 'Damascus',
  date: fixtureDate,
  currency: const CurrencyDisplay(
    currencyId: 1,
    decimalPlaces: 2,
    label: 'USD',
  ),
  total: dollars('24'),
  paymentStatus: 'PAID',
  refundMethod: null,
  hasReturn: false,
);

final documentFixture = salesDocumentFixture([salesLineFixture(5, 'SKU-1234')]);

SalesHistoryLine salesLineFixture(
  int id,
  String sku, {
  int? productId,
  int? variantId,
}) => (
  id: id,
  productId: productId,
  variantId: variantId,
  product: 'معطف',
  sku: sku,
  color: 'أسود',
  size: 'M',
  quantity: Decimal.fromInt(2),
  returned: Decimal.zero,
  price: dollars('12'),
  discount: dollars('0'),
  net: dollars('24'),
  condition: null,
  reason: null,
  restock: null,
);

SalesHistoryDocument salesDocumentFixture(List<SalesHistoryLine> lines) => (
  row: invoice,
  invoiceCode: 'CODE-1234',
  notes: null,
  dueDate: null,
  exchangeRate: Decimal.one,
  subtotal: dollars('24'),
  discount: dollars('0'),
  tax: dollars('0'),
  rounding: dollars('0'),
  receipt: (
    branch: 'Damascus',
    cashier: 'Original cashier',
    customer: 'زينة',
    paid: dollars('24'),
    remaining: dollars('0'),
    lines: [
      (
        product: 'معطف وقت البيع',
        sku: 'SKU-1234',
        color: 'أسود',
        size: 'M',
        quantity: Decimal.fromInt(2),
        price: dollars('12'),
        net: dollars('24'),
      ),
    ],
    tenders: [
      (
        method: 'CASH',
        tender: (amount: dollars('25'), currency: invoice.currency),
        settled: dollars('24'),
      ),
    ],
    change: (amount: dollars('1'), currency: invoice.currency),
  ),
  canReturn: true,
  paymentsHidden: false,
  lines: lines,
  payments: [
    (
      id: 6,
      reference: null,
      method: 'CASH',
      type: 'DEBT',
      date: fixtureDate,
      amount: dollars('24'),
    ),
  ],
  returns: [],
);

final returnFixture = salesReturnFixture([
  returnLineFixture(5, 'SKU-1234', '01234'),
]);

ReturnableLine returnLineFixture(
  int id,
  String sku,
  String barcode, {
  int? productId,
  int? variantId,
}) => (
  id: id,
  productId: productId,
  variantId: variantId,
  product: 'معطف',
  sku: sku,
  color: 'أسود',
  size: 'M',
  sold: Decimal.fromInt(2),
  returned: Decimal.zero,
  remaining: Decimal.fromInt(2),
  refundPrice: dollars('12'),
  refundValue: dollars('24'),
  barcodes: [barcode],
);

SalesReturnContext salesReturnFixture(
  List<ReturnableLine> lines, {
  SalesHistoryRow? original,
  ReturnCustomerAssignment? assignment,
}) => (
  invoice: original ?? invoice,
  warehouseId: 8,
  sessionId: 4,
  paid: dollars('24'),
  cashLimit: dollars('24'),
  previousRefund: dollars('0'),
  rounding: MoneyRounding(decimalPlaces: 2),
  hasDamagedWarehouse: true,
  blockedReasons: {},
  customerAssignment: assignment,
  lines: lines,
);

class TestSalesRepository implements SalesRepository {
  TestSalesRepository({
    SalesHistoryDocument? history,
    SalesReturnContext? context,
  }) : history = history ?? documentFixture,
       context = context ?? returnFixture;

  final SalesHistoryDocument history;
  final SalesReturnContext context;

  final searchQueries = <SalesQuery>[];
  final submitted = <SalesReturnRequest>[];
  bool failFirst = false;

  @override
  Future<Either<Failure, SalesPage>> search(SalesQuery query) async {
    searchQueries.add(query);
    final found =
        !query.returns &&
        invoice.number.toLowerCase().contains(query.search.toLowerCase());
    return Right((
      page: PaginatedResult(
        items: [if (found) invoice],
        totalCount: found ? 1 : 0,
        currentPage: query.page,
        totalPages: found ? 1 : 0,
      ),
      secondaryCount: 0,
    ));
  }

  @override
  Future<Either<Failure, PaginatedResult<SalesFilterOption>>> options(
    SalesFilter filter, {
    required bool returns,
    required int page,
    required String search,
  }) async => Right(
    PaginatedResult(
      items: const [],
      totalCount: 0,
      currentPage: page,
      totalPages: 0,
    ),
  );

  @override
  Future<Either<Failure, SalesHistoryDocument>> document(
    int id, {
    required bool returns,
  }) async => Right(history);

  @override
  Future<Either<Failure, SalesReturnContext>> returnContext(int saleId) async =>
      Right(context);

  @override
  Future<Either<Failure, PaginatedResult<ReturnCustomer>>> returnCustomers({
    required String search,
    required int page,
  }) async => Right(
    PaginatedResult(
      items: const [(id: 55, label: 'Customer option', phone: '0999000000')],
      totalCount: 1,
      currentPage: page,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, ReturnCustomer>> quickAddReturnCustomer({
    required String name,
    required String phone,
    required bool canRead,
  }) async => Right((id: 56, label: name, phone: phone));

  @override
  Future<Either<Failure, PostedSalesReturn>> submit(
    SalesReturnRequest request,
  ) async {
    submitted.add(request);
    if (failFirst && submitted.length == 1) return const Left(NetworkFailure());
    return Right((
      id: 18,
      number: 'RET-18',
      amount: dollars('12'),
      paymentId: 9,
      customer: null,
    ));
  }
}
