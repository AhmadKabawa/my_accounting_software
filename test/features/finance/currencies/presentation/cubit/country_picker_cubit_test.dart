import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/repositories/currency_country_lookup.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';

const canada = CountryOption(2, 'Canada', 'CA', false);

class _Lookup implements CurrencyCountryLookup {
  Completer<Either<Failure, List<CountryOption>>>? pending;
  Completer<Either<Failure, CountryOption?>>? selected;
  bool fail = false;

  @override
  Future<Either<Failure, List<CountryOption>>> search(String query) async {
    if (query == 'old' && pending != null) return pending!.future;
    return fail ? const Left(NetworkFailure()) : const Right([canada]);
  }

  @override
  Future<Either<Failure, CountryOption?>> byId(int id) async {
    if (selected != null) return selected!.future;
    return const Right(canada);
  }
}

void main() {
  test('country search ignores a stale result and keeps options on failure', () async {
    final lookup = _Lookup();
    final cubit = CountryPickerCubit(lookup);
    addTearDown(cubit.close);
    final pending = Completer<Either<Failure, List<CountryOption>>>();
    lookup.pending = pending;
    final old = cubit.search('old');
    await cubit.search('CA');
    pending.complete(const Right([]));
    await old;
    expect(cubit.state.options, [canada]);
    expect(cubit.state.loading, isFalse);
    lookup.fail = true;
    await cubit.search('CA');
    expect(cubit.state.options, [canada]);
    expect(cubit.state.error, isNotNull);
    lookup.fail = false;
    await cubit.search('CA');
    expect(cubit.state.error, isNull);
  });

  test('country rehydration merges by identity and ignores a reply after disposal', () async {
    final lookup = _Lookup();
    final cubit = CountryPickerCubit(lookup);
    await cubit.search('CA');
    expect(await cubit.loadById(2), canada);
    expect(cubit.state.options, [canada]);
    final pending = Completer<Either<Failure, CountryOption?>>();
    lookup.selected = pending;
    final request = cubit.loadById(2);
    await cubit.close();
    pending.complete(const Right(canada));
    expect(await request, isNull);
  });
}
