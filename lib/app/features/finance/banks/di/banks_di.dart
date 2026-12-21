import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/banks/domain/bank_models.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_access.dart';
import 'package:accounting_software/app/features/finance/banks/presentation/bank_list_cubits.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/banks/data/banks_remote.dart';
import 'package:accounting_software/app/features/finance/banks/data/banks_repository_impl.dart';
import 'package:accounting_software/app/features/finance/banks/domain/banks_repository.dart';

void initBanksDI() {
  sl.registerLazySingleton(() => BanksRemote(sl<IApiClient>()));
  sl.registerLazySingleton<BanksRepository>(
    () => BanksRepositoryImpl(sl<BanksRemote>()),
  );
  sl.registerFactory(() => BanksListCubit(
    sl<BanksRepository>(), BankAccess(sl<AccessCubit>()), sl<FlashMessages>(),
  ));
  sl.registerFactoryParam<BankAccountsCubit, Bank, void>(
    (bank, _) => BankAccountsCubit(
      sl<BanksRepository>(), BankAccess(sl<AccessCubit>()),
      sl<FlashMessages>(), bank,
    ),
  );
}
