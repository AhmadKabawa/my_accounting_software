import 'package:accounting_software/app/core/storage/pending_write.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_repository.dart';
import 'package:accounting_software/app/features/finance/transfers/data/transfer_repository_impl.dart';

void initTransfersDI() =>
    sl.registerLazySingleton<TransferRepository>(() => TransferRepositoryImpl(sl<IApiClient>(), writes: sl<PendingWrites>()));
