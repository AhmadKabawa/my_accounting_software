import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_cubit.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_state.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/app_theme.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/cubit/theme_cubit.dart';
import 'package:accounting_software/app/routing/app_go_router.dart';
import 'package:accounting_software/app/core/storage/secure/token_manager.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => sl<ThemeCubit>()..loadSavedTheme()),
        // اللغة محمّلة مسبقاً في main()
        BlocProvider(create: (context) => sl<LocaleCubit>()),
        // singleton مشترك مع الـ router: لا يُغلق عند إزالة الـ provider
        BlocProvider.value(value: sl<AccessCubit>()),
      ],
      child: BlocListener<LocaleCubit, LocaleState>(
        listenWhen: (prev, curr) => prev != curr,
        listener: (context, locale) {
          context.setLocale(locale.locale);
        },
        child: BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, themeState) {
            return ValueListenableBuilder(
              valueListenable: AppRouter.portalLock.restricted,
              builder: (_, restricted, _) => MaterialApp.router(
              key: ObjectKey(restricted ?? AppRouter.router),
              debugShowCheckedModeBanner: false,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              routerConfig: restricted ?? AppRouter.router,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: themeState.themeMode,

              builder: (context, child) => Scaffold(
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.startFloat,
                // Debug-only controls: they clear the session and must never
                // reach release builds.
                floatingActionButton: !kDebugMode || restricted != null
                    ? null
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FloatingActionButton.small(
                            backgroundColor: Colors.red,
                            onPressed: () {
                              sl<TokenManager>().clearTokens();
                            },
                            child: const Text("storage"),
                          ),
                          FloatingActionButton.small(
                            onPressed: () {
                              context.read<LocaleCubit>().toggleLanguage();
                            },
                            child: const Text("Language"),
                          ),
                          FloatingActionButton.small(
                            onPressed: () {
                              context.read<ThemeCubit>().toggleTheme();
                            },
                            child: const Text("theme"),
                          ),
                        ],
                      ),
                body: child,
              ),
              ),
            );
          },
        ),
      ),
    );
  }
}
