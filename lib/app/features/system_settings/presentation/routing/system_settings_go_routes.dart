import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/display_preferences_cubit.dart';
import '../widgets/display_preferences_section.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/pages/system_settings_screen.dart';
import 'package:accounting_software/app/features/system_settings/presentation/administration_overview_screen.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';

List<RouteBase> buildSystemSettingsGoRoutes({
  required AccessCubit accessCubit,
}) => [
  GoRoute(
    path: SystemSettingsRoutes.overview.path,
    name: SystemSettingsRoutes.overview.name,
    builder: (_, _) => const AdministrationOverviewScreen(),
  ),
  GoRoute(
    path: SystemSettingsRoutes.settings.path,
    name: SystemSettingsRoutes.settings.name,
    pageBuilder: (context, state) => NoTransitionPage(
      child: BlocBuilder<AccessCubit, AccessState>(
        bloc: accessCubit,
        builder: (context, access) {
          if (!access.isReady) {
            return FormPageTemplate(
              titleKey: SystemSettingsKeys.title,
              state: access.status == AccessStatus.failure
                  ? AppPageState.content : AppPageState.loading,
              child: Column(children: [
                const AppText(ErrorKeys.permission),
                AppButton(SystemSettingsKeys.retry, onPressed: accessCubit.retry),
              ]),
            );
          }
          return BlocProvider(
            create: (_) => sl<SystemSettingsCubit>()..load(),
            child: BlocProvider(
              create: (_) => sl<DisplayPreferencesCubit>()..load(),
              child: const SystemSettingsScreen(fxPreferences: DisplayPreferencesSection()),
            ),
          );
        },
      ),
    ),
  ),
];
