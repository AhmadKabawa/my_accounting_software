import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_account_models.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';

enum FinancialAccountStatsFilter { all, active, inactive }

class FinancialAccountStatsState extends Equatable {
  const FinancialAccountStatsState({
    this.total,
    this.active,
    this.inactive,
    this.cash,
    this.bank,
    this.loading = false,
  });
  final int? total;
  final int? active;
  final int? inactive;
  final int? cash;
  final int? bank;
  final bool loading;

  @override
  List<Object?> get props => [total, active, inactive, cash, bank, loading];
}

/// Counts come from independent server-filtered totals, not the current page.
class FinancialAccountStatsCubit extends Cubit<FinancialAccountStatsState> {
  FinancialAccountStatsCubit(this.repository, this.access)
      : super(const FinancialAccountStatsState());
  final FinancialAccountsRepository repository;
  final FinancialAccountAccess access;
  int _version = 0;

  Future<void> load(FinancialAccountQuery query) async {
    final version = ++_version;
    if (!access.read) {
      emit(const FinancialAccountStatsState());
      return;
    }
    emit(const FinancialAccountStatsState(loading: true));
    final results = await Future.wait([
      repository.accounts(query.copyWith(page: 1, pageSize: 1,
          clearActive: true)),
      repository.accounts(query.copyWith(page: 1, pageSize: 1,
          active: true)),
      repository.accounts(query.copyWith(page: 1, pageSize: 1,
          active: false)),
      repository.accounts(query.copyWith(page: 1, pageSize: 1,
          type: FinancialAccountType.cash)),
      repository.accounts(query.copyWith(page: 1, pageSize: 1,
          type: FinancialAccountType.bank)),
    ]);
    if (isClosed || version != _version) return;
    if (!access.read) {
      emit(const FinancialAccountStatsState());
      return;
    }
    int? count(Either<Failure, PaginatedResult<FinancialAccount>> result) =>
        result.fold((_) => null, (page) => page.totalCount);
    emit(FinancialAccountStatsState(
      total: count(results[0]),
      active: count(results[1]),
      inactive: count(results[2]),
      cash: count(results[3]),
      bank: count(results[4]),
    ));
  }

  @override
  Future<void> close() {
    _version++;
    return super.close();
  }
}
