import 'package:accounting_software/app/features/finance/expenses/data/expense_receipts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/expenses/data/expenses_repository.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense.dart';
import 'package:accounting_software/app/features/finance/expenses/domain/expense_access.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expense_keys.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_cubit.dart';
import 'package:accounting_software/app/features/finance/expenses/presentation/expenses_list_config.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class ExpensesPage extends StatelessWidget {
  const ExpensesPage({
    super.key,
    required this.repository,
    required this.receipts,
    required this.flashMessages,
    required this.access,
  });
  final ExpensesRepository repository;
  final ExpenseReceipts receipts;
  final FlashMessages flashMessages;
  final AccessCubit access;
  @override
  Widget build(BuildContext context) => BlocBuilder<AccessCubit, AccessState>(
    bloc: access,
    builder: (context, state) {
      final branch = state.selectedBranchId;
      if (!access.can(ExpenseAccess.read)) {
        return FinanceAccessPage(titleKey: ExpenseKeys.title, access: access);
      }
      if (branch == null) {
        return const FinanceStatusPage(
          titleKey: ExpenseKeys.title,
          messageKey: ExpenseKeys.noBranch,
        );
      }
      if (!ExpenseAccess.canRead(access, branch)) {
        return FinanceAccessPage(titleKey: ExpenseKeys.title, access: access);
      }
      return _ExpenseList(
        key: ValueKey(state),
        repository: repository,
        receipts: receipts,
        flashMessages: flashMessages,
        access: access,
        branch: branch,
      );
    },
  );
}

class _ExpenseList extends StatefulWidget {
  const _ExpenseList({
    super.key,
    required this.repository,
    required this.receipts,
    required this.flashMessages,
    required this.access,
    required this.branch,
  });
  final ExpensesRepository repository;
  final ExpenseReceipts receipts;
  final FlashMessages flashMessages;
  final AccessCubit access;
  final int branch;
  @override
  State<_ExpenseList> createState() => _ExpenseListState();
}

class _ExpenseListState extends State<_ExpenseList> {
  late Future<Either<Failure, ExpenseLookups>> _lookups = _load();
  late Future<List<ExpenseOption>> _quick = _loadQuick();

  Future<List<ExpenseOption>> _loadQuick() async {
    final lookups = (await _lookups).fold<ExpenseLookups?>(
      (_) => null,
      (data) => data,
    );
    if (!mounted ||
        lookups == null ||
        !ExpenseAccess.canWrite(widget.access, widget.branch))
      return [];
    return ExpensesRepository.quickCategories(
      widget.repository,
      widget.branch,
      lookups.categories,
    );
  }

  void _retry() => setState(() {
    _lookups = _load();
    _quick = _loadQuick();
  });
  Future<Either<Failure, ExpenseLookups>> _load() => widget.repository.lookups(
    widget.branch,
    readParties: widget.access.can(ExpenseAccess.parties),
  );
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Either<Failure, ExpenseLookups>>(
        future: _lookups,
        builder: (context, snapshot) {
          final data = snapshot.data;
          if (data == null) {
            return FinanceStatusPage(
              titleKey: ExpenseKeys.title,
              loading: !snapshot.hasError,
              onRetry: _retry,
            );
          }
          return data.fold(
            (failure) => FinanceStatusPage(
              titleKey: ExpenseKeys.title,
              messageKey: failure.messageKey,
              onRetry: _retry,
            ),
            (lookups) => BlocProvider.value(
              value: widget.access,
              child: FutureBuilder<List<ExpenseOption>>(
                future: _quick,
                builder: (context, usage) => CrudListScreen(
                  config: expensesListConfig(
                    () => ExpensesCubit(
                      widget.repository,
                      widget.access,
                      widget.branch,
                      widget.flashMessages,
                    ),
                    lookups,
                    widget.receipts,
                    quickCategories: usage.data ?? const [],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
