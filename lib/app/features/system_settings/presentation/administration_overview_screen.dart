import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/print_template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_module_overview/app_module_overview_template.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';
import 'package:accounting_software/app/features/system_settings/presentation/routing/system_settings_routes.dart';
import 'package:accounting_software/app/features/print_templates/presentation/routing/print_templates_routes.dart';

class AdministrationOverviewScreen extends StatelessWidget {
  const AdministrationOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final canManageTemplates = context.watch<AccessCubit>().can(
      const Permission('print.templates.manage'),
    );

    return AppModuleOverviewTemplate(
      titleKey: NavKeys.administration,
      subtitle: const AppText(SystemSettingsKeys.overviewSubtitle),
      searchLabelKey: SystemSettingsKeys.overviewSearch,
      searchHintKey: SystemSettingsKeys.overviewSearchHint,
      noResultsKey: SystemSettingsKeys.overviewNoResults,
      sections: [
        AppModuleOverviewSection(
          titleKey: SystemSettingsKeys.overviewGroup,
          entries: [
            AppModuleOverviewEntry(
              icon: AppIcons.attributes,
              titleKey: SystemSettingsKeys.title,
              descriptionKey: SystemSettingsKeys.description,
              onOpen: () => context.go(SystemSettingsRoutes.settings.path),
            ),
          ],
        ),
        AppModuleOverviewSection(
          titleKey: SystemSettingsKeys.printingGroup,
          entries: [
            if (canManageTemplates)
              AppModuleOverviewEntry(
                icon: AppIcons.attributes,
                titleKey: PrintTemplateKeys.templates,
                descriptionKey: SystemSettingsKeys.printingTemplatesDescription,
                onOpen: () => context.go(PrintRoutes.templates.path),
              ),
            AppModuleOverviewEntry(
              icon: AppIcons.attributes,
              titleKey: PrintTemplateKeys.settings,
              descriptionKey: SystemSettingsKeys.printingSettingsDescription,
              onOpen: () => context.go(PrintRoutes.settings.path),
            ),
          ],
        ),
      ],
    );
  }
}
