import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_movement.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';

class OwnerDetailState extends Equatable {
  const OwnerDetailState({this.owner, this.failure, this.loading = true,
    this.history, this.historyFailure, this.historyLoading = false});
  final Owner? owner;
  final Failure? failure, historyFailure;
  final bool loading, historyLoading;
  final PaginatedResult<OwnerMovement>? history;
  @override
  List<Object?> get props => [owner, failure, loading, history, historyFailure, historyLoading];
}

class OwnerDetailCubit extends Cubit<OwnerDetailState> {
  OwnerDetailCubit(this.repository, this.access, this.id) : super(const OwnerDetailState());
  final OwnerRepository repository;
  final AccessCubit access;
  final int id;
  int _request = 0, _historyRequest = 0;
  static const pageSize = 25;

  static bool canReadHistory(AccessCubit access) => access.canAny([
    Permissions.finance.view, Permissions.finance.payments, Permissions.payment.cancel,
    Permissions.accounting.view, Permissions.sales.view, Permissions.purchasing.view, Permissions.reports.view,
  ]);

  Object? get _scope => (access.state.snapshot?.userId, access.state.selectedBranchId);
  Future<void> load() async {
    final request = ++_request;
    ++_historyRequest;
    final scope = _scope;
    emit(const OwnerDetailState());
    if (!OwnerAccess.canRead(access)) {
      emit(const OwnerDetailState(loading: false, failure: PermissionFailure()));
      return;
    }
    final result = await repository.detail(id);
    if (isClosed || request != _request || scope != _scope || !OwnerAccess.canRead(access)) return;
    result.fold((failure) => emit(OwnerDetailState(loading: false, failure: failure)),
      (owner) => emit(OwnerDetailState(loading: false, owner: owner)));
    if (state.owner != null) await loadHistory(1);
  }

  Future<void> loadHistory(int page) async {
    final owner = state.owner;
    if (owner == null || !OwnerAccess.canRead(access)) return;
    if (!canReadHistory(access)) {
      emit(OwnerDetailState(owner: owner, loading: false, historyFailure: const PermissionFailure()));
      return;
    }
    final request = ++_historyRequest;
    final scope = _scope;
    emit(OwnerDetailState(owner: owner, loading: false, historyLoading: true, history: state.history));
    final result = await repository.movements(owner.draft.partyId, page, pageSize);
    if (isClosed || request != _historyRequest || scope != _scope || !OwnerAccess.canRead(access) || !canReadHistory(access)) return;
    result.fold(
      (failure) => emit(OwnerDetailState(owner: owner, loading: false, historyFailure: failure)),
      (rows) => emit(OwnerDetailState(owner: owner, loading: false, history: rows)),
    );
  }
}
