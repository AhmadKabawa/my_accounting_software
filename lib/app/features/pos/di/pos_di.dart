import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/network_info/network_info.dart';
import 'package:accounting_software/app/core/storage/secure/secure_storage_service.dart';
import '../data/pos_repository.dart';
import '../domain/pos_shift_read_repository.dart';
import '../presentation/pos_controller.dart';
import '../data/pos_portal_repository_impl.dart';
import '../domain/pos_portal_repository.dart';

void initPosDI() {
  sl.registerLazySingleton<PosPortalRepository>(
  () => PosPortalRepositoryImpl(sl<IApiClient>()),
);
  sl.registerLazySingleton<PosRepository>(()=>PosRepository(sl<IApiClient>()));
  sl.registerLazySingleton<PosShiftReadRepository>(() => sl<PosRepository>());
  sl.registerFactory<PosController>(()=>PosController(repo:sl<PosRepository>(),
    access:sl<AccessCubit>(),storage:sl<SecureStorageService>(),network:sl<NetworkInfo>()));
}
