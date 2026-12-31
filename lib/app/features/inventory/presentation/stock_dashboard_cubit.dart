import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/inventory/domain/inventory_dashboard.dart';

sealed class ReportLoad extends Equatable {
  const ReportLoad();
  @override
  List<Object?> get props => const [];
}

final class Fetching extends ReportLoad {
  const Fetching();
}

final class Unavailable extends ReportLoad {
  const Unavailable();
}

final class Loaded extends ReportLoad {
  const Loaded(this.report);
  final StockReport report;
  @override
  List<Object?> get props => [report];
}

class StockDashboardCubit extends Cubit<Map<StockSection, ReportLoad>> {
  StockDashboardCubit(this.repository, this.branch, this.ids, this.metric)
    : super(const {});
  final StockReader repository;
  final int branch;
  final List<int> ids;
  final StockMetric? metric;
  final _requests = <StockSection, void Function()>{};
  final _epochs = <StockSection, int>{};
  final _lastSuccess = <StockSection, DateTime>{};
  DateTime? lastSuccess(StockSection section) => _lastSuccess[section];
  int days = 7;
  int offset = 0;

  Future<void> refresh() => Future.wait<void>([
    if (metric != null)
      load(metric!.section)
    else
      for (final section in StockSection.values) load(section),
  ]);

  Future<void> load(StockSection section, {int? period, int? start}) async {
    if (isClosed || ids.isEmpty) return;
    _requests[section]?.call();
    final epoch = _epochs[section] = (_epochs[section] ?? 0) + 1;
    if (period != null || start != null) _lastSuccess.remove(section);
    days = period ?? days;
    offset = start ?? offset;
    emit({...state, section: const Fetching()});
    StockReport? result;
    try {
      result = await repository.dashboard(
        branch: branch,
        ids: ids,
        section: section,
        registerCancel: (cancel) => _requests[section] = cancel,
        days: days,
        offset: offset,
        metric: metric,
      );
    } on Object {
      result = null;
    }
    if (isClosed || epoch != _epochs[section]) return;
    if (result != null) _lastSuccess[section] = result.asOf;
    emit({
      ...state,
      section: result == null ? const Unavailable() : Loaded(result),
    });
  }

  @override
  Future<void> close() {
    for (final request in _requests.values) {
      request();
    }
    return super.close();
  }
}
