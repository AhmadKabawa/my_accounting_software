import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';

abstract interface class PaymentVouchersRepository {
  Future<Either<Failure, PaginatedResult<PaymentVoucher>>> getVouchers(
    PaymentVoucherListQuery q,
  );
  Future<Either<Failure, PaymentVoucher>> getVoucher(int id);
  Future<Either<Failure, List<OpenPaymentDocument>>> getOpenDocuments({
    required int partyId,
    required int branchId,
    int? currencyId,
  });
  Future<Either<Failure, List<FinancialAccountOption>>> getFinancialAccounts(
    int branchId,
  );
  Future<Either<Failure, List<PartyBalance>>> getPartyBalances(
    int partyId, {
    int? branchId,
  });
  Future<Either<Failure, MoneyRounding>> getCurrencyRounding(int currencyId);
  Future<Either<Failure, PaymentExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    String side = "SELL",
    required DateTime onDate,
  });
  Future<Either<Failure, PaymentVoucher>> createDraft(PaymentVoucherDraft d);
  Future<Either<Failure, PaymentVoucher>> updateDraft(
    int id,
    PaymentVoucherDraft d,
  );
  Future<Either<Failure, Unit>> deleteDraft(int id);
  Future<Either<Failure, Map<String, dynamic>>> postPayment(int id);
  Future<Either<Failure, Map<String, dynamic>>> reversePayment(
    int id,
    String reason,
  );
  Future<Either<Failure, Map<String, dynamic>>> applyAdvance(
    AdvanceApplicationDraft d,
  );
}
