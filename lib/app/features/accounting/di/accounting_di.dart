import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import '../data/accounting_remote.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import '../data/ledger_remote.dart';
import '../data/ledger_repository_impl.dart';
import '../domain/ledger_query.dart';
import '../domain/ledger_repository.dart';
import '../presentation/ledger/ledger_access.dart';
import '../presentation/ledger/ledger_detail_cubit.dart';
import '../presentation/ledger/ledger_list_cubit.dart';
import '../data/accounting_repository_impl.dart';
import '../domain/accounting_repository.dart';
import '../presentation/accounting_cubit.dart';

JournalListCubit createJournalListCubit(LedgerQuery query) {
  final repository = sl<LedgerRepository>();
  return JournalListCubit(repository, sl<AccessCubit>(), LedgerAccess.journalRead, repository.journals, query, sl<FlashMessages>());
}
PeriodListCubit createPeriodListCubit(LedgerQuery query) {
  final repository = sl<LedgerRepository>();
  return PeriodListCubit(repository, sl<AccessCubit>(), LedgerAccess.periodRead, repository.periods, query, sl<FlashMessages>());
}
JournalDetailCubit createJournalDetailCubit(int id) => JournalDetailCubit(sl<LedgerRepository>(), sl<AccessCubit>(), id);

void initAccountingDI() {
  sl.registerLazySingleton(() => LedgerRemote(sl<IApiClient>()));
  sl.registerLazySingleton<LedgerRepository>(
    () => LedgerRepositoryImpl(sl<LedgerRemote>(), sl<AccountingRemote>()),
  );
  sl.registerLazySingleton(() => AccountingRemote(sl<IApiClient>()));
  sl.registerLazySingleton<AccountingRepository>(
    () => AccountingRepositoryImpl(sl<AccountingRemote>()),
  );
  sl.registerFactory(
    () => AccountingCubit(sl<AccountingRepository>(), sl<AccessCubit>()),
  );
}
