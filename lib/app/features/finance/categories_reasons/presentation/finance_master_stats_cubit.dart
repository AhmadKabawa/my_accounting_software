import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';

class FinanceMasterStatsState extends Equatable {
  const FinanceMasterStatsState({
    this.kind = FinanceMasterKind.expenseCategory,
    this.counts = const {},
    this.loading = false,
  });

  final FinanceMasterKind kind;
  final Map<String, int?> counts;
  final bool loading;

  @override
  List<Object?> get props => [kind, counts, loading];
}

/// Counts come from server totals, never from the currently loaded page.
class FinanceMasterStatsCubit extends Cubit<FinanceMasterStatsState> {
  FinanceMasterStatsCubit(this._repository)
    : super(const FinanceMasterStatsState());

  final FinanceMasterRepository _repository;
  int _requestVersion = 0;

  Future<void> load(FinanceMasterKind kind) async {
    final version = ++_requestVersion;
    final previous = state.kind == kind ? state.counts : const <String, int?>{};
    emit(FinanceMasterStatsState(
      kind: kind,
      counts: previous,
      loading: true,
    ));

    final requests = <String, FinanceMasterQuery>{
      'status:all': FinanceMasterQuery(kind: kind, pageSize: 1),
      'status:active': FinanceMasterQuery(
        kind: kind,
        active: true,
        pageSize: 1,
      ),
      'status:inactive': FinanceMasterQuery(
        kind: kind,
        active: false,
        pageSize: 1,
      ),
    };

    if (kind == FinanceMasterKind.paymentReason) {
      for (final appliesTo in const ['PAYMENT', 'EXPENSE', 'ADJUSTMENT']) {
        requests['applies:$appliesTo'] = FinanceMasterQuery(
          kind: kind,
          appliesTo: appliesTo,
          pageSize: 1,
        );
      }
      for (final paymentType in const [
        'SUPPLIER_PAYMENT',
        'CUSTOMER_RECEIPT',
        'EMPLOYEE_PAYMENT',
        'OWNER_WITHDRAWAL',
        'OWNER_CONTRIBUTION',
        'REFUND',
      ]) {
        requests['payment:$paymentType'] = FinanceMasterQuery(
          kind: kind,
          paymentType: paymentType,
          pageSize: 1,
        );
      }
      requests['payment:unset'] = FinanceMasterQuery(
        kind: kind,
        paymentTypeUnset: true,
        pageSize: 1,
      );
    }

    final entries = await Future.wait(
      requests.entries.map((entry) async {
        try {
          final result = await _repository.page(entry.value);
          return MapEntry(
            entry.key,
            result.fold<int?>(
              (_) => null,
              (page) => page.totalCount,
            ),
          );
        } catch (_) {
          return MapEntry(entry.key, null);
        }
      }),
    );

    if (isClosed || version != _requestVersion) return;
    emit(FinanceMasterStatsState(
      kind: kind,
      counts: Map.unmodifiable(Map.fromEntries(entries)),
    ));
  }

  Future<void> refresh() => load(state.kind);

  @override
  Future<void> close() {
    _requestVersion++;
    return super.close();
  }
}
