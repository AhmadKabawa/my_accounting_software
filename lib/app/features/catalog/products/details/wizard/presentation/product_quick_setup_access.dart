import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';

bool canUseProductQuickSetup(AccessCubit access) =>
    AppConfig.productRollups &&
    AppConfig.workPanelCostBatch &&
    access.state.isReady &&
    access.state.selectedBranchId != null &&
    access.canOperate(const Permission('catalog.manage')) &&
    access.can(const Permission('pricing.manage')) &&
    access.can(const Permission('costs.manage'));
