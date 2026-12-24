import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';

bool canUseProductQuickSetup(AccessCubit access) =>
    access.state.isReady &&
    access.state.selectedBranchId != null &&
    access.canOperate(const Permission('catalog.manage')) &&
    access.can(const Permission('pricing.manage')) &&
    access.can(const Permission('costs.manage'));
