import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_models.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/domain/finance_master_repository.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/data/finance_master_remote.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/data/finance_master_repository_impl.dart';
import 'package:accounting_software/app/features/finance/categories_reasons/presentation/finance_master_cubit.dart';

void initFinanceMasterDI() {
  sl.registerLazySingleton(() => FinanceMasterRemote(sl<IApiClient>()));
  sl.registerLazySingleton<FinanceMasterRepository>(
    () => FinanceMasterRepositoryImpl(sl<FinanceMasterRemote>()),
  );
  sl.registerFactoryParam<
    FinanceMasterCubit,
    ({FinanceMasterKind kind, String search}),
    void
  >(
    (params, _) => FinanceMasterCubit(
      sl<FinanceMasterRepository>(),
      sl<AccessCubit>(),
      sl<FlashMessages>(),
      initialKind: params.kind,
      initialSearch: params.search,
    ),
  );
}
