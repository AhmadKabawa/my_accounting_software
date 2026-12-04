import 'package:accounting_software/app/core/access/di/access_di.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/features/catalog/products/domain/use_cases/get_catalog_lookup_use_case.dart';
import 'package:accounting_software/app/quick_create/app_quick_create_launcher.dart';
import 'package:accounting_software/app/routing/app_go_router.dart';
import 'package:accounting_software/app/core/platform/image_picker/file_picker_image_picker.dart';
import 'package:accounting_software/app/core/platform/image_picker/image_picker_port.dart';
import 'package:accounting_software/app/features/auth/data/auth_endpoints.dart';
import 'package:accounting_software/app/features/auth/di/auth_di.dart';
import 'package:accounting_software/app/features/catalog/di/catalog_di.dart';
import 'package:accounting_software/app/features/auth/presentation/cubit/session/session_cubit.dart';
import 'package:accounting_software/app/features/on_boarding/di/on_boarding_di.dart';
import 'package:accounting_software/app/features/splash/di/splash_di.dart';

/// Composition root: infrastructure first, then core access and features.
Future<void> initServiceLocator() async {
  await initCoreDI(refreshEndpoint: AuthEndpoints.token);
  initAccessDI();
  await initAuthStorage();
  initAuthDI();
  sl.registerLazySingleton<ImagePickerPort>(
    () => const FilePickerImagePicker(),
  );
  initCatalogDI();
  sl.registerLazySingleton<QuickCreateLauncher>(
    () => AppQuickCreateLauncher(
      contextProvider: () =>
          AppRouter.router.routerDelegate.navigatorKey.currentContext,
      getLookup: sl<GetCatalogLookupUseCase>(),
    ),
  );
  initOnBoardingDI();
  initSplashDI(checkSession: sl<SessionCubit>().checkAuthentication);
}
