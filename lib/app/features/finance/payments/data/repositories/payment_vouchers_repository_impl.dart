import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/error/mappers/exception_mapper.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/payments/data/models/payment_voucher_model.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';

class PaymentVouchersRepositoryImpl implements PaymentVouchersRepository {
  const PaymentVouchersRepositoryImpl(this._remote);
  final PaymentVouchersRemoteDataSource _remote;
  @override
  Future<Either<Failure, PaginatedResult<PaymentVoucher>>> getVouchers(
    PaymentVoucherListQuery q,
  ) async {
    final r = await _remote.getVouchers(q);
    return r.when(
      success: (p) => Right(
        PaginatedResult(
          items: p.items.map((m) => m.voucher).toList(),
          totalCount: p.totalCount,
          currentPage: p.currentPage,
          totalPages: p.totalPages,
          isFromCache: p.isFromCache,
        ),
      ),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, PaymentVoucher>> getVoucher(int id) async =>
      _map(await _remote.getVoucher(id));
  @override
  Future<Either<Failure, List<OpenPaymentDocument>>> getOpenDocuments({
    required int partyId,
    required int branchId,
    int? currencyId,
  }) async {
    final r = await _remote.getOpenDocuments(
      partyId: partyId,
      branchId: branchId,
      currencyId: currencyId,
    );
    return r.when(
      success: (v) => Right(v),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, List<FinancialAccountOption>>> getFinancialAccounts(
    int branchId,
  ) async {
    final r = await _remote.getFinancialAccounts(branchId);
    return r.when(
      success: (v) => Right(v),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, List<PartyBalance>>> getPartyBalances(
    int partyId, {
    int? branchId,
  }) async {
    final r = await _remote.getPartyBalances(partyId, branchId: branchId);
    return r.when(
      success: (v) => Right(v),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, MoneyRounding>> getCurrencyRounding(
    int currencyId,
  ) async {
    final r = await _remote.getCurrencyRounding(currencyId);
    return r.when(
      success: (v) => Right(v),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, PaymentExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    String side = "SELL",
    required DateTime onDate,
  }) async {
    final r = await _remote.getLatestApprovedRate(
      fromCurrencyId: fromCurrencyId,
      toCurrencyId: toCurrencyId,
      branchId: branchId,
      side: side,
      onDate: onDate,
    );
    return r.when(
      success: (v) => Right(v),
      failure: (e) => Left(ExceptionMapper.map(e)),
    );
  }

  @override
  Future<Either<Failure, PaymentVoucher>> createDraft(
    PaymentVoucherDraft d,
  ) async => _map(await _remote.createDraft(d));
  @override
  Future<Either<Failure, PaymentVoucher>> updateDraft(
    int id,
    PaymentVoucherDraft d,
  ) async => _map(await _remote.updateDraft(id, d));
  @override
  Future<Either<Failure, Unit>> deleteDraft(int id) async =>
      (await _remote.deleteDraft(id)).toEither();
  @override
  Future<Either<Failure, Map<String, dynamic>>> postPayment(int id) async =>
      (await _remote.postPayment(id)).toEither();
  @override
  Future<Either<Failure, Map<String, dynamic>>> reversePayment(
    int id,
    String reason,
  ) async => (await _remote.reversePayment(id, reason)).toEither();
  @override
  Future<Either<Failure, Map<String, dynamic>>> applyAdvance(
    AdvanceApplicationDraft d,
  ) async => (await _remote.applyAdvance(d)).toEither();
  Either<Failure, PaymentVoucher> _map(ApiResult<PaymentVoucherModel> r) =>
      r.when(
        success: (m) => Right(m.voucher),
        failure: (e) => Left(ExceptionMapper.map(e)),
      );
}
