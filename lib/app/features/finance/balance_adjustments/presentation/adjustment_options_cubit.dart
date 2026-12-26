import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import '../data/adjustment_lookups.dart';
import '../domain/adjustment_access.dart';
import '../domain/balance_adjustment.dart';

sealed class AdjustmentOptionsState extends Equatable {
  const AdjustmentOptionsState();
  @override
  List<Object?> get props => [];
}

final class AdjustmentOptionsLoading extends AdjustmentOptionsState {
  const AdjustmentOptionsLoading();
}

final class AdjustmentOptionsFailure extends AdjustmentOptionsState {
  const AdjustmentOptionsFailure(this.failure);
  final Failure failure;
  @override
  List<Object?> get props => [failure];
}

final class AdjustmentOptionsReady extends AdjustmentOptionsState {
  const AdjustmentOptionsReady(this.parties, this.currencies, this.reasons);
  final List<AdjustmentOption> parties, reasons;
  final List<AdjustmentCurrency> currencies;
  @override
  List<Object?> get props => [parties, currencies, reasons];
}

class AdjustmentOptionsCubit extends Cubit<AdjustmentOptionsState> {
  AdjustmentOptionsCubit(this.lookups, this.access, {this.forEditor = false})
    : super(const AdjustmentOptionsLoading());
  final AdjustmentLookups lookups;
  final AccessCubit access;
  final bool forEditor;
  Future<void> load() async {
    emit(const AdjustmentOptionsLoading());
    final scope = access.state.snapshot;
    final parties = access.can(AdjustmentAccess.readParties)
        ? await lookups.parties(activeOnly: forEditor)
        : null;
    final currencies = await lookups.currencies(activeOnly: forEditor);
    final reasons = forEditor ? await lookups.reasons() : null;
    if (isClosed || scope != access.state.snapshot) return;
    final failure =
        currencies.fold((f) => f, (_) => null) ??
        parties?.fold((f) => f, (_) => null) ??
        reasons?.fold((f) => f, (_) => null);
    if (failure != null) {
      emit(AdjustmentOptionsFailure(failure));
      return;
    }
    emit(
      AdjustmentOptionsReady(
        parties?.fold((_) => [], (r) => r) ?? [],
        currencies.fold((_) => [], (r) => r),
        reasons?.fold((_) => [], (r) => r) ?? [],
      ),
    );
  }
}
