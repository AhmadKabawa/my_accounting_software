import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight.dart';
import 'package:accounting_software/app/features/finance/insights/domain/insight_scope.dart';

sealed class Reading extends Equatable {
  const Reading();
}

final class Unavailable extends Reading {
  const Unavailable();
  @override
  List<Object?> get props => [];
}

final class Loaded extends Reading {
  const Loaded(this.data, this.currencies);
  final Breakdown data;
  final Map<int, CurrencyDisplay> currencies;
  @override
  List<Object?> get props => [data, currencies];
}

typedef Slot = (Topic, bool);

class InsightsCubit extends Cubit<Map<Slot, Reading>> {
  InsightsCubit(this.source, this.topics, this.period, this.comparison)
      : super(const {});

  final InsightSource source;
  final List<Topic> topics;
  final Window period;
  final Window? comparison;
  final _requests = <Slot, int>{};

  Future<void> refresh() => Future.wait<void>([
    for (final topic in topics) ...[
      read(topic, false),
      if (comparison != null && !topic.current) read(topic, true),
    ],
  ]);

  Future<void> read(Topic topic, bool compare) async {
    if (isClosed || !topics.contains(topic) ||
        (compare && (topic.current || comparison == null))) return;
    final slot = (topic, compare);
    final ticket = _requests[slot] = (_requests[slot] ?? 0) + 1;
    bool valid() => !isClosed && _requests[slot] == ticket;
    if (state.containsKey(slot)) emit({...state}..remove(slot));
    Reading value;
    try {
      final result = await source.read(topic, compare ? comparison! : period);
      if (!valid()) return;
      final ids = {for (final row in result.rows) if (row.money != null) row.money!.currencyId};
      final currencies = await source.currencies(ids);
      if (!currencies.keys.toSet().containsAll(ids)) throw const FormatException();
      value = Loaded(result, currencies);
    } catch (_) {
      value = const Unavailable();
    }
    if (valid()) emit({...state, slot: value});
  }

  @override
  Future<void> close() {
    source.close();
    return super.close();
  }
}
