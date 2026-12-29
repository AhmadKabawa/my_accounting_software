import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/data/payment_lookups_impl.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';

class _Api extends Fake implements IApiClient {}

const longName =
    'مستودع المدينة الرئيسي للعمليات التجارية الدولية · International trading and financial services';

class VoucherRefs extends PaymentLookupsImpl {
  VoucherRefs() : super(_Api()) {
    policy.addAll({
      'PAYMENT_LOCAL': 'SELL',
      'PAYMENT_USD': 'SELL',
      'RECEIPT_LOCAL': 'SELL',
      'RECEIPT_USD': 'BUY',
    });
  }
  @override
  Future<Map<int, List<Money>>> balancesForBranch(int branch) async => const {};

  @override
  Future<void> load({bool filters = false}) async {
    base = 1;
    parties.addAll({1: longName, 2: 'Customer', 3: 'Dual role'});
    supplierParties.addAll({1, 3});
    customerParties.addAll({2, 3});
    reasons.addAll({9: 'Supplier reason', 10: 'Customer reason'});
    reasonTypes.addAll({9: 'SUPPLIER_PAYMENT', 10: 'CUSTOMER_RECEIPT'});
    codes[1] = 'USD';
    accounts[1] = longName;
    rounding[1] = MoneyRounding(decimalPlaces: 2);
  }
}

final amount = Money.parse('123456789012.34', 1);
final voucher = PaymentVoucher(
  id: 5,
  type: PaymentVoucherType.supplierPayment,
  context: PaymentVoucherContext.regularPayment,
  status: PaymentVoucherStatus.draft,
  branchId: 1,
  partyId: 1,
  partyName: longName,
  branchName: longName,
  paymentDate: DateTime(2026),
  lines: [
    PaymentVoucherLine(
      id: 1,
      financialAccountId: 1,
      currencyId: 1,
      currencyCode: 'USD',
      amount: amount,
      direction: PaymentLineDirection.outgoing,
      lineType: PaymentLineType.payment,
      method: PaymentMethod.cash,
    ),
  ],
  allocations: const [],
);
const account = FinancialAccountOption(
  id: 1,
  name: longName,
  type: 'CASH',
  currencyId: 1,
  isActive: true,
);

class VoucherRepo extends Fake implements PaymentVouchersRepository {
  int reads = 0;
  @override
  Future<Either<Failure, PaginatedResult<PaymentVoucher>>> getVouchers(
    PaymentVoucherListQuery q,
  ) async => Right(
    PaginatedResult(
      items: [voucher],
      totalCount: 1,
      currentPage: 1,
      totalPages: 1,
    ),
  );
  @override
  Future<Either<Failure, PaymentVoucher>> getVoucher(int id) async {
    reads++;
    return Right(voucher);
  }

  @override
  Future<Either<Failure, List<FinancialAccountOption>>> getFinancialAccounts(
    int branchId,
  ) async => const Right([account]);
  @override
  Future<Either<Failure, List<PartyBalance>>> getPartyBalances(
    int partyId, {
    int? branchId,
  }) async => const Right([]);
  @override
  Future<Either<Failure, List<OpenPaymentDocument>>> getOpenDocuments({
    required int partyId,
    required int branchId,
    int? currencyId,
  }) async => Right([
    OpenPaymentDocument(
      id: 8,
      documentDate: DateTime(2026),
      currencyId: 1,
      remaining: amount,
      documentKind: PaymentAllocationDocumentKind.purchaseInvoice,
      documentNumber: longName,
    ),
  ]);
  @override
  Future<Either<Failure, PaymentVoucher>> updateDraft(
    int id,
    PaymentVoucherDraft d,
  ) async => const Left(NetworkFailure());
}
