import 'package:accounting_software/app/features/inventory/adjustments/domain/count_failures.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/inventory/adjustments/data/count_repository.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/count_catalog.dart';
import 'package:accounting_software/app/features/inventory/adjustments/domain/stock_adjustment.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_editor_cubit.dart';
import 'package:accounting_software/app/features/inventory/adjustments/presentation/count_keys.dart';
import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'count_domain_test.dart' show fixtureScope;

class _Access extends Mock implements AccessRepository {}

class _Api extends Fake implements IApiClient {}

class _Repository extends CountRepository {
  _Repository() : super(_Api());
  final saves = <int?>[];
  int posts = 0;
  Decimal balance = Decimal.one;
  bool stockChanged = true;
  bool saveFails = false;
  @override
  Future<Either<Failure, Map<int, Decimal>>> balances(
    int warehouse,
    CountScope scope,
  ) async => Right({1: balance});
  @override
  Future<Either<Failure, int?>> barcode(String barcode) async =>
      Right(barcode == '123' ? 1 : null);
  @override
  Future<Either<Failure, CountRow>> save(CountDraft draft, CountScope s) async {
    saves.add(draft.id);
    if (saveFails) return const Left(ServerFailure());
    return Right({
      'id': 81,
      'adjustment_number': 'ADJ-81',
      'updated_at': 'version-${saves.length}',
      'items': [
        for (final l in draft.lines.values)
          if (l.counted != null)
            {
              'variant_id': l.variantId,
              'system_quantity': balance.toString(),
              'counted_quantity': l.counted.toString(),
              'notes': l.notes,
            },
      ],
    });
  }

  @override
  Future<Either<Failure, CountRow>> post(
    int id,
    int warehouse,
    CountScope s,
  ) async {
    posts++;
    if (stockChanged) {
      balance = Decimal.fromInt(3);
      return const Left(CountStockChanged({1}));
    }
    return const Right({'adjustment_id': 81});
  }
}

void main() {
  late AccessCubit access;
  late CountEditorCubit editor;
  late _Repository repo;
  setUp(() async {
    final api = _Access();
    when(
      api.getMyAccess,
    ).thenAnswer((_) async => Right(fixtureScope().snapshot!));
    access = AccessCubit(getMyAccess: GetMyAccessUseCase(api));
    await access.load();
    repo = _Repository();
    editor = CountEditorCubit(
      repo,
      access,
      const CountCatalog(
        {
          1: CountVariant(
            id: 1,
            product: 1,
            sku: '123',
            name: 'Variant',
            active: true,
          ),
        },
        {1: 'Product'},
        {},
        {},
      ),
      CountDraft(
        uuid: CountDraft.newUuid(),
        warehouse: 1,
        date: CountDates.today(),
      ),
    );
    await editor.loadBalances();
  });
  tearDown(() async {
    await editor.close();
    await access.close();
  });
  test(
    'queued repeated scans increase same line; unknown scan retains work',
    () async {
      editor.scan('123');
      editor.scan('missing');
      editor.scan('123');
      while (editor.scanning) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(editor.draft.lines.keys, [1]);
      expect(editor.draft.lines[1]!.counted, Decimal.fromInt(2));
      expect(editor.highlighted, 1);
      expect(editor.failure, isNull);
      editor.scan('missing');
      while (editor.scanning) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(editor.failure, CountKeys.unknownBarcode);
      expect(editor.draft.lines[1]!.counted, Decimal.fromInt(2));
    },
  );
  test('a rejected draft write retains unsaved count and request identity', () async {
    repo.saveFails = true;
    final id = editor.draft.uuid;
    editor.addVariant(1).counted = Decimal.fromInt(2);
    editor.changed();
    expect(await editor.save(postAfter: false), isFalse);
    expect(editor.dirty, isTrue);
    expect(editor.draft.id, isNull);
    expect(editor.draft.uuid, id);
    expect(editor.draft.lines[1]!.counted, Decimal.fromInt(2));
    repo.saveFails = false;
    expect(await editor.save(postAfter: false), isTrue);
    expect(repo.saves, [null, null]);
  });

  test(
    'stock rejection retains count, identity and requires explicit retry',
    () async {
      editor.addVariant(1).counted = Decimal.fromInt(2);
      expect(await editor.save(postAfter: true), isFalse);
      expect(editor.failure, CountFailureKeys.stockChanged);
      expect(editor.draft.id, 81);
      expect(editor.draft.lines[1]!.counted, Decimal.fromInt(2));
      expect(editor.draft.lines[1]!.previousExpected, Decimal.one);
      expect(editor.draft.lines[1]!.expected, Decimal.fromInt(3));
      expect(repo.posts, 1);
      repo.stockChanged = false;
      expect(await editor.save(postAfter: true), isTrue);
      expect(repo.saves, [null, 81]);
      expect(repo.posts, 2);
    },
  );
}
