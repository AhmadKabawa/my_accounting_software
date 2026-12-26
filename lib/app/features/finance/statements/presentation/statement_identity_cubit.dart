import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dio/dio.dart';

import '../data/statement_repository.dart';
import '../domain/party_statement.dart';

sealed class StatementIdentityState extends Equatable {
  const StatementIdentityState();
  @override
  List<Object?> get props => [];
}

final class StatementIdentityLoading extends StatementIdentityState {
  const StatementIdentityLoading();
}

final class StatementIdentityError extends StatementIdentityState {
  const StatementIdentityError(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class StatementIdentityReady extends StatementIdentityState {
  const StatementIdentityReady(this.party, this.currencies);
  final StatementParty party;
  final List<StatementCurrency> currencies;
  @override
  List<Object?> get props => [party, currencies];
}

class StatementIdentityCubit extends Cubit<StatementIdentityState> {
  StatementIdentityCubit(this.repository, this.partyId, this.allowed)
    : super(const StatementIdentityLoading());
  final StatementRepository repository;
  final int partyId;
  final bool Function() allowed;
  CancelToken? _token;

  Future<void> load() async {
    _token?.cancel();
    final token = _token = CancelToken();
    if (!allowed()) {
      emit(const StatementIdentityError(PermissionFailure()));
      return;
    }
    emit(const StatementIdentityLoading());
    final party = await repository.party(partyId, cancelToken: token);
    if (isClosed || token.isCancelled || !allowed()) return;
    final failure = party.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(StatementIdentityError(failure));
      return;
    }
    final currencies = await repository.currencies(partyId, cancelToken: token);
    if (isClosed || token.isCancelled || !allowed()) return;
    currencies.fold(
      (f) => emit(StatementIdentityError(f)),
      (rows) => emit(
        StatementIdentityReady(
          party.fold((_) => throw StateError('Party read failed'), (p) => p),
          rows,
        ),
      ),
    );
  }

  @override
  Future<void> close() {
    _token?.cancel();
    return super.close();
  }
}
