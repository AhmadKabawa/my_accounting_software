import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_keys.dart';
import 'package:accounting_software/app/core/contracts/quick_create/quick_create_resolver.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/basic_sections_remote_data_source.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/data/basic_sections_repository_impl.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_loader.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/basic_sections_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/domain/get_basic_sections_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/basic_lookup_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/search_catalog_lookup_use_case.dart';

void registerBasicDi() {
  sl.registerLazySingleton<BasicSectionsRemoteDataSource>(
    () => BasicSectionsRemoteDataSourceImpl(sl<IApiClient>()),
  );
  sl.registerLazySingleton<BasicSectionsRepository>(
    () => BasicSectionsRepositoryImpl(sl<BasicSectionsRemoteDataSource>()),
  );
  sl.registerLazySingleton(
    () => GetBasicSectionsUseCase(sl<BasicSectionsRepository>()),
  );
  sl.registerFactoryParam<BasicLookupCubit, BasicLookupParams, void>(
    (params, _) => BasicLookupCubit(
      kind: params.kind,
      getLookup: sl<GetCatalogLookupUseCase>(),
      searchLookup: sl<SearchCatalogLookupUseCase>(),
      quickCreateContract: params.kind == CatalogLookupKind.brands
          ? sl<QuickCreateResolver>()
                .resolve(QuickCreateKeys.brand)
                .fold((_) => null, (contract) => contract)
          : params.kind == CatalogLookupKind.productTypes
          ? sl<QuickCreateResolver>()
                .resolve(QuickCreateKeys.productType)
                .fold((_) => null, (contract) => contract)
          : null,
    ),
  );
  sl.registerFactoryParam<BasicSectionsLoader, int, void>(
    (productId, _) => BasicSectionsLoader(
      productId: productId,
      getSections: sl<GetBasicSectionsUseCase>(),
    ),
  );
}
