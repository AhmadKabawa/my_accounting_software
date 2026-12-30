import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';

/// Absent = waiting. Present null = unavailable. Zero is a verified value.
class DashboardState {
  const DashboardState(this.asOf, this.values);

  final DateTime asOf;
  final Map<Indicator, DashboardValue?> values;
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this.plan, this.repository)
    : super(DashboardState(DateTime.now(), const {}));

  final DashboardPlan plan;
  final DashboardRepository repository;
  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    emit(DashboardState(DateTime.now(), const {}));
    await Future.wait([
      for (final id in plan.indicators.keys) _read(id, generation),
    ]);
  }

  Future<void> retry(Indicator id) async {
    if (!plan.indicators.containsKey(id) || !state.values.containsKey(id)) {
      return;
    }
    emit(DashboardState(state.asOf, {...state.values}..remove(id)));
    await _read(id, _generation);
  }

  Future<void> _read(Indicator id, int generation) async {
    final result = await repository.read(id, plan.scope, state.asOf);
    if (isClosed || generation != _generation) return;
    emit(
      DashboardState(state.asOf, {
        ...state.values,
        id: result.fold((_) => null, (value) => value),
      }),
    );
  }
}
