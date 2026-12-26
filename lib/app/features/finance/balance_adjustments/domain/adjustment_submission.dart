import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:dartz/dartz.dart';

import 'balance_adjustment.dart';

typedef ReadAdjustment = Future<Either<Failure, BalanceAdjustment>> Function(int);
typedef SaveAdjustment = Future<Either<Failure, int>> Function(
  AdjustmentDraft draft, {
    int? id,
});
typedef PostAdjustment = Future<Either<Failure, Unit>> Function(int);

/// Transaction lifecycle independent of the UI. Persist the draft identifier
/// before issuing the posting RPC; reconcile uncertain responses by reading
/// that same record on retry rather than inserting a second adjustment.
class AdjustmentSubmission {
  AdjustmentSubmission({
    required this.read,
    required this.save,
    required this.post,
    required this.allowed,
    int? originalId,
  }) : _id = originalId;

  final ReadAdjustment read;
  final SaveAdjustment save;
  final PostAdjustment post;
  final bool Function() allowed;
  int? _id;
  bool _busy = false;
  bool _completed = false;

  int? get id => _id;
  bool get busy => _busy;
  bool get completed => _completed;

  Future<Either<Failure, int>> submit(
    AdjustmentDraft draft, {
      required bool shouldPost,
  }) async {
    if (_busy || _completed || !draft.isValid) {
      return const Left(ValidationFailure());
    }
    if (!allowed()) return const Left(PermissionFailure());
    _busy = true;
    try {
      if (_id case final id?) {
        final current = await read(id);
        final failure = current.fold((failure) => failure, (_) => null);
        if (failure != null) return Left(failure);
        final record = current.fold((_) => null, (row) => row)!;
        if (record.posted) {
          _completed = true;
          return Right(id);
        }
        if (!record.draft) return const Left(ValidationFailure());
      }
      if (!allowed()) return const Left(PermissionFailure());
      final saved = await save(draft, id: _id);
      final failure = saved.fold((failure) => failure, (_) => null);
      if (failure != null) return Left(failure);
      _id = saved.fold((_) => null, (id) => id)!;
      if (shouldPost) {
        if (!allowed()) return const Left(PermissionFailure());
        final result = await post(_id!);
        final failure = result.fold((failure) => failure, (_) => null);
        if (failure != null) return Left(failure);
      }
      _completed = true;
      return Right(_id!);
    } finally {
      _busy = false;
    }
  }
}
