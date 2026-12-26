import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expense_review_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_review.dart';
import 'expense_test_support.dart';

void main() {
  final row = ExpenseReview(
    id: 8,
    branch: 4,
    cashierId: 'cashier',
    cashier: 'Cashier',
    category: 'Category',
    money: expenseMoney,
    currency: expenseCurrency,
    date: DateTime(2026, 12, 25),
    reviewed: false,
  );
  test('review defaults to unreviewed and filters the scoped table RPC', () {
    final parameters = ExpenseReviewRepository.parameters(
      4,
      const ReviewQuery(),
    );
    expect(parameters['p_branch_id'], 4);
    expect(parameters['review_status'], 'not.ilike.REVIEWED');
    expect(
      ExpenseReviewRepository.parameters(
        4,
        const ReviewQuery(reviewed: true),
      )['review_status'],
      'ilike.REVIEWED',
    );
  });
  test(
    'review projection keeps missing RLS metadata absent rather than displaying IDs',
    () {
      final reviewed = row.withMetadata(
        opened: DateTime(2026, 12, 25),
        reviewedAt: DateTime(2026, 12, 25, 12),
      );
      expect(reviewed.reviewer, isNull);
      expect(reviewed.sessionOpened, DateTime(2026, 12, 25));
      expect(reviewed.reviewedAt, DateTime(2026, 12, 25, 12));
      expect(reviewed.cashier, row.cashier);
    },
  );
  test('manager can mark, cashier/auditor and self-review cannot', () async {
    final manager = await expenseAccess(role: 'MANAGER');
    expect(ExpenseReviewAccess.canMark(manager, 4, row), isTrue);
    await manager.close();
    for (final role in ['CASHIER', 'AUDITOR']) {
      final access = await expenseAccess(role: role);
      expect(ExpenseReviewAccess.canMark(access, 4, row), isFalse);
      await access.close();
    }
    final self = await expenseAccess(userId: 'cashier');
    expect(ExpenseReviewAccess.canMark(self, 4, row), isFalse);
    await self.close();
  });
}
