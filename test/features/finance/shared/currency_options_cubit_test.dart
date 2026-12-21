import 'dart:async';
import 'dart:collection';

import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_draft.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency_list_query.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currencies_repository.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/usecase/get_currencies_use_case.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/localization/exchange_rates_keys.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/currency_picker_field.dart';
import '../../../helpers/localized_app.dart';

class _AccessRepository implements AccessRepository {
  _AccessRepository(this.permissions);

  final Set<Permission> permissions;
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'currency-reader',
      username: 'currency-reader',
      email: null,
      isSuperAdmin: false,
      roles: [],
      permissions: permissions,
      branches: [],
      warehouses: [],
      posTerminals: [],
    ),
  );
}

Future<AccessCubit> _accessCubit({
  Set<Permission>? permissions,
}) async {
  final access = AccessCubit(
    getMyAccess: GetMyAccessUseCase(_AccessRepository(
      permissions ?? {Permissions.finance.view},
    )),
  );
  await access.load();
  return access;
}

class _QueuedCurrenciesRepository implements CurrenciesRepository {
  final Queue<Future<Either<Failure, PaginatedResult<Currency>>>> _responses =
      Queue();

  void enqueue(Future<Either<Failure, PaginatedResult<Currency>>> response) {
    _responses.add(response);
  }

  @override
  Future<Either<Failure, PaginatedResult<Currency>>> getCurrencies(
    CurrencyListQuery query,
  ) => _responses.removeFirst();

  @override
  Future<Either<Failure, Currency>> createCurrency(CurrencyDraft draft) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Currency>> updateCurrency(
    int id,
    CurrencyDraft draft,
  ) => throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> setActive(Currency currency, bool active) =>
      throw UnimplementedError();
}

Currency _currency() => Currency(
  id: 7,
  code: 'USD',
  name: 'US Dollar',
  symbol: r'$',
  decimalPlaces: 2,
  roundingIncrement: Decimal.parse('0.01'),
  roundingMethod: 'half_up',
  isBase: false,
  isActive: true,
);

PaginatedResult<Currency> _page() => PaginatedResult(
  items: [_currency()],
  totalCount: 1,
  currentPage: 1,
  totalPages: 1,
);

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('currency picker exposes loading state then loaded options', (
    tester,
  ) async {
    final repository = _QueuedCurrenciesRepository();
    final pending = Completer<Either<Failure, PaginatedResult<Currency>>>();
    repository.enqueue(pending.future);
    final access = await _accessCubit();
    final cubit = CurrencyOptionsCubit(
      GetCurrenciesUseCase(repository),
      access,
    );

    await tester.pumpWidget(
      buildTestApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(
            body: CurrencyPickerField(
              labelKey: ExchangeRatesKeys.from,
              value: null,
              onChanged: _ignoreCurrency,
            ),
          ),
        ),
      ),
    );

    final loading = cubit.load();
    await tester.pump();
    var field = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(field.isLoading, isTrue);

    pending.complete(Right(_page()));
    await loading;
    await tester.pumpAndSettle();
    field = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(field.isLoading, isFalse);
    expect(field.options.single.value, 7);
    expect(field.options.single.label, 'US Dollar');

    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
    await access.close();
  });

  test('currency lookup fails closed without finance read access', () async {
    final access = await _accessCubit(permissions: const {});
    final repository = _QueuedCurrenciesRepository();
    final cubit = CurrencyOptionsCubit(
      GetCurrenciesUseCase(repository),
      access,
    );

    await cubit.load();

    expect(cubit.state.canRead, isFalse);
    expect(cubit.state.error, 'errors.permission');
    expect(cubit.state.options, isEmpty);

    await cubit.close();
    await access.close();
  });

  testWidgets('currency picker retry clears a load error and reloads options', (
    tester,
  ) async {
    final repository = _QueuedCurrenciesRepository();
    repository.enqueue(Future.value(Left(NetworkFailure())));
    repository.enqueue(Future.value(Right(_page())));
    final access = await _accessCubit();
    final cubit = CurrencyOptionsCubit(
      GetCurrenciesUseCase(repository),
      access,
    );

    await tester.pumpWidget(
      buildTestApp(
        home: BlocProvider.value(
          value: cubit,
          child: const Scaffold(
            body: CurrencyPickerField(
              labelKey: ExchangeRatesKeys.from,
              value: null,
              onChanged: _ignoreCurrency,
            ),
          ),
        ),
      ),
    );

    await cubit.load();
    await tester.pumpAndSettle();
    var field = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(field.loadError, isNotNull);
    expect(field.onRetry, isNotNull);

    field.onRetry!();
    await tester.pumpAndSettle();
    field = tester.widget<CoreEntityPickerField<int>>(
      find.byType(CoreEntityPickerField<int>),
    );
    expect(field.loadError, isNull);
    expect(field.options.single.value, 7);

    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
    await access.close();
  });
}

void _ignoreCurrency(int? value) {}
