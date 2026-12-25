import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_state.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/appearance_section.dart';
import 'package:accounting_software/app/features/system_settings/presentation/widgets/setting_card.dart';

class SystemSettingsScreen extends StatelessWidget {
  const SystemSettingsScreen({super.key, this.fxPreferences});
  final Widget? fxPreferences;

  @override
  Widget build(BuildContext context) => FormPageTemplate(
    titleKey: SystemSettingsKeys.title,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Stays usable while server settings load or fail.
        const AppearanceSection(),
        if (fxPreferences != null) ...[
          SizedBox(height: context.ui.spacing.lg),
          fxPreferences!,
        ],
        SizedBox(height: context.ui.spacing.lg),
        BlocBuilder<SystemSettingsCubit, SystemSettingsState>(
          builder: (context, state) => switch (state.status) {
            SystemSettingsStatus.initial || SystemSettingsStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            SystemSettingsStatus.failed => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(state.failure!.messageKey),
                AppButton(
                  SystemSettingsKeys.retry,
                  onPressed: context.read<SystemSettingsCubit>().load,
                ),
              ],
            ),
            SystemSettingsStatus.ready => _SettingsContent(state: state),
          },
        ),
      ],
    ),
  );
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({required this.state});

  final SystemSettingsState state;

  static const _groups = {
    SystemSettingsKeys.salesGroup: [
      SystemSettingKey.requireCostOnSale,
      SystemSettingKey.discountMaxPercent,
      SystemSettingKey.negativeStockPolicy,
    ],
    SystemSettingsKeys.accountingGroup: [
      SystemSettingKey.costMethod,
      SystemSettingKey.timezone,
    ],
  };

  @override
  Widget build(BuildContext context) {
    final spacing = context.ui.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!context.read<SystemSettingsCubit>().canManage())
          const AppBadge(label: SystemSettingsKeys.readOnly),
        const AppText(SystemSettingsKeys.description),
        if (state.actionFailure != null)
          InlineBanner(
            messageKey: state.actionFailure!.messageKey,
            variant: InlineBannerVariant.error,
          ),
        for (final group in _groups.entries) ...[
          SizedBox(height: spacing.md),
          AppText(group.key, type: AppTextType.titleMedium),
          for (final key in group.value) ...[
            SizedBox(height: spacing.sm),
            SettingCard(
              key: ValueKey(key),
              settingKey: key,
              rows: state.settings
                  .where((row) => row.settingKey == key.code)
                  .toList(growable: false),
            ),
          ],
        ],
        if (state.settings.isEmpty)
          const AppText(SystemSettingsKeys.noSettings),
      ],
    );
  }
}
