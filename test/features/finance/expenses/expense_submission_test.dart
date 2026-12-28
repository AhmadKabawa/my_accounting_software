import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_shift_context.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_shift_failure.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_submission.dart';
import 'expense_test_support.dart';

void main() {
  test(
    'shift closing after the editor opens rejects posting and attachment',
    () async {
      final access = await expenseAccess();
      final repo = _PosExpenseFake()..closed = true;
      final cubit = ExpenseSubmission(repo, access, 4, shift: _scope);
      addTearDown(cubit.close);
      addTearDown(access.close);

      expect(
        await cubit.submit(sampleDraft, post: true, receipt: '4/test.png'),
        isFalse,
      );
      expect(cubit.state.failure, ExpenseKeys.shiftChanged);
      expect(repo.sessionRequests, [7]);
      expect(repo.posts, 0);
      expect(repo.attributedPosts, 0);
      expect(repo.attaches, 0);
    },
  );

  test('a lost POS post response and failed receipt only post once', () async {
    final access = await expenseAccess();
    final repo = _PosExpenseFake()
      ..loseResponse = true
      ..failAttach = true;
    final cubit = ExpenseSubmission(repo, access, 4, shift: _scope);
    addTearDown(cubit.close);
    addTearDown(access.close);

    expect(
      await cubit.submit(sampleDraft, post: true, receipt: '4/test.png'),
      isFalse,
    );
    expect(repo.attributedPosts, 1);
    expect(repo.attaches, 0);

    repo.closed = true;
    expect(
      await cubit.submit(sampleDraft, post: true, receipt: '4/test.png'),
      isFalse,
    );
    expect(cubit.state.failure, ExpenseKeys.postedAttachFailed);
    expect(cubit.state.posted, isTrue);
    repo.failAttach = false;
    expect(
      await cubit.submit(sampleDraft, post: true, receipt: '4/test.png'),
      isTrue,
    );
    expect(repo.inserts, 1);
    expect(repo.attributedPosts, 1);
    expect(repo.sessionRequests, [7, 7]);
    expect(repo.attaches, 2);
    expect(repo.posts, 0);
  });

  test('POS submission refuses an alternate cash account locally', () async {
    final access = await expenseAccess();
    final repo = _PosExpenseFake();
    final cubit = ExpenseSubmission(repo, access, 4, shift: _scope);
    addTearDown(cubit.close);
    addTearDown(access.close);
    final alternate = ExpenseDraft(
      branchId: sampleDraft.branchId,
      categoryId: sampleDraft.categoryId,
      accountId: 99,
      amount: sampleDraft.amount,
      date: sampleDraft.date,
      rate: sampleDraft.rate,
    );
    expect(await cubit.submit(alternate, post: true), isFalse);
    expect(repo.inserts, 0);
    expect(repo.sessionRequests, isEmpty);
  });

  test(
    'failed post retains draft identity and retries without another insert',
    () async {
      final access = await expenseAccess();
      final repo = ExpensesFake();
      final cubit = ExpenseSubmission(repo, access, 4);
      expect(await cubit.submit(sampleDraft, post: true), isFalse);
      expect(cubit.state.id, 8);
      expect(repo.inserts, 1);
      repo.failPost = false;
      expect(await cubit.submit(sampleDraft, post: true), isTrue);
      expect(repo.inserts, 1);
      expect(repo.posts, 2);
      await cubit.close();
      await access.close();
    },
  );

  test('attachment retry after a confirmed post does not post again', () async {
    final access = await expenseAccess();
    final repo = ExpensesFake()
      ..failPost = false
      ..failAttach = true;
    final cubit = ExpenseSubmission(repo, access, 4);
    expect(
      await cubit.submit(sampleDraft, post: true, receipt: '4/a.png'),
      isFalse,
    );
    expect(cubit.state.posted, isTrue);
    repo.failAttach = false;
    expect(
      await cubit.submit(sampleDraft, post: true, receipt: '4/a.png'),
      isTrue,
    );
    expect(repo.posts, 1);
    expect(repo.inserts, 1);
    expect(repo.attaches, 2);
    await cubit.close();
    await access.close();
  });

  test('no operating permission means no draft or RPC', () async {
    final access = await expenseAccess(write: false);
    final repo = ExpensesFake();
    final cubit = ExpenseSubmission(repo, access, 4);
    expect(await cubit.submit(sampleDraft, post: true), isFalse);
    expect(repo.inserts, 0);
    expect(repo.posts, 0);
    await cubit.close();
    await access.close();
  });
}

const _scope = ExpenseShiftContext(
  session: 7,
  branch: 4,
  branchName: 'Branch A',
  account: ExpenseOption(2, 'Drawer', currencyId: 2, cash: true),
  currency: expenseCurrency,
);

final class _PosExpenseFake extends ExpensesFake {
  final sessionRequests = <int>[];
  int attributedPosts = 0;
  bool closed = false;
  bool loseResponse = false;

  @override
  Future<Either<Failure, Unit>> postForShift(int session, int id) async {
    sessionRequests.add(session);
    if (posted) return const Right(unit);
    if (closed)
      return const Left(
        ExpenseShiftRejected(ExpenseShiftRejection.changed),
      );
    posted = true;
    attributedPosts++;
    return loseResponse ? const Left(NetworkFailure()) : const Right(unit);
  }
}
