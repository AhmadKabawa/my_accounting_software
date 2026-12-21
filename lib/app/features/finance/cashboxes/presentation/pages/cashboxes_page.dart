import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart';

import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/routing/cashboxes_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';

class CashboxesPage extends StatelessWidget {
  const CashboxesPage({super.key, this.createCashboxes});
  final CashboxesListCubit Function()? createCashboxes;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = CashboxAccess(access);
    if (!(grants.canRead)) {
      return FinanceAccessPage(titleKey: CashboxKeys.cashboxes, access: access);
    }
    return CrudListScreen<Cashbox, CashboxQuery, CashboxesListCubit, PagedMutationKind>(
      config: cashboxesListConfig(
        createCashboxes ?? () => sl<CashboxesListCubit>(),
        (row) {
          if (grants.canReadBranch(row.draft.branchId)) {
            context.goNamed(CashboxesRoutes.currencies.name,
              pathParameters: {'id': row.id.toString()});
          }
        },
        canCreate: grants.canManage && grants.operatingBranchIds.isNotEmpty,
      ),
    );
  }
}
