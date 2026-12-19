import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_contract.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';

class QuickCreateResolver {
  final Map<String, QuickCreateContract> _contracts = {};

  void register(String key, QuickCreateContract contract) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'key', 'Must not be empty');
    }
    if (_contracts.containsKey(key)) {
      throw StateError('Quick-create contract already registered: $key');
    }
    _contracts[key] = contract;
  }

  Either<Failure, QuickCreateContract> resolve(String key) {
    final contract = _contracts[key];
    if (contract == null) return Left(NotFoundFailure());
    return Right(contract);
  }
}
