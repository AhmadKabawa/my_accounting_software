import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';

enum CashboxStatsFilter { all, active, inactive }

class CashboxStatsState extends Equatable {
  const CashboxStatsState({
    this.total,
    this.active,
    this.inactive,
    this.loading = false,
  });
  final int? total;
  final int? active;
  final int? inactive;
  final bool loading;

  @override
  List<Object?> get props => [total, active, inactive, loading];
}

/// Counts are read from server pagination totals, never the visible page.
class CashboxStatsCubit extends Cubit<CashboxStatsState> {
  CashboxStatsCubit(this.repository, this.access)
      : super(const CashboxStatsState());
  final CashboxesRepository repository;
  final CashboxAccess access;
  int _version = 0;

  Future<void> load(CashboxQuery query) async {
    final version = ++_version;
    if (!access.canRead) {
      emit(const CashboxStatsState());
      return;
    }
    emit(const CashboxStatsState(loading: true));
    final results = await Future.wait([
      repository.cashboxes(query.copyWith(page: 1, pageSize: 1, clearActive: true)),
      repository.cashboxes(query.copyWith(page: 1, pageSize: 1, active: true)),
      repository.cashboxes(query.copyWith(page: 1, pageSize: 1, active: false)),
    ]);
    if (isClosed || version != _version) return;
    if (!access.canRead) {
      emit(const CashboxStatsState());
      return;
    }
    int? count(Either<Failure, PaginatedResult<Cashbox>> result) =>
        result.fold((_) => null, (page) => page.totalCount);
    emit(CashboxStatsState(
      total: count(results[0]),
      active: count(results[1]),
      inactive: count(results[2]),
    ));
  }

  @override
  Future<void> close() {
    _version++;
    return super.close();
  }
}
