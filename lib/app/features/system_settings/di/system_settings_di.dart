import '../domain/repositories/discount_caps.dart';
import '../data/repositories/discount_caps_remote.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import '../domain/repositories/display_preferences_repository.dart';
import '../data/repositories/display_preferences_remote.dart';
import '../presentation/cubit/display_preferences_cubit.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source.dart';
import 'package:accounting_software/app/features/system_settings/data/datasources/system_settings_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/system_settings/data/repositories/system_settings_repository_impl.dart';
import 'package:accounting_software/app/features/system_settings/domain/repositories/system_settings_repository.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/get_opening_readiness_use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/get_system_settings_use_case.dart';
import 'package:accounting_software/app/features/system_settings/domain/usecase/save_system_setting_use_case.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';

void initSystemSettingsDI() {
  sl.registerLazySingleton<DisplayPreferencesRepository>(
    () => DisplayPreferencesRemote(sl<IApiClient>()),
  );
  sl.registerFactory(
    () => DisplayPreferencesCubit(
      sl<DisplayPreferencesRepository>(),
      sl<AccessCubit>().state.selectedBranchId,
      () => sl<AccessCubit>().can(Permissions.settings.manage),
    ),
  );
  sl.registerLazySingleton<SystemSettingsRemoteDataSource>(
    () => SystemSettingsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<SystemSettingsRepository>(
    () => SystemSettingsRepositoryImpl(sl<SystemSettingsRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetSystemSettingsUseCase(sl<SystemSettingsRepository>()),
  );
  sl.registerLazySingleton(
    () => GetOpeningReadinessUseCase(sl<SystemSettingsRepository>()),
  );
  sl.registerLazySingleton(
    () => SaveSystemSettingUseCase(sl<SystemSettingsRepository>()),
  );
  sl.registerFactory(
    () => SystemSettingsCubit(
      changeCap: ChangeDiscountCap(DiscountCapsRemote(sl<IApiClient>()), (id) {
        final access = sl<AccessCubit>();
        return access.can(Permissions.pricing.manage) &&
            (id == null ||
                id == access.state.selectedBranchId &&
                    access.canOperateInSelectedBranch);
      }),
      getSettings: sl<GetSystemSettingsUseCase>(),
      getOpeningReadiness: sl<GetOpeningReadinessUseCase>(),
      saveSetting: sl<SaveSystemSettingUseCase>(),
      canRead: () => sl<AccessCubit>().state.isReady,
      canManage: () => sl<AccessCubit>().can(Permissions.settings.manage),
    ),
  );
}
