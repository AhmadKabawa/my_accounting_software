import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation_repository.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';

class RevaluationState extends Equatable {
  const RevaluationState({this.period, this.data, this.error});
  final int? period;
  final RevaluationData? data;
  final AppKey? error;
  @override
  List<Object?> get props => [period, data, error];
}

class RevaluationEditorCubit extends Cubit<RevaluationState> {
  RevaluationEditorCubit(this.remote, this.branch) : super(const RevaluationState());
  final RevaluationRepository remote;
  final int branch;
  int _load = 0;
  bool _busy = false;

  Future<void> read(int? period) async {
    final load = ++_load;
    emit(RevaluationState(period: period));
    final result = await remote.read(branch, period);
    if (isClosed || load != _load) return;
    result.fold(
      (failure) => emit(
        RevaluationState(
          period: period,
          error: failure.messageKey,
        ),
      ),
      (data) => emit(RevaluationState(period: period, data: data)),
    );
  }

  Future<AppKey?> run(RevaluationAction action, int period) async {
    if (_busy || isClosed || state.period != period) {
      return ErrorKeys.validation;
    }
    _busy = true;
    try {
      final result = await remote.run(action, branch, period);
      return result.fold((failure) => failure.messageKey, (_) => null);
    } finally {
      _busy = false;
    }
  }
}
