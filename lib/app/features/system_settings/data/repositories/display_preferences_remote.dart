import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import '../../domain/entity/display_preferences.dart';
import '../../domain/repositories/display_preferences_repository.dart';

class DisplayPreferencesRemote implements DisplayPreferencesRepository {
  const DisplayPreferencesRemote(this.api);
  final IApiClient api;

  static DisplayPreferences parse(Map<String, dynamic> row) => DisplayPreferences(
    scope: row['scope'] as String,
    primary: row['primary_currency_id'] as int,
    secondary: row['secondary_currency_id'] as int?,
    displayMode: switch (row['display_mode']) {
      'PRIMARY_ONLY' => MoneyDisplayMode.primaryOnly,
      'PRIMARY_WITH_TOOLTIP' => MoneyDisplayMode.primaryWithTooltip,
      'BOTH' => MoneyDisplayMode.both,
      _ => throw const FormatException('Unknown display mode'),
    },
    printMode: switch (row['print_mode']) {
      'SINGLE' => MoneyPrintMode.single,
      'DUAL' => MoneyPrintMode.dual,
      _ => throw const FormatException('Unknown print mode'),
    },
    currencies: [
      for (final c in row['currencies'] as List<dynamic>)
        DisplayCurrency(c['id'] as int, c['code'] as String, c['name'] as String),
    ],
  );

  @override
  Future<Either<Failure, DisplayPreferences>> load(int? branch) async =>
    (await api.post<DisplayPreferences>(
      const AppEndpoint('/rest/v1/rpc/get_display_preferences'),
      data: {'p_branch_id': branch}, fromJson: parse,
    )).toEither();

  @override
  Future<Either<Failure, DisplayPreferences>> save(DisplayPreferences prefs, int? branch) async =>
    (await api.post<DisplayPreferences>(
      const AppEndpoint('/rest/v1/rpc/set_user_display_preferences'),
      data: {
        'p_branch_id': branch, 'p_primary': prefs.primary, 'p_secondary': prefs.secondary,
        'p_display_mode': switch (prefs.displayMode) {
          MoneyDisplayMode.primaryOnly => 'PRIMARY_ONLY',
          MoneyDisplayMode.primaryWithTooltip => 'PRIMARY_WITH_TOOLTIP',
          MoneyDisplayMode.both => 'BOTH',
        },
        'p_print_mode': prefs.printMode == MoneyPrintMode.single ? 'SINGLE' : 'DUAL',
      }, fromJson: parse,
    )).toEither();

  @override
  Future<Either<Failure, Map<String, String>>> loadPolicy() => _policy(null, null);

  @override
  Future<Either<Failure, Map<String, String>>> savePolicy(String operation, String side) => _policy(operation, side);

  Future<Either<Failure, Map<String, String>>> _policy(String? operation, String? side) async =>
    (await api.post<Map<String, String>>(
      operation == null
        ? const AppEndpoint('/rest/v1/rpc/get_fx_side_policy')
        : const AppEndpoint('/rest/v1/rpc/set_fx_side_policy'),
      data: operation == null ? <String, dynamic>{} : {'p_operation': operation, 'p_side': side},
      fromJson: (row) => row.map((key, value) => MapEntry(key, value as String)),
    )).toEither();
}
