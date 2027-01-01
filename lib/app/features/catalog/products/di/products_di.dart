import 'package:accounting_software/app/features/catalog/shared/data/manual_prices_remote.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_line_document_adapter.dart';
import 'package:accounting_software/app/core/foundation/product_line/product_cost_line_adapter.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/line/product_line_document_adapter_impl.dart';
import 'product_read_modules_di.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_activity_remote.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_activity_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_rollup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_rollup_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_quantity_module.dart';
import 'product_preview_module_di.dart';
import 'package:accounting_software/app/features/catalog/shared/data/allowed_price_lists_remote.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/allowed_price_list.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_price_module.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/foundation/costs/accounting_cost_operations.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_context_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/shared/data/product_variant_facts_remote.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_variant_facts_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/domain/product_context_repository.dart';
import 'package:accounting_software/app/features/catalog/shared/presentation/tasks/product_module.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/data/product_print_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/print/domain/product_print_loader.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_market_cost_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/product_pricing_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_pricing_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/product_market_cost_repository.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/catalog_lookup_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/product_definition_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/data/datasources/products_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/catalog_lookup_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/product_definition_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/repositories/products_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/data/services/product_storage_cleanup_impl.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/product_list_query.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/catalog_lookup_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/product_definition_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/repositories/products_repository.dart';
import 'package:accounting_software/app/features/catalog/products/domain/services/product_storage_cleanup.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_products_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/save_product_definition_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/suggest_product_model_code_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/products_list_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_entity_picker_factory.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_catalog_stats_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/cubit/product_filter_lookups_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/product_pricing_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/actions/product_pricing_sales_units_labels_task_factory.dart';
// [track-a:begin]
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_remote_data_source_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/data/pricing_rules_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/domain/pricing_rules_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/pricing/presentation/cubit/pricing_rules_cubit.dart';
// [track-a:end]
import 'package:accounting_software/app/features/catalog/products/details/shell/di/shell_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/preview/di/preview_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/wizard/di/wizard_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/di/basic_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/di/colors_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/di/sizes_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/di/variants_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/di/barcodes_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/di/descriptive_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/attributes/di/attributes_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/images/di/images_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/publish/di/publish_di.dart';
import 'package:accounting_software/app/features/catalog/products/details/pickers/di/pickers_di.dart';
import 'package:accounting_software/app/features/catalog/products/di/product_details_blocks_di.dart';

