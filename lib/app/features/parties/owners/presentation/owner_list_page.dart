import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/state_management/paged_list/paged_list_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_access.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_detail_page.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_keys.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_config.dart';
import 'package:accounting_software/app/features/parties/owners/presentation/owner_list_cubit.dart';

class OwnerListPage extends StatelessWidget {
  const OwnerListPage({super.key, this.id, this.createCubit, this.accountLink});
  final int? id;
  final Widget? Function(int partyId)? accountLink;
  final OwnerListCubit Function()? createCubit;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<AccessCubit>();
    if (!OwnerAccess.canRead(access)) {
      return DetailPageTemplate(titleKey: OwnerKeys.title, sections: const [],
        state: access.state.status == AccessStatus.loading || access.state.status == AccessStatus.initial
          ? AppPageState.loading : AppPageState.error,
        errorKey: ErrorKeys.permission, onRetry: access.retry);
    }
    final scope = (access.state.snapshot?.userId,
      access.state.selectedBranchId, id, OwnerDetailCubit.canReadHistory(access));
    if (id case final ownerId?) {
      return BlocProvider(key: ValueKey(scope),
        create: (_) => OwnerDetailCubit(sl<OwnerRepository>(), access, ownerId)..load(),
        child: OwnerDetailPage(accountLink: accountLink),
      );
    }
    return CrudListScreen<Owner, OwnerQuery, OwnerListCubit, PagedMutationKind>(
      key: ValueKey(scope),
      config: ownerListConfig(createCubit ?? () => OwnerListCubit(
        sl<OwnerRepository>(), access, sl<FlashMessages>(),
      )),
    );
  }
}
