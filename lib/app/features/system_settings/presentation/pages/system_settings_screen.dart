import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_state.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';

class SystemSettingsScreen extends StatelessWidget {
  const SystemSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => FormPageTemplate(
    titleKey: SystemSettingsKeys.title,
    child: BlocBuilder<SystemSettingsCubit, SystemSettingsState>(
      builder: (context, state) => switch (state.status) {
        SystemSettingsStatus.initial || SystemSettingsStatus.loading =>
          const Center(child: CircularProgressIndicator()),
        SystemSettingsStatus.failed => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(state.failure!.messageKey),
            AppButton(
              SystemSettingsKeys.save,
              onPressed: context.read<SystemSettingsCubit>().load,
            ),
          ],
        ),
        SystemSettingsStatus.ready => _SettingsContent(state: state),
      },
    ),
  );
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({required this.state});

  final SystemSettingsState state;

  @override
  Widget build(BuildContext context) {
    final spacing = context.ui.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppText(SystemSettingsKeys.description),
        SizedBox(height: spacing.md),
        for (final key in SystemSettingKey.values)
          _SettingCard(
            key: ValueKey(key),
            settingKey: key,
            rows: state.settings
                .where((row) => row.settingKey == key.code)
                .toList(growable: false),
          ),
        if (state.settings.isEmpty)
          const AppText(SystemSettingsKeys.noSettings),
      ],
    );
  }
}

class _SettingCard extends StatelessWidget {
  const _SettingCard({
    super.key,
    required this.settingKey,
    required this.rows,
  });

  final SystemSettingKey settingKey;
  final List<SystemSetting> rows;

  @override
  Widget build(BuildContext context) {
    final label = switch (settingKey) {
      SystemSettingKey.negativeStockPolicy =>
        SystemSettingsKeys.negativeStockPolicy,
      SystemSettingKey.costMethod => SystemSettingsKeys.costMethod,
      SystemSettingKey.requireCostOnSale =>
        SystemSettingsKeys.requireCostOnSale,
      SystemSettingKey.discountMaxPercent =>
        SystemSettingsKeys.discountMaxPercent,
      SystemSettingKey.timezone => SystemSettingsKeys.timezone,
    };
    final effect = switch (settingKey) {
      SystemSettingKey.negativeStockPolicy =>
        SystemSettingsKeys.negativeStockPolicyEffect,
      SystemSettingKey.costMethod => SystemSettingsKeys.costMethodEffect,
      SystemSettingKey.requireCostOnSale =>
        SystemSettingsKeys.requireCostOnSaleEffect,
      SystemSettingKey.discountMaxPercent =>
        SystemSettingsKeys.discountMaxPercentEffect,
      SystemSettingKey.timezone => SystemSettingsKeys.timezoneEffect,
    };
    final displayedRows = rows.isEmpty
        ? <SystemSetting?>[null]
        : rows.cast<SystemSetting?>();
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(label),
            SizedBox(height: context.ui.spacing.xs),
            AppText.raw(settingKey.code),
            SizedBox(height: context.ui.spacing.sm),
            AppText(effect),
            SizedBox(height: context.ui.spacing.md),
            for (final row in displayedRows)
              _SettingValueRow(
                settingKey: settingKey,
                row: row,
                value: row?.value ?? settingKey.documentedValue,
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingValueRow extends StatelessWidget {
  const _SettingValueRow({
    required this.settingKey,
    required this.row,
    required this.value,
  });

  final SystemSettingKey settingKey;
  final SystemSetting? row;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scope = row?.scope;
    final scopeLabel = switch (scope) {
      SystemSettingScope.global => SystemSettingsKeys.globalScope,
      SystemSettingScope.branch => SystemSettingsKeys.branchScope,
      SystemSettingScope.user => SystemSettingsKeys.userScope,
      null => SystemSettingsKeys.globalScope,
    };
    final canDisable = settingKey == SystemSettingKey.requireCostOnSale &&
        value == 'Y' &&
        row != null;
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        children: [
          AppText(scopeLabel),
          AppText.raw(value),
          if (settingKey == SystemSettingKey.requireCostOnSale && value == 'N')
            AppButton(
              SystemSettingsKeys.save,
              onPressed: null,
            ),
          if (canDisable)
            AppButton(
              SystemSettingsKeys.save,
              onPressed: () => _confirmDisable(context, row!),
            ),
          if (settingKey == SystemSettingKey.requireCostOnSale && value != 'Y')
            const AppText(SystemSettingsKeys.readinessUnverified),
        ],
      ),
    );
  }

  Future<void> _confirmDisable(
    BuildContext context,
    SystemSetting row,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      titleKey: SystemSettingsKeys.sensitiveChangeTitle,
      messageKey: SystemSettingsKeys.sensitiveChangeMessage,
      severity: ConfirmDialogSeverity.warning,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<SystemSettingsCubit>().save(
      SystemSettingDraft(
        scope: row.scope,
        branchId: row.branchId,
        userId: row.userId,
        settingKey: settingKey,
        value: 'N',
      ),
    );
  }
}