void initProductsDI() {
  sl.registerLazySingleton<AllowedPriceListsRepository>(
    () => AllowedPriceListsRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductVariantFactsRepository>(
    () => ProductVariantFactsRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductLineDocumentAdapter>(
    () => const ProductLineDocumentAdapterImpl(),
  );
  sl.registerLazySingleton<ProductCostLineAdapter>(
    () => const ProductLineDocumentAdapterImpl(),
  );
  sl.registerLazySingleton<ProductActivityRepository>(
    () => ProductActivityRemote(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductRollupRepository>(
    () => ProductRollupRepositoryImpl(
      sl<IApiClient>(),
      session: () {
        final state = sl<AccessCubit>().state;
        return state.isReady ? state.snapshot : null;
      },
    ),
  );
  sl.registerLazySingleton<ProductModuleRegistry>(() {
    final registry = ProductModuleRegistry();
    registerProductPreviewModuleDI(registry);
    registerProductPriceModule(
      registry,
      prices: ManualPricesRemote(sl<IApiClient>()),
      access: sl<AccessCubit>(),
      pricing: sl<ProductPricingRepository>(),
      lists: sl<AllowedPriceListsRepository>(),
      facts: sl<ProductVariantFactsRepository>(),
      branch: () => sl<AccessCubit>().state.selectedBranchId,
    );
    registerProductQuantityModule(registry);
    registerProductReadModulesDI(registry);
    return registry;
  });
  sl.registerLazySingleton<ProductContextRepository>(
    () {
      final access = sl<AccessCubit>();
      return ProductContextRepositoryImpl(
        sl<IApiClient>(),
        session: () => access.state.isReady ? access.state.snapshot : null,
        sessionChanges: access.stream,
        rollupFallback: sl<ProductRollupRepository>(),
      );
    },
    dispose: (repository) =>
        (repository as ProductContextRepositoryImpl).dispose(),
  );
  sl.registerLazySingleton<ProductPrintRemoteDataSource>(
    () => ProductPrintRemoteDataSourceImpl(sl<IApiClient>(), useFx: true),
  );
  sl.registerLazySingleton<ProductPrintRepository>(
    () => ProductPrintRepositoryImpl(sl<ProductPrintRemoteDataSource>()),
  );
  sl.registerFactory<ProductPrintLoader>(
    () => ProductPrintLoader(
      usesServerPreferences: true,
      repository: sl<ProductPrintRepository>(),
      access: sl<AccessCubit>(),
    ),
  );

  // [track-a:begin]
  sl.registerLazySingleton<PricingRulesRemoteDataSource>(
    () => PricingRulesRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<PricingRulesRepository>(
    () => PricingRulesRepositoryImpl(sl<PricingRulesRemoteDataSource>()),
  );
  sl.registerFactory<PricingRulesCubit>(
    () => PricingRulesCubit(sl<PricingRulesRepository>()),
  );
  // [track-a:end]

  sl.registerLazySingleton<ProductPricingRemoteDataSourceImpl>(
    () => ProductPricingRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductPricingRemoteDataSource>(
    () => sl<ProductPricingRemoteDataSourceImpl>(),
  );
  sl.registerLazySingleton<ProductPricingRepositoryImpl>(
    () => ProductPricingRepositoryImpl(
      sl<ProductPricingRemoteDataSource>(),
      marketCostRemote: sl.isRegistered<ProductMarketCostRemoteDataSource>()
          ? sl<ProductMarketCostRemoteDataSource>()
          : null,
    ),
  );
  sl.registerLazySingleton<ProductPricingRepository>(
    () => sl<ProductPricingRepositoryImpl>(),
  );
  sl.registerLazySingleton<ProductMarketCostRepository>(
    () => sl<ProductPricingRepositoryImpl>(),
  );
  sl.registerLazySingleton<ProductDetailsSalesUnitsLabelsTaskFactory>(
    ProductPricingSalesUnitsLabelsTaskFactory.new,
  );
  sl.registerLazySingleton<ProductDetailsEntityPickerFactory>(
    ProductDetailsEntityPickerFactoryImpl.new,
  );
  sl.registerLazySingleton<ProductBlockRegistry>(ProductBlockRegistry.new);
  sl.registerFactoryParam<ProductPricingCubit, int, void>(
    (productId, _) => ProductPricingCubit(
      productId: productId,
      productPricing: sl<ProductPricingRepository>(),
      marketCostPricing:
          AppConfig.marketCost &&
              sl<AccessCubit>().can(const Permission('costs.view'))
          ? sl<ProductMarketCostRepository>()
          : null,
      costs: sl.isRegistered<AccountingCostOperations>()
          ? sl<AccountingCostOperations>()
          : null,
    ),
  );
  sl.registerLazySingleton<ProductStorageCleanup>(
    () => ProductStorageCleanupImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CatalogLookupRemoteDataSource>(
    () => CatalogLookupRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<CatalogLookupRepository>(
    () => CatalogLookupRepositoryImpl(sl<CatalogLookupRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetCatalogLookupUseCase(sl<CatalogLookupRepository>()),
  );
  sl.registerLazySingleton(
    () => SearchCatalogLookupUseCase(sl<CatalogLookupRepository>()),
  );
  sl.registerLazySingleton<ProductsRemoteDataSource>(
    () => ProductsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductsRepository>(
    () => ProductsRepositoryImpl(sl<ProductsRemoteDataSource>()),
  );
  sl.registerLazySingleton(() => GetProductsUseCase(sl<ProductsRepository>()));
  sl.registerLazySingleton<ProductDefinitionRemoteDataSource>(
    () => ProductDefinitionRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<ProductDefinitionRepository>(
    () => ProductDefinitionRepositoryImpl(
      sl<ProductDefinitionRemoteDataSource>(),
      onSaved: (id) => sl<ProductContextRepository>().invalidate(id),
    ),
  );
  sl.registerLazySingleton(
    () => SaveProductDefinitionUseCase(sl<ProductDefinitionRepository>()),
  );
  sl.registerLazySingleton(
    () => SuggestProductModelCodeUseCase(sl<ProductDefinitionRepository>()),
  );
  sl.registerFactory(
    () => ProductFilterLookupsCubit(
      getLookup: sl<GetCatalogLookupUseCase>(),
      searchLookup: sl<SearchCatalogLookupUseCase>(),
    ),
  );
  sl.registerFactory(
    () => ProductCatalogStatsCubit(getProducts: sl<GetProductsUseCase>()),
  );

  sl.registerFactoryParam<ProductsListCubit, ProductListQuery, void>(
    (query, _) => ProductsListCubit(
      getProducts: sl<GetProductsUseCase>(),
      flashMessages: sl(),
      initialQuery: query,
      loadRollups: (ids) {
        final access = sl<AccessCubit>();
        return sl<ProductRollupRepository>().get(ids, {
          if (access.canAny([
            const Permission('sales.view'),
            const Permission('pricing.manage'),
          ]))
            ProductRollupMeasure.price,
          if (access.can(const Permission('inventory.view')))
            ProductRollupMeasure.quantity,
        }, branchId: access.state.selectedBranchId);
      },
    ),
  );

  registerShellDi();
  registerPreviewDi();
  registerWizardDi();
  registerBasicDi();
  registerColorsDi();
  registerSizesDi();
  registerVariantsDi();
  registerBarcodesDi();
  registerDescriptiveDi();
  registerAttributesDi();
  registerImagesDi();
  registerPublishDi();
  registerPickersDi();
  registerProductDetailBlocks();
}
