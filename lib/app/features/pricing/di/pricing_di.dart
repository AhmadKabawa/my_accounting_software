import '../price_lists/domain/assignments.dart';
import '../price_lists/data/assignments_remote.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/contracts/pricing/pricing_rule_target_actions.dart';
import 'package:accounting_software/app/core/presentation/navigation/product_price_rule_editor.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/product_price_rule_editor_impl.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_remote_data_source.dart';
import '../price_alerts/data/price_alerts_repository_impl.dart';
import '../price_alerts/domain/price_alerts_repository.dart';
import 'package:accounting_software/app/features/pricing/shared/data/pricing_repository_impl.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_list_cubit.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_list_cubit.dart';

void initPricingDI() {
  sl.registerLazySingleton<AssignmentRepository>(
    () => AssignmentsRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<PriceAlertsRepository>(
    () => PriceAlertsRepositoryImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductPriceRuleEditor>(
    ProductPriceRuleEditorImpl.new,
  );
  sl.registerLazySingleton<PricingRemoteDataSource>(
    () => PricingRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<PricingRepository>(
    () => PricingRepositoryImpl(sl<PricingRemoteDataSource>()),
  );
  sl.registerLazySingleton<PricingRuleTargetActions>(
    () => sl<PricingRepository>(),
  );
  sl.registerFactory(
    () => PriceListListCubit(
      repository: sl<PricingRepository>(),
      flashMessages: sl(),
    ),
  );
  sl.registerFactory(() => PriceListFormCubit(sl<PricingRepository>()));
  sl.registerFactory(
    () => PriceRuleListCubit(
      repository: sl<PricingRepository>(),
      flashMessages: sl(),
    ),
  );
}
