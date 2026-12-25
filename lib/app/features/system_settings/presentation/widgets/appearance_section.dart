import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_cubit.dart';
import 'package:accounting_software/app/core/localization/cubit/locale_state.dart';
import 'package:accounting_software/app/core/localization/translations/app_language.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/theme/cubit/theme_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';

/// Theme and language of this device; no server permission involved.
class AppearanceSection extends StatelessWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeCubit>();
    final locale = context.watch<LocaleCubit>();
    final spacing = context.ui.spacing;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppText(
            SystemSettingsKeys.appearanceGroup,
            type: AppTextType.titleMedium,
          ),
          const AppText(SystemSettingsKeys.deviceHint),
          SizedBox(height: spacing.md),
          const AppText(SystemSettingsKeys.theme, type: AppTextType.titleSmall),
          SizedBox(height: spacing.xs),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: AppText(SystemSettingsKeys.themeSystem),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: AppText(SystemSettingsKeys.themeLight),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: AppText(SystemSettingsKeys.themeDark),
              ),
            ],
            selected: {theme.state.themeMode},
            onSelectionChanged: (value) => theme.changeTheme(value.single),
          ),
          SizedBox(height: spacing.md),
          const AppText(
            SystemSettingsKeys.language,
            type: AppTextType.titleSmall,
          ),
          SizedBox(height: spacing.xs),
          SegmentedButton<AppLanguage>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: AppLanguage.ar,
                label: AppText(SystemSettingsKeys.languageArabic),
              ),
              ButtonSegment(
                value: AppLanguage.en,
                label: AppText(SystemSettingsKeys.languageEnglish),
              ),
            ],
            selected: {locale.currentLanguage},
            onSelectionChanged: (value) => locale.changeLanguage(value.single),
          ),
        ],
      ),
    );
  }
}
