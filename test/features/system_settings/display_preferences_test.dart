import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/display_preferences.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/display_preferences_repository.dart';
import 'package:accounting_software/app/features/system_settings/data/repositories/display_preferences_remote.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/display_preferences_cubit.dart';

void main() {
  final raw = {
    'scope': 'GLOBAL',
    'primary_currency_id': 1,
    'secondary_currency_id': 2,
    'display_mode': 'PRIMARY_WITH_TOOLTIP',
    'print_mode': 'SINGLE',
    'currencies': [
      {'id': 1, 'code': 'USD', 'name': 'US Dollar'},
      {'id': 2, 'code': 'SYP', 'name': 'Syrian Pound'},
    ],
  };
  test('local swap is reversible and does not modify original preferences', () {
    final prefs = DisplayPreferencesRemote.parse(raw);
    expect(prefs.valid, isTrue);
    expect(prefs.swapped().primary, 2);
    expect(prefs.swapped().secondary, 1);
    expect(prefs.swapped().swapped(), prefs);
    expect(prefs.primary, 1);
  });
  test('reject unsupported modes and invalid combinations', () {
    final prefs = DisplayPreferencesRemote.parse(raw);
    expect(prefs.copyWith(primary: 2).valid, isFalse);
    expect(prefs.copyWith(secondary: () => null).valid, isFalse);
    expect(
      prefs
          .copyWith(
            secondary: () => null,
            displayMode: MoneyDisplayMode.primaryOnly,
          )
          .valid,
      isTrue,
    );
    expect(
      () => DisplayPreferencesRemote.parse({...raw, 'display_mode': 'UNKNOWN'}),
      throwsFormatException,
    );
  });

  test(
    'quick swap persists the effective pair and publishes the server value',
    () async {
      final old = DisplayPreferencesRemote.parse(raw);
      final serverValue = DisplayPreferencesRemote.parse({
        ...raw,
        'scope': 'USER',
        'primary_currency_id': 2,
        'secondary_currency_id': 1,
      });
      final repository = _PreferencesRepository(
        onLoad: (_) async => Right(old),
        onSave: (draft, branch) async {
          expect(branch, 4);
          expect(draft, old.swapped());
          return Right(serverValue);
        },
      );
      final cubit = DisplayPreferencesCubit(repository, 4, () => false);
      addTearDown(cubit.close);
      await cubit.load();
      cubit.edit(old.copyWith(displayMode: MoneyDisplayMode.both));
      expect(cubit.state.canSwap, isFalse);
      await cubit.swap();
      expect(cubit.state.saved, old);
      cubit.edit(old);
      await cubit.swap();
      expect(cubit.state.saved, serverValue);
      expect(cubit.state.draft, serverValue);
    },
  );

  test(
    'slow branch load cannot replace preferences of the selected branch',
    () async {
      final old = DisplayPreferencesRemote.parse(raw);
      final latest = old.swapped();
      final pending = Completer<Either<Failure, DisplayPreferences>>();
      final started = Completer<void>();
      final cubit = DisplayPreferencesCubit(
        _PreferencesRepository(
          onLoad: (branch) {
            if (branch == 4) {
              started.complete();
              return pending.future;
            }
            return Future.value(Right(latest));
          },
        ),
        4,
        () => false,
      );
      addTearDown(cubit.close);
      final firstLoad = cubit.load();
      await started.future;
      await cubit.selectScope(ready: true, branch: 5);
      pending.complete(Right(old));
      await firstLoad;
      expect(cubit.state.saved, latest);
      expect(cubit.state.busy, isFalse);
    },
  );
}

class _PreferencesRepository implements DisplayPreferencesRepository {
  const _PreferencesRepository({required this.onLoad, this.onSave});

  final Future<Either<Failure, DisplayPreferences>> Function(int?) onLoad;
  final Future<Either<Failure, DisplayPreferences>> Function(
    DisplayPreferences,
    int?,
  )?
  onSave;

  @override
  Future<Either<Failure, DisplayPreferences>> load(int? branch) =>
      onLoad(branch);

  @override
  Future<Either<Failure, DisplayPreferences>> save(
    DisplayPreferences prefs,
    int? branch,
  ) => onSave!(prefs, branch);

  @override
  Future<Either<Failure, Map<String, String>>> loadPolicy() async =>
      const Right({});

  @override
  Future<Either<Failure, Map<String, String>>> savePolicy(
    String operation,
    String side,
  ) => throw UnimplementedError();
}
