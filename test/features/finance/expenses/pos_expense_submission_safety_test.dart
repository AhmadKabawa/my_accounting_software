import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_shift_context.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_submission.dart';

import 'expense_test_support.dart';

void main() {
  test('cashier double-submit saves and posts exactly one expense', () async {
    final access = await expenseAccess();
    final repository = _PausedPosExpenseRepository();
    final submission = ExpenseSubmission(
      repository,
      access,
      4,
      shift: _shift,
    );
    addTearDown(submission.close);
    addTearDown(access.close);

    final original = submission.submit(sampleDraft, post: true);
    await repository.saveStarted.future;
    expect(submission.state.busy, isTrue);
    expect(await submission.submit(sampleDraft, post: true), isFalse);
    repository.releaseSave.complete();

    expect(await original, isTrue);
    expect(submission.state.completed, isTrue);
    expect(repository.inserts, 1);
    expect(repository.posts, 0);
    expect(repository.shiftPosts, [(7, 8)]);
    expect(await submission.submit(sampleDraft, post: true), isFalse);
    expect(repository.shiftPosts, [(7, 8)]);
  });

  test('cashier cannot submit draft-only or use another currency', () async {
    final access = await expenseAccess();
    final repository = _PausedPosExpenseRepository();
    final submission = ExpenseSubmission(
      repository,
      access,
      4,
      shift: _shift,
    );
    addTearDown(submission.close);
    addTearDown(access.close);

    final otherCurrency = ExpenseDraft(
      branchId: sampleDraft.branchId,
      categoryId: sampleDraft.categoryId,
      accountId: sampleDraft.accountId,
      amount: Money.parse('100.00', 1),
      date: sampleDraft.date,
      rate: sampleDraft.rate,
    );
    repository.releaseSave.complete();
    expect(await submission.submit(sampleDraft, post: false), isFalse);
    expect(await submission.submit(otherCurrency, post: true), isFalse);
    expect(repository.inserts, 0);
    expect(repository.shiftPosts, isEmpty);
  });
}

const _shift = ExpenseShiftContext(
  session: 7,
  branch: 4,
  branchName: 'Branch A',
  account: ExpenseOption(2, 'Drawer', currencyId: 2, cash: true),
  currency: expenseCurrency,
);

final class _PausedPosExpenseRepository extends ExpensesFake {
  final saveStarted = Completer<void>();
  final releaseSave = Completer<void>();
  final shiftPosts = <(int, int)>[];

  @override
  Future<Either<Failure, int>> saveDraft(ExpenseDraft draft, {int? id}) async {
    if (!saveStarted.isCompleted) saveStarted.complete();
    await releaseSave.future;
    return super.saveDraft(draft, id: id);
  }

  @override
  Future<Either<Failure, Unit>> postForShift(int session, int id) async {
    shiftPosts.add((session, id));
    posted = true;
    return const Right(unit);
  }
}
