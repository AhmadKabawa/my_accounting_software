import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/features/org/data/org_remote.dart';
import 'package:accounting_software/app/features/org/data/org_repository_impl.dart';
import 'package:accounting_software/app/features/org/domain/org_repository.dart';
import 'package:accounting_software/app/features/org/presentation/org_cubit.dart';
void initOrgDI(){sl.registerLazySingleton(()=>OrgRemote(sl<IApiClient>()));sl.registerLazySingleton<OrgRepository>(()=>OrgRepositoryImpl(sl<OrgRemote>()));sl.registerFactory(()=>OrgCubit(repository:sl<OrgRepository>(),includeCentral:false));}
