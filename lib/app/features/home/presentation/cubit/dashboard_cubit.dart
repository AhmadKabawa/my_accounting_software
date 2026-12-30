import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/home/domain/dashboard.dart';
import 'package:accounting_software/app/features/home/presentation/model/dashboard_plan.dart';

/// Absent = waiting. Present null = unavailable. Zero is a verified value.
class DashboardState {
  const DashboardState(this.asOf, this.period, this.values);

  final DateTime asOf;
  final DashboardPeriod period;
  final Map<Indicator, DashboardValue?> values;
  DashboardWindow get window => period.at(asOf);
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this.plan, this.repository)
    : super(DashboardState(DateTime.now(), DashboardPeriod.today, const {}));

  final DashboardPlan plan;
  final DashboardRepository repository;
  final _requests = <Indicator, int>{};

  Future<void> refresh() =>
      _load(plan.indicators.keys, state.period, DateTime.now());

  Future<void> selectPeriod(DashboardPeriod period) async {
    if (state.period == period) return;
    final now = DateTime.now();
    final sameDay =
        DashboardPeriod.today.at(now).start ==
        DashboardPeriod.today.at(state.asOf).start;
    final ids = plan.indicators.keys.where((id) => !sameDay || id.usesPeriod);
    await _load(ids, period, sameDay ? state.asOf : now);
  }

  Future<void> retry(Indicator id) async {
    if (!plan.indicators.containsKey(id) || !state.values.containsKey(id)) {
      return;
    }
    await _load([id], state.period, state.asOf);
  }

  Future<void> _load(
    Iterable<Indicator> ids,
    DashboardPeriod period,
    DateTime asOf,
  ) async {
    if (isClosed) return;
    final values = {...state.values};
    for (final id in ids) {
      values.remove(id);
      _requests[id] = (_requests[id] ?? 0) + 1;
    }
    emit(DashboardState(asOf, period, values));
    await Future.wait([for (final id in ids) _read(id, _requests[id]!)]);
  }

  Future<void> _read(Indicator id, int generation) async {
    final result = await repository.read(
      id,
      plan.scope,
      state.asOf,
      period: state.period,
    );
    if (isClosed || generation != _requests[id]) return;
    emit(
      DashboardState(state.asOf, state.period, {
        ...state.values,
        id: result.fold((_) => null, (value) => value),
      }),
    );
  }
}
