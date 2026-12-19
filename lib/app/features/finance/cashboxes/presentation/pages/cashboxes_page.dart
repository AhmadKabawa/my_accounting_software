import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_currencies_list_config.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_keys.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashboxes_list_config.dart';

class CashboxesPage extends StatefulWidget {
  const CashboxesPage({
    super.key, this.createCashboxes, this.createCurrencies,
  });
  final CashboxesListCubit Function()? createCashboxes;
  final CashboxCurrenciesCubit Function(Cashbox)? createCurrencies;
  @override
  State<CashboxesPage> createState() => _CashboxesPageState();
}

class _CashboxesPageState extends State<CashboxesPage> {
  Cashbox? _selected;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    final grants = CashboxAccess(access);
    final selected = _selected;
    return Scaffold(
      body: SafeArea(
        child: !grants.canRead
          ? FormPageTemplate(
              titleKey: CashboxKeys.cashboxes,
              state: access.state.status == AccessStatus.loading ||
                  access.state.status == AccessStatus.initial
                  ? AppPageState.loading : AppPageState.content,
              child: Column(
                children: [
                  const AppText(ErrorKeys.permission),
                  AppButton(CommonKeys.retry, onPressed: access.retry),
                ],
              ),
            )
          : selected != null && grants.canReadBranch(selected.draft.branchId)
            ? CrudListScreen<
                CashboxCurrency, CashboxQuery, CashboxCurrenciesCubit,
                PagedMutationKind
              >(
                config: cashboxCurrenciesListConfig(
                  selected,
                  () => widget.createCurrencies?.call(selected) ??
                      sl<CashboxCurrenciesCubit>(param1: selected),
                  () => setState(() => _selected = null),
                  canWrite: grants.canWriteBranch(selected.draft.branchId),
                ),
              )
            : CrudListScreen<
                Cashbox, CashboxQuery, CashboxesListCubit, PagedMutationKind
              >(
                config: cashboxesListConfig(
                  widget.createCashboxes ?? () => sl<CashboxesListCubit>(),
                  (row) {
                    if (grants.canReadBranch(row.draft.branchId)) {
                      setState(() => _selected = row);
                    }
                  },
                  canCreate: grants.canManage &&
                      grants.operatingBranchIds.isNotEmpty,
                ),
              ),
      ),
    );
  }
}

