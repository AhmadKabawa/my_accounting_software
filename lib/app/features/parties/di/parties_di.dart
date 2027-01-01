import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_payment_repository.dart';
import 'package:accounting_software/app/features/parties/owners/data/owner_payment_repository_impl.dart';
import 'package:accounting_software/app/features/parties/owners/domain/owner_repository.dart';
import 'package:accounting_software/app/features/parties/owners/data/owner_repository_impl.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/parties/data/parties_remote.dart';
import 'package:accounting_software/app/features/parties/data/parties_repository_impl.dart';
import 'package:accounting_software/app/features/parties/domain/parties_repository.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/parties/domain/party_models.dart';
import 'package:accounting_software/app/features/parties/presentation/party_access.dart';
import 'package:accounting_software/app/features/parties/presentation/party_list_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_detail_cubit.dart';
import 'package:accounting_software/app/features/parties/presentation/party_lookup_cubit.dart';

PartyAccess partiesAccess() {
  final access = sl<AccessCubit>();
  return PartyAccess(
    ready: () => access.state.isReady, can: access.can,
    scopeKey: () => access.state,
  );
}

void initPartiesDI() {
  sl.registerLazySingleton<OwnerRepository>(() => OwnerRepositoryImpl(sl<IApiClient>()));
  sl.registerLazySingleton<OwnerPaymentRepository>(() => OwnerPaymentRepositoryImpl(sl<IApiClient>(), sl<OwnerRepository>(), writes: sl<PendingWrites>()));
  sl.registerLazySingleton(() => PartiesRemote(sl<IApiClient>()));
  sl.registerLazySingleton<PartiesRepository>(
    () => PartiesRepositoryImpl(sl<PartiesRemote>()),
  );
  sl.registerFactoryParam<PartyListCubit, PartyKind, void>(
    (kind, _) => PartyListCubit(
      sl<PartiesRepository>(), partiesAccess(), kind, sl<FlashMessages>(),
    ),
  );
  sl.registerFactoryParam<PartyDetailCubit, PartyKind, int?>(
    (kind, id) => PartyDetailCubit(
      sl<PartiesRepository>(), partiesAccess(), kind, roleId: id,
    ),
  );
  sl.registerFactoryParam<PartyLookupCubit, PartyLookupArgs, void>(
    (args, _) => PartyLookupCubit(
      sl<PartiesRepository>(), partiesAccess(), args,
    ),
  );
}
