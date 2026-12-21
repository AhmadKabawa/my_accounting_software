import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_breadcrumb.dart';

class CashboxCurrenciesPage extends StatelessWidget {
  const CashboxCurrenciesPage({super.key, required this.id, this.repository, this.createCubit});
  final int id;
  final CashboxesRepository? repository;
  final CashboxCurrenciesCubit Function(Cashbox)? createCubit;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = CashboxAccess(access);
    if (!grants.canRead) {
      return FinanceAccessPage(titleKey: CashboxKeys.currencies, access: access);
    }
    return _ParentList(
      key: ValueKey((id, access.state.snapshot)),
      id: id,
      repository: repository ?? sl<CashboxesRepository>(),
      createCubit: createCubit ?? (parent) => sl<CashboxCurrenciesCubit>(param1: parent),
    );
  }
}

class _ParentList extends StatefulWidget {
  const _ParentList({super.key, required this.id, required this.repository,
    required this.createCubit});
  final int id;
  final CashboxesRepository repository;
  final CashboxCurrenciesCubit Function(Cashbox) createCubit;

  @override
  State<_ParentList> createState() => _ParentListState();
}

class _ParentListState extends State<_ParentList> {
  late Future<Either<Failure, Cashbox?>> _parent = widget.repository.byId(widget.id);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(CashboxesRoutes.cashboxes.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = CashboxAccess(access);
    return FutureBuilder<Either<Failure, Cashbox?>>(
      future: _parent,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const FinanceStatusPage(
            titleKey: CashboxKeys.currencies,
            loading: true,
            breadcrumb: FinanceBreadcrumb(
              section: CashboxKeys.cashboxes,
              parentLoading: true,
            ),
          );
        }
        final result = snapshot.data;
        if (snapshot.hasError || result == null) {
          return FinanceStatusPage(titleKey: CashboxKeys.currencies,
            messageKey: ErrorKeys.unknown, onRetry: _retry, onBack: _back, backLabel: CashboxKeys.cashboxes);
        }
        return result.fold(
          (failure) => FinanceStatusPage(titleKey: CashboxKeys.currencies,
            messageKey: failure.messageKey, onRetry: _retry, onBack: _back, backLabel: CashboxKeys.cashboxes),
          (parent) {
            if (parent == null) {
              return FinanceStatusPage(titleKey: CashboxKeys.currencies,
                messageKey: ErrorKeys.notFound, onBack: _back, backLabel: CashboxKeys.cashboxes);
            }
            if (!grants.canReadBranch(parent.draft.branchId)) { return FinanceStatusPage(titleKey: CashboxKeys.currencies, messageKey: ErrorKeys.permission, onBack: _back, backLabel: CashboxKeys.cashboxes); }
            return CrudListScreen<CashboxCurrency, CashboxQuery, CashboxCurrenciesCubit, PagedMutationKind>(
              config: cashboxCurrenciesListConfig(parent, () => widget.createCubit(parent), _back
              , canWrite: grants.canWriteBranch(parent.draft.branchId)),
            );
          },
        );
      },
    );
  }

  void _retry() => setState(() => _parent = widget.repository.byId(widget.id));
}
