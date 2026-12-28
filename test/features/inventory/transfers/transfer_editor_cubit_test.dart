import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_catalog.dart';
import 'package:accounting_software/app/features/inventory/transfers/data/transfer_repository.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/stock_transfer.dart';
import 'package:accounting_software/app/features/inventory/transfers/domain/transfer_draft.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_editor_cubit.dart';
import 'package:accounting_software/app/features/inventory/transfers/presentation/transfer_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'transfer_domain_test.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Fake implements IApiClient {}

class _Catalog extends CountRepository {
  const _Catalog(super.api);

  @override
  Future<Either<Failure, int?>> barcode(String barcode) async =>
      Right(barcode == 'known' ? 1 : null);
}

class _Repository extends TransferRepository {
  _Repository(super.api, super.catalogSource);

  final requests = <(int, Completer<Either<Failure, Map<int, Decimal>>>)>[];

  @override
  Future<Either<Failure, Map<int, Decimal>>> balances(
    int id,
    TransferScope scope,
  ) {
    final response = Completer<Either<Failure, Map<int, Decimal>>>();
    requests.add((id, response));
    return response.future;
  }
}

const _catalog = CountCatalog(
  {1: CountVariant(id: 1, product: 1, sku: 'SKU', name: 'Variant', active: true)},
  {1: 'Product'},
  {},
  {},
);

void main() {
  late AccessCubit access;
  late _Repository repository;
  late TransferEditorCubit editor;

  setUp(() async {
    final repo = _Access();
    when(repo.getMyAccess).thenAnswer(
      (_) async => Right(fixtureScope(receiver: true).snapshot!),
    );
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
    await access.load();
    final api = _Api();
    repository = _Repository(api, _Catalog(api));
    editor = TransferEditorCubit(
      repository,
      access,
      _catalog,
      TransferDraft(uuid: 'draft', from: 1, to: 2),
    );
  });

  tearDown(() async {
    await editor.close();
    await access.close();
  });

  test('sender refresh preserves lines and ignores old requests after A B A', () async {
    editor.draft.scan(1);
    final first = editor.loadBalances();
    final second = editor.source(2);
    final third = editor.source(1);
    expect(repository.requests.map((r) => r.$1), [1, 2, 1]);
    expect(editor.draft.quantities[1], Decimal.one);
    expect(editor.draft.to, isNull);
    expect(editor.balances, isEmpty);
    repository.requests[2].$2.complete(Right({1: Decimal.parse('3')}));
    await third;
    repository.requests[1].$2.complete(Right({1: Decimal.parse('9')}));
    await second;
    repository.requests[0].$2.complete(Right({1: Decimal.parse('7')}));
    await first;
    expect(editor.balances[1], Decimal.parse('3'));
    expect(editor.loadingBalances, isFalse);
    expect(editor.dirty, isTrue);
  });

  test('queued HID scans merge and unknown barcode preserves lines', () async {
    editor.scan('known');
    editor.scan('known');
    await editor.stream.firstWhere((_) => !editor.scanning);
    expect(editor.draft.quantities, {1: Decimal.parse('2')});
    expect(editor.failure, isNull);
    editor.scan('unknown');
    await editor.stream.firstWhere((_) => !editor.scanning);
    expect(editor.draft.quantities, {1: Decimal.parse('2')});
    expect(editor.failure, TransferKeys.unknownBarcode);
  });
}
