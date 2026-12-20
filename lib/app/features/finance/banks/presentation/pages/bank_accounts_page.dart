import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_accounts_list_config.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_keys.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/routing/banks_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_status_page.dart';

class BankAccountsPage extends StatelessWidget {
  const BankAccountsPage({
    super.key,
    required this.id,
    this.repository,
    this.createCubit,
  });

  final int id;
  final BanksRepository? repository;
  final BankAccountsCubit Function(Bank bank)? createCubit;

  @override
  Widget build(BuildContext context) => _ParentList(
    id: id,
    repository: repository ?? sl<BanksRepository>(),
    createCubit: createCubit ??
        (parent) => sl<BankAccountsCubit>(param1: parent),
  );
}

class _ParentList extends StatefulWidget {
  const _ParentList({
    required this.id,
    required this.repository,
    required this.createCubit,
  });

  final int id;
  final BanksRepository repository;
  final BankAccountsCubit Function(Bank bank) createCubit;

  @override
  State<_ParentList> createState() => _ParentListState();
}

class _ParentListState extends State<_ParentList> {
  Future<Either<Failure, Bank?>>? _parent;

  @override
  void didUpdateWidget(covariant _ParentList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id ||
        oldWidget.repository != widget.repository) {
      _parent = null;
    }
  }

  Future<void> _retry() async {
    setState(() {
      _parent = widget.repository.byId(widget.id);
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(BanksRoutes.list.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = BankAccess(access);
    if (!grants.readAccounts) {
      return const FinanceAccessPage();
    }

    return FutureBuilder<Either<Failure, Bank?>>(
      future: _parent ??= widget.repository.byId(widget.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const FinanceStatusPage(
            titleKey: BankKeys.accounts,
            loading: true,
          );
        }

        final result = snapshot.data;
        if (result == null) {
          return FinanceStatusPage(
            titleKey: BankKeys.accounts,
            messageKey: ErrorKeys.unknown,
            onRetry: _retry,
            onBack: _back,
            backLabel: BankKeys.banks,
          );
        }

        return result.fold(
          (failure) => FinanceStatusPage(
            titleKey: BankKeys.accounts,
            messageKey: failure.messageKey,
            onRetry: _retry,
            onBack: _back,
            backLabel: BankKeys.banks,
          ),
          (bank) {
            if (bank == null) {
              return FinanceStatusPage(
                titleKey: BankKeys.accounts,
                messageKey: ErrorKeys.notFound,
                onBack: _back,
                backLabel: BankKeys.banks,
              );
            }

            return CrudListScreen<
              BankAccount,
              BankQuery,
              BankAccountsCubit,
              PagedMutationKind
            >(
              config: bankAccountsListConfig(
                bank,
                () => widget.createCubit(bank),
                _back,
                widget.repository,
              ),
            );
          },
        );
      },
    );
  }
}
