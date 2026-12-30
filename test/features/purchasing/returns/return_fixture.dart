import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/purchasing/returns/data/return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:mocktail/mocktail.dart';

class ReturnApiFake extends Fake implements IApiClient {}

const returnPermissions = {
  Permission('purchasing.view'),
  Permission('purchasing.return'),
  Permission('costs.view'),
  Permission('finance.payments'),
  Permission('inventory.view'),
};

AccessSnapshot returnSnapshot({
  Set<Permission> permissions = returnPermissions,
  bool operate = true,
}) => AccessSnapshot(
  userId: 'buyer',
  username: 'buyer',
  email: null,
  isSuperAdmin: false,
  roles: const [],
  permissions: permissions,
  posTerminals: const [],
  branches: [
    AccessBranch(
      id: 1,
      code: 'B',
      name: 'Branch',
      canView: true,
      canOperate: operate,
    ),
  ],
  warehouses: const [
    AccessWarehouse(
      id: 2,
      code: 'DMG',
      name: 'Damaged warehouse',
      type: 'DAMAGED',
      branchId: 1,
      isSellable: false,
    ),
    AccessWarehouse(
      id: 3,
      code: 'MAIN',
      name: 'Main warehouse',
      type: 'STORE',
      branchId: 1,
      isSellable: true,
    ),
  ],
);

ReturnInvoice originalInvoice({
  String discount = '0',
  String lineDiscount = '0',
  String purchased = '3',
  String returned = '1',
}) => ReturnInvoice(
  option: const ReturnInvoiceOption(4, 'PUR-4', 'Supplier', 1),
  supplierId: 5,
  currencyId: 1,
  currencyCode: 'USD',
  date: DateTime.utc(2026, 12, 20),
  discount: Decimal.parse(discount),
  lines: [
    ReturnInvoiceLine(
      id: 10,
      variantId: 20,
      productId: 30,
      product: 'Product',
      variant: 'Blue / M',
      quantity: Decimal.parse(purchased),
      returned: Decimal.parse(returned),
      cost: Decimal.parse('12.345'),
      tax: Decimal.parse('0.00015'),
      discount: Decimal.parse(lineDiscount),
    ),
  ],
);

class ReturnRepositoryFake extends ReturnRepository {
  ReturnRepositoryFake() : super(ReturnApiFake());
  String quoted = '12.3451';
  int reservations = 0;
  @override
  Future<int?> findRequest(
    String request,
    int branch,
    ReturnAccess access,
  ) async => savedDraft?.requestId == request ? 7 : null;
  @override
  Future<ReturnQuote> quote(PurchaseReturn record, ReturnAccess access) async =>
      (
        net: Money.parse('12.345', record.currencyId),
        tax: Money.parse('0.0001', record.currencyId),
        total: Money.parse(quoted, record.currencyId),
      );
  @override
  Future<bool> availableForPost(
    PurchaseReturn record,
    ReturnAccess access,
  ) async => available > Decimal.zero;
  @override
  Future<ReturnRefund> reserve(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    reservations++;
    return allocated ?? const ReturnRefund(42, null, posted: false);
  }

  ReturnInvoice original = originalInvoice();
  Decimal available = Decimal.fromInt(2);
  ReturnDraft? savedDraft;
  ReturnRefund? allocated;
  int? refundId;
  bool posted = false;
  Object? saveFailure, refundFailure, linkFailure, postFailure;
  int saves = 0, links = 0, posts = 0, stockChecks = 0;
  int version = 0;

  @override
  Future<ReturnInvoice> invoice(int id, ReturnAccess access) async => original;

  @override
  Future<PaginatedResult<ReturnInvoiceOption>> invoiceOptions(
    ReturnAccess access, {
    int? warehouse,
    int? variant,
    String search = '',
    int page = 1,
  }) async => PaginatedResult(
    items: [original.option],
    totalCount: 1,
    currentPage: 1,
    totalPages: 1,
  );

  @override
  Future<PurchaseReturn> detail(int id, ReturnAccess access) async {
    final draft = savedDraft;
    if (draft == null) throw const NotFoundFailure();
    return PurchaseReturn(
      id: id,
      number: 'RET-7',
      invoiceId: original.option.id,
      invoiceNumber: original.option.number,
      supplierId: original.supplierId,
      supplier: original.option.supplier,
      branch: 1,
      warehouse: draft.warehouse!,
      currencyId: original.currencyId,
      currencyCode: original.currencyCode,
      date: draft.date,
      version: '$version',
      status: posted ? ReturnStatus.posted : ReturnStatus.draft,
      settlement: draft.settlement,
      reason: draft.reason,
      notes: draft.notes,
      refundId: refundId,
      refundNumber: allocated?.number,
    );
  }

  @override
  Future<List<ReturnLine>> lines(
    PurchaseReturn record,
    ReturnAccess access,
  ) async => [
    for (final e in savedDraft!.parsed!.entries)
      ReturnLine(
        e.key,
        20,
        original.lines.first.variant,
        e.value,
        Money(original.lines.first.cost, 1),
      ),
  ];

  @override
  Future<Map<int, Decimal>> stock(
    ReturnInvoice invoice,
    int warehouse,
    ReturnAccess access,
  ) async {
    stockChecks++;
    return {20: available};
  }

  @override
  Future<int> save(
    ReturnDraft draft,
    ReturnInvoice invoice,
    ReturnAccess access, {
    PurchaseReturn? record,
  }) async {
    saves++;
    if (saveFailure case final failure?) throw failure;
    savedDraft = draft;
    version++;
    return 7;
  }

  @override
  Future<ReturnRefund?> refund(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (refundFailure case final failure?) throw failure;
    return allocated;
  }

  @override
  Future<void> checkRefundService(
    PurchaseReturn record,
    ReturnAccess access,
  ) async {
    if (saveFailure case final failure?) throw failure;
  }

  @override
  Future<void> link(
    PurchaseReturn record,
    ReturnRefund refund,
    ReturnAccess access,
  ) async {
    links++;
    if (linkFailure case final failure?) throw failure;
    refundId = refund.id;
    version++;
  }

  @override
  Future<void> post(PurchaseReturn record, ReturnAccess access) async {
    posts++;
    if (postFailure case final failure?) throw failure;
    posted = true;
    version++;
  }
}
