import 'package:equatable/equatable.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/core/foundation/types/paged_query.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';

class ExpenseReview {
  const ExpenseReview({
    required this.id,
    required this.branch,
    required this.cashierId,
    required this.cashier,
    required this.category,
    required this.money,
    required this.currency,
    required this.date,
    required this.reviewed,
    this.reference,
    this.notes,
    this.sessionId,
    this.sessionOpened,
    this.reviewedAt,
    this.reviewer,
  });
  final int id, branch;
  final String cashierId, cashier, category;
  final Money money;
  final ExpenseCurrency currency;
  final DateTime date;
  final bool reviewed;
  final String? reference, notes, reviewer;
  final int? sessionId;
  final DateTime? sessionOpened, reviewedAt;
  ExpenseReview withMetadata({
    DateTime? opened,
    DateTime? reviewedAt,
    String? reviewer,
  }) => ExpenseReview(
    id: id,
    branch: branch,
    cashierId: cashierId,
    cashier: cashier,
    category: category,
    money: money,
    currency: currency,
    date: date,
    reviewed: reviewed,
    reference: reference,
    notes: notes,
    sessionId: sessionId,
    sessionOpened: opened,
    reviewedAt: reviewedAt,
    reviewer: reviewer,
  );
}

abstract final class ExpenseReviewAccess {
  static const read = Permission(
    'accounting.manage|finance.view|finance.expenses|accounting.view|reports.view',
  );
  static bool canRead(AccessCubit access, int branch) =>
      access.state.selectedBranchId == branch &&
      access.can(read) &&
      (access.state.snapshot?.viewableBranches.any((b) => b.id == branch) ??
          false);
  static const accountingManage = Permission('accounting.manage');
  static const financeView = Permission('finance.view');
  static bool canMark(AccessCubit access, int branch, ExpenseReview row) {
    final snapshot = access.state.snapshot;
    if (snapshot == null ||
        !canRead(access, branch) ||
        !access.canOperateInSelectedBranch ||
        row.branch != branch ||
        row.reviewed ||
        row.cashierId == snapshot.userId)
      return false;
    if (!snapshot.isSuperAdmin &&
        snapshot.roles.any((r) => r.code == 'CASHIER' || r.code == 'AUDITOR'))
      return false;
    return access.can(accountingManage) ||
        (access.can(financeView) && access.can(ExpenseAccess.manage));
  }
}

class ReviewQuery extends Equatable implements PagedQuery<ReviewQuery> {
  const ReviewQuery({this.reviewed = false, this.page = 1, this.pageSize = 25});
  final bool reviewed;
  @override
  final int page, pageSize;
  @override
  String get search => '';
  @override
  bool get hasActiveFilters => reviewed;
  @override
  ReviewQuery withSearch(String value) => this;
  @override
  ReviewQuery withPage(int value) =>
      ReviewQuery(reviewed: reviewed, page: value, pageSize: pageSize);
  @override
  ReviewQuery cleared() => ReviewQuery(pageSize: pageSize);
  @override
  List<Object?> get props => [reviewed, page, pageSize];
}
