import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/data/org_repository_impl.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';

void initOrgDI() {
  sl.registerLazySingleton(() => OrgRemote(sl<IApiClient>()));
  sl.registerLazySingleton<OrgRepository>(
    () => OrgRepositoryImpl(sl<OrgRemote>()),
  );
  sl.registerFactory(() {
    final access = sl<AccessCubit>();
    return OrgCubit(
      repository: sl<OrgRepository>(),
      canRead: () => access.state.isReady,
      canManage: () => access.can(Permissions.organization.manage),
      canCentral: () => access.can(Permissions.warehouse.centralAccess),
    );
  });
}
