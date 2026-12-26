import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_submission.dart';
import 'expense_test_support.dart';

void main() {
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
