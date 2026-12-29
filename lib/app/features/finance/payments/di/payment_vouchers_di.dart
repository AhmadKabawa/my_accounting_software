import 'package:accounting_software/app/features/finance/payments/data/payment_lookups_impl.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_lookups.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/storage/shared_preferences/prefs_storage_service.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source.dart';
import 'package:accounting_software/app/features/finance/payments/data/datasources/payment_vouchers_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/finance/payments/data/repositories/payment_vouchers_repository_impl.dart';
import 'package:accounting_software/app/features/finance/payments/domain/payment_vouchers_repository.dart';
import 'package:accounting_software/app/features/finance/payments/presentation/cubit/payment_vouchers_list_cubit.dart';

void initPaymentVouchersDI() {
  sl.registerFactory<PaymentLookups>(
    () => PaymentLookupsImpl(
      sl(),
      preferences: sl.isRegistered<PrefsStorageService>()
          ? sl<PrefsStorageService>()
          : null,
    ),
  );
  sl.registerLazySingleton<PaymentVouchersRemoteDataSource>(
    () => PaymentVouchersRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<PaymentVouchersRepository>(
    () => PaymentVouchersRepositoryImpl(sl<PaymentVouchersRemoteDataSource>()),
  );
  sl.registerFactory(
    () => PaymentVouchersListCubit(
      repository: sl<PaymentVouchersRepository>(),
      flashMessages: sl(),
      createLookups: () => sl<PaymentLookups>(),
    ),
  );
}
