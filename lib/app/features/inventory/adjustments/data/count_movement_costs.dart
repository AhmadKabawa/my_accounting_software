import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/amount_formatter.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import '../domain/stock_adjustment.dart';
import 'count_repository.dart';

typedef CountMovementCost = ({
  Money unitCost,
  Money value,
  CurrencyDisplay currency,
});

extension CountMovementCosts on CountRepository {
  Future<Either<Failure, Map<int, CountMovementCost>>> movementCosts(
    List<CountRow> movements,
    CountScope scope,
    int warehouse,
    bool Function() current,
  ) async {
    if (!scope.canCosts || !current() || movements.isEmpty)
      return const Right({});
    final costs = <CountRow>[];
    for (var i = 0; i < movements.length; i += 100) {
      final ids = movements.skip(i).take(100).map((r) => r['id']).join(',');
      final r = await all('v_stock_movements_costs', {
        'select':
            'id,unit_cost:unit_cost::text,currency_id,quantity:quantity::text',
        'id': 'in.($ids)',
        'warehouse_id': 'eq.$warehouse',
        'order': 'id.asc',
      });
      if (!current()) return const Left(PermissionFailure());
      if (r.isLeft()) return r.map((_) => <int, CountMovementCost>{});
      costs.addAll(r.getOrElse(() => []));
    }
    final currencies = await all('currencies', {
      'select': 'id,code,decimal_places',
      'order': 'id.asc',
    });
    if (!current()) return const Left(PermissionFailure());
    return currencies.map((rows) {
      final displays = {
        for (final r in rows)
          r['id']: CurrencyDisplay(
            currencyId: r['id'] as int,
            decimalPlaces: r['decimal_places'] as int,
            label: r['code'] as String,
          ),
      };
      final values = <int, CountMovementCost>{};
      for (final r in costs) {
        final display = displays[r['currency_id']];
        if (display == null || r['unit_cost'] == null) continue;
        final unit = Money.fromRaw(r['unit_cost'], display.currencyId);
        values[r['id'] as int] = (
          unitCost: unit,
          value: unit.times(Decimal.parse(r['quantity'].toString())),
          currency: display,
        );
      }
      return values;
    });
  }
}
