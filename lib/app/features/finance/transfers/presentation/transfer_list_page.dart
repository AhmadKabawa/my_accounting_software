import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_access.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_page.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_config.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_list_cubit.dart';

class TransferListPage extends StatelessWidget {
  const TransferListPage({super.key, this.id, this.createCubit});
  final int? id;
  final TransferListCubit Function()? createCubit;
  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!access.can(TransferAccess.read)) {
      return FinanceAccessPage(titleKey: MoneyTransferKeys.title, access: access);
    }
    final scope = (access.state.snapshot?.userId, access.state.selectedBranchId,
      access.state.snapshot?.viewableBranches.map((branch) => branch.id).join(','), id);
    if (id case final transferId?) {
      return BlocProvider(key: ValueKey(scope),
        create: (_) => TransferDetailCubit(sl<TransferRepository>(), access, transferId)..load(),
        child: const TransferDetailPage());
    }
    return CrudListScreen<MoneyTransfer, TransferQuery, TransferListCubit, PagedMutationKind>(
      key: ValueKey(scope), config: transferListConfig(createCubit ?? () =>
        TransferListCubit(sl<TransferRepository>(), access, sl<FlashMessages>())),
    );
  }
}
