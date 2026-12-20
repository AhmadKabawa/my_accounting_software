import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_accounts_remote.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/data/financial_accounts_repository_impl.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/domain/financial_accounts_repository.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_access.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_accounts_cubit.dart';
import 'package:accounting_software/app/features/finance/financial_accounts/presentation/financial_account_stats_cubit.dart';

void initFinancialAccountsDI() {
  sl.registerLazySingleton(() => FinancialAccountsRemote(sl<IApiClient>()));
  sl.registerLazySingleton<FinancialAccountsRepository>(
    () => FinancialAccountsRepositoryImpl(sl<FinancialAccountsRemote>()),
  );
  sl.registerFactory(() => FinancialAccountStatsCubit(
    sl<FinancialAccountsRepository>(), FinancialAccountAccess(sl<AccessCubit>()),
  ));
  sl.registerFactory(() => FinancialAccountsCubit(
    sl<FinancialAccountsRepository>(), FinancialAccountAccess(sl<AccessCubit>()),
    sl<FlashMessages>(),
  ));
}

