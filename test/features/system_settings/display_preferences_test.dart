import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_shell/app_shell_top_bar.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/display_preferences.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/display_preferences_repository.dart';
import 'package:accounting_software/app/features/system_settings/data/repositories/display_preferences_remote.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/display_preferences_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/display_currency_switch.dart';

import '../../helpers/localized_app.dart';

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

  testWidgets(
    'top bar swaps the display pair without saving and resets on branch change',
    (tester) async {
      const locale = Locale('en');
      useTranslations(locale);
      final old = DisplayPreferencesRemote.parse(raw);
      final singleCurrency = old.copyWith(
        secondary: () => null,
        displayMode: MoneyDisplayMode.primaryOnly,
      );
      var writes = 0;
      final repository = _PreferencesRepository(
        onLoad: (branch) async => Right(branch == 6 ? singleCurrency : old),
        onSave: (draft, _) async {
          writes++;
          return Right(draft);
        },
      );
      final cubit = DisplayPreferencesCubit(repository, 4, () => false);
      addTearDown(cubit.close);
      await cubit.load();
      final draft = old.copyWith(displayMode: MoneyDisplayMode.both);
      cubit.edit(draft);
      await tester.pumpWidget(
        buildTestApp(
          locale: locale,
          direction: TextDirection.ltr,
          home: BlocProvider.value(
            value: cubit,
            child: Scaffold(
              appBar: AppShellTopBar(
                titleKey: NavKeys.home,
                snapshot: const AccessSnapshot(
                  userId: 'fx-test',
                  username: 'operator',
                  email: null,
                  isSuperAdmin: false,
                  roles: [],
                  permissions: {},
                  branches: [],
                  warehouses: [],
                  posTerminals: [],
                ),
                selectedBranchId: 4,
                onBranchChanged: (_) {},
                userMenuEntries: const [],
                displayCurrencyAction: const DisplayCurrencySwitch(),
              ),
            ),
          ),
        ),
      );
      expect(find.byTooltip('Temporarily display in SYP'), findsOneWidget);
      await tester.tap(find.text('USD'));
      await tester.pumpAndSettle();
      expect(find.text('SYP'), findsOneWidget);
      expect(find.byTooltip('Temporarily display in USD'), findsOneWidget);
      expect(cubit.state.effectiveDisplay, old.swapped());
      expect(cubit.state.saved, old);
      expect(cubit.state.draft, draft);
      await tester.tap(find.text('SYP'));
      await tester.pumpAndSettle();
      expect(cubit.state.effectiveDisplay, old);
      await tester.tap(find.text('USD'));
      await tester.pumpAndSettle();
      await cubit.selectScope(ready: true, branch: 5);
      await tester.pumpAndSettle();
      expect(cubit.state.effectiveDisplay, old);
      await cubit.selectScope(ready: true, branch: 6);
      await tester.pumpAndSettle();
      expect(find.text('USD'), findsNothing);
      expect(writes, 0);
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
