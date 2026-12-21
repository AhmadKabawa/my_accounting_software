import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_list_config.dart';

class FinanceMasterPage extends StatelessWidget {
  const FinanceMasterPage({
    super.key,
    this.createCubit,
    this.initialKind = FinanceMasterKind.expenseCategory,
    this.initialSearch = '',
  });

  final FinanceMasterCubit Function()? createCubit;
  final FinanceMasterKind initialKind;
  final String initialSearch;

  @override
  Widget build(BuildContext context) =>
      CrudListScreen<
        FinanceMasterRow,
        FinanceMasterQuery,
        FinanceMasterCubit,
        PagedMutationKind
      >(
        key: ValueKey((initialKind, initialSearch)),
        config: config(
          createCubit ??
              () => sl<FinanceMasterCubit>(
                param1: (kind: initialKind, search: initialSearch),
              ),
          initialKind,
        ),
      );
}
