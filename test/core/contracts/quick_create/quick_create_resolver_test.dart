import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_models.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_resolver.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

class _Contract implements QuickCreateContract {
  @override
  Future<Either<Failure, QuickCreateResult>> create(
    QuickCreateDraft draft,
  ) async {
    return Right(QuickCreateResult(id: 1, name: draft.name));
  }
}

void main() {
  group('QuickCreateResolver', () {
    test('resolves a registered contract', () {
      final resolver = QuickCreateResolver();
      final contract = _Contract();
      resolver.register('brand', contract);
      expect(
        resolver.resolve('brand').getOrElse(() => throw StateError('missing')),
        same(contract),
      );
    });

    test('rejects duplicate registration', () {
      final resolver = QuickCreateResolver()..register('brand', _Contract());
      expect(() => resolver.register('brand', _Contract()), throwsStateError);
    });

    test('rejects an unknown key', () {
      expect(QuickCreateResolver().resolve('brand').isLeft(), isTrue);
    });
  });
}
