import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashboxes_remote.dart';
import 'package:accounting_software/app/features/finance/cashboxes/data/cashboxes_repository_impl.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashbox_models.dart';
import 'package:accounting_software/app/features/finance/cashboxes/domain/cashboxes_repository.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_access.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_list_cubits.dart';
import 'package:accounting_software/app/features/finance/cashboxes/presentation/cashbox_stats_cubit.dart';

void initCashboxesDI() {
  sl.registerLazySingleton(() => CashboxesRemote(sl<IApiClient>()));
  sl.registerLazySingleton<CashboxesRepository>(
    () => CashboxesRepositoryImpl(sl<CashboxesRemote>()),
  );
  sl.registerFactory(() => CashboxesListCubit(
    sl<CashboxesRepository>(), CashboxAccess(sl<AccessCubit>()),
    sl<FlashMessages>(),
  ));
  sl.registerFactory(() => CashboxStatsCubit(
    sl<CashboxesRepository>(), CashboxAccess(sl<AccessCubit>()),
  ));
  sl.registerFactoryParam<CashboxCurrenciesCubit, Cashbox, void>(
    (row, _) => CashboxCurrenciesCubit(
      sl<CashboxesRepository>(), CashboxAccess(sl<AccessCubit>()),
      sl<FlashMessages>(), row,
    ),
  );
}

