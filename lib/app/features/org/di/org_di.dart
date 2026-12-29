import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/data/org_repository_impl.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/domain/org_models.dart';
import 'package:accounting_software/app/features/org/presentation/branch_detail_cubit.dart';
import 'package:accounting_software/app/features/org/presentation/org_access.dart';
import 'package:accounting_software/app/features/org/presentation/org_list_cubits.dart';

import 'package:accounting_software/app/features/org/employees/data/employees_repository_impl.dart';
import 'package:accounting_software/app/features/org/employees/domain/employees_repository.dart';
import 'package:accounting_software/app/features/org/pos_terminals/data/org_pos_repository_impl.dart';
import 'package:accounting_software/app/features/org/pos_terminals/domain/org_pos_repository.dart';

void initOrgDI({
  required OrgPosCashboxLookup posCashboxes,
  required String Function() newPosRequest,
}) {
  sl.registerLazySingleton<EmployeesRepository>(
    () => EmployeesRepositoryImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton(() => OrgRemote(sl<IApiClient>()));
  sl.registerLazySingleton<OrgRepository>(
    () => OrgRepositoryImpl(sl<OrgRemote>()),
  );
  sl.registerLazySingleton<OrgPosRepository>(
    () => OrgPosRepositoryImpl(
      sl<IApiClient>(),
      posCashboxes,
      sl<OrgRepository>(),
      newPosRequest,
    ),
  );
  OrgAccess access() => OrgAccess(sl<AccessCubit>());
  sl.registerFactory(
    () => BranchesCubit(sl<OrgRepository>(), access(), sl<FlashMessages>()),
  );
  sl.registerFactoryParam<BranchDetailCubit, int, void>(
    (id, _) => BranchDetailCubit(sl<OrgRepository>(), access(), id),
  );
  sl.registerFactoryParam<WarehouseListCubit, Branch, void>(
    (branch, _) => WarehouseListCubit.branch(
      sl<OrgRepository>(),
      access(),
      sl<FlashMessages>(),
      branch,
    ),
  );
  sl.registerFactory(
    () => CentralWarehousesCubit(
      sl<OrgRepository>(),
      access(),
      sl<FlashMessages>(),
    ),
  );
}
