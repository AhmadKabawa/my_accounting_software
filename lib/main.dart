import 'package:accounting_software/app/features/sales_portal/presentation/routing/portal_lock.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/app_di.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app.dart';
import 'package:accounting_software/app/core/foundation/config/app_config.dart';
import 'package:accounting_software/app/core/presentation/state_management/app_bloc_observer.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_cubit.dart';
import 'package:accounting_software/app/core/localization/translations/asset_loader.dart';
import 'package:accounting_software/app/localization/key_registry.dart';
import 'package:accounting_software/app/core/storage/hive/hive_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  AppConfig.ensureConfigured();
  await HiveManager.init();
  Bloc.observer = AppBlocObserver();
  // await SupabaseService.initialize();

  // di
  await initServiceLocator();
  await PortalLock.recover();

  // اللغة: AppSettingsManager هو المصدر الوحيد. نحمّلها قبل runApp حتى تبدأ
  // الواجهة باللغة المحفوظة مباشرة (بدون وميض).
  final localeCubit = sl<LocaleCubit>();
  await localeCubit.loadSavedLanguage();

  runApp(
    EasyLocalization(
      saveLocale: false, // الحفظ يتم عبر AppSettingsManager فقط
      startLocale: localeCubit.state.locale,
      path: 'assets/translations', // مكان ملفات الترجمة
      supportedLocales: LocaleCubit.supportedLocales,
      fallbackLocale: LocaleCubit.fallbackLocale,
      assetLoader: MyDartLoader(allKeys),
      child: const MyApp(),
    ),
  );
}
