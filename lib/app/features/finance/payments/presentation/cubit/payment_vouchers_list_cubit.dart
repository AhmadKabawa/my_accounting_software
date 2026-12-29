import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/payments/domain/advance_application_draft.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_allocation_plan.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_reference_data.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_voucher_list_query.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/localization/payment_voucher_keys.dart';

class PaymentVouchersListEffect {
  const PaymentVouchersListEffect(this.kind);
  final PagedMutationKind kind;
}

class PaymentVouchersListCubit
    extends
        PagedListCubit<
          PaymentVoucher,
          PaymentVoucherListQuery,
          PaymentVouchersListEffect
        > {
  PaymentVouchersListCubit({
    required PaymentVouchersRepository repository,
    required FlashMessages flashMessages,
    required PaymentLookups Function() createLookups,
  }) : _repository = repository,
       _createLookups = createLookups,
       super(
         initialQuery: const PaymentVoucherListQuery(
           page: AppConfig.defaultPage,
           pageSize: AppConfig.defaultPageSize,
         ),
         flashMessages: flashMessages,
       );
  final PaymentVouchersRepository _repository;
  final PaymentLookups Function() _createLookups;
  PaymentLookups? filterNames;
  late final lookups = () async {
    final refs = _createLookups();
    await refs.load(filters: true);
    filterNames = refs;
    return refs;
  }();
  @override
  Future<Either<Failure, PagedResult<PaymentVoucher>>> fetch(
    PaymentVoucherListQuery q,
  ) => _repository.getVouchers(q);
  @override
  Future<Either<Failure, Unit>> deleteItem(PaymentVoucher item) =>
      item.status == PaymentVoucherStatus.draft
      ? _repository.deleteDraft(item.id)
      : Future.value(const Left(PermissionFailure()));
  @override
  Failure? beforeDelete(PaymentVoucher item) =>
      item.status == PaymentVoucherStatus.draft
      ? null
      : const PermissionFailure();
  @override
  AppKey get deletedMessageKey => PaymentVoucherKeys.deleted;
  @override
  PaymentVouchersListEffect buildMutationEffect(PagedMutationKind kind) =>
      PaymentVouchersListEffect(kind);
  Future<void> setType(PaymentVoucherTypeFilter v) =>
      applyQueryAndLoad(state.query.copyWith(type: v, page: 1));
  Future<void> setStatus(PaymentVoucherStatusFilter v) =>
      applyQueryAndLoad(state.query.copyWith(status: v, page: 1));
  Future<void> setSort(PaymentVoucherSort sort, bool ascending) =>
      applyQueryAndLoad(
        state.query.copyWith(sort: sort, ascending: ascending, page: 1),
      );

  Future<void> setParty(int? v) => applyQueryAndLoad(
    state.query.copyWith(partyId: v, clearParty: v == null, page: 1),
  );
  Future<void> setBranch(int? v) => applyQueryAndLoad(
    state.query.copyWith(branchId: v, clearBranch: v == null, page: 1),
  );
  Future<void> setFinancialAccount(int? v) => applyQueryAndLoad(
    state.query.copyWith(
      financialAccountId: v,
      clearAccount: v == null,
      page: 1,
    ),
  );
  Future<void> setDates({DateTime? from, DateTime? to}) => applyQueryAndLoad(
    state.query.copyWith(
      dateFrom: from,
      clearDateFrom: from == null,
      dateTo: to,
      clearDateTo: to == null,
      page: 1,
    ),
  );
  Future<Either<Failure, List<OpenPaymentDocument>>> getOpenDocuments({
    required int partyId,
    required int branchId,
    int? currencyId,
  }) => _repository.getOpenDocuments(
    partyId: partyId,
    branchId: branchId,
    currencyId: currencyId,
  );
  Future<Either<Failure, List<FinancialAccountOption>>> getFinancialAccounts(
    int branchId,
  ) => _repository.getFinancialAccounts(branchId);
  Future<Either<Failure, List<PartyBalance>>> getPartyBalances(int partyId) =>
      _repository.getPartyBalances(partyId);
  Future<Either<Failure, MoneyRounding>> getCurrencyRounding(int currencyId) =>
      _repository.getCurrencyRounding(currencyId);
  Future<Either<Failure, PaymentExchangeRate>> getLatestApprovedRate({
    required int fromCurrencyId,
    required int toCurrencyId,
    required int branchId,
    String side = "SELL",
    required DateTime onDate,
  }) => _repository.getLatestApprovedRate(
    fromCurrencyId: fromCurrencyId,
    toCurrencyId: toCurrencyId,
    branchId: branchId,
    side: side,
    onDate: onDate,
  );
  Future<Either<Failure, Unit>> postPayment(PaymentVoucher item) => runMutation(
    () async {
      final r = await _repository.postPayment(item.id);
      return r.fold((f) => Left(f), (_) => const Right(unit));
    },
    kind: PagedMutationKind.updated,
    successMessage: PaymentVoucherKeys.postedMessage,
    flashFailure: true,
    rowId: item.id,
  );
  Future<Either<Failure, Unit>> reversePayment(
    PaymentVoucher item,
    String reason,
  ) => runMutation(
    () async {
      final r = await _repository.reversePayment(item.id, reason);
      return r.fold((f) => Left(f), (_) => const Right(unit));
    },
    kind: PagedMutationKind.updated,
    successMessage: PaymentVoucherKeys.reversedMessage,
    flashFailure: true,
    rowId: item.id,
  );
  Future<Either<Failure, Unit>> applyAdvance(AdvanceApplicationDraft d) =>
      runMutation(
        () async {
          final r = await _repository.applyAdvance(d);
          return r.fold((f) => Left(f), (_) => const Right(unit));
        },
        kind: PagedMutationKind.created,
        successMessage: PaymentVoucherKeys.postedMessage,
        flashFailure: true,
      );
  Future<void> onSaved({required bool isNew}) => reloadAfterMutation(
    isNew ? PagedMutationKind.created : PagedMutationKind.updated,
  );
}
