import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting.dart';
import 'package:accounting_software/app/features/system_settings/domain/entity/system_setting_draft.dart';
import 'package:accounting_software/app/features/system_settings/presentation/cubit/system_settings_cubit.dart';
import 'package:accounting_software/app/features/system_settings/presentation/localization/system_settings_keys.dart';

class SettingCard extends StatelessWidget {
  const SettingCard({super.key, required this.settingKey, required this.rows});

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

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(label, type: AppTextType.titleSmall),
          SizedBox(height: context.ui.spacing.xs),
          AppText(effect),
          SizedBox(height: context.ui.spacing.sm),
          if (rows.isEmpty) const AppText(SystemSettingsKeys.noOverrides),
          for (final row in rows)
            _SettingValueRow(settingKey: settingKey, row: row),
        ],
      ),
    );
  }
}

class _SettingValueRow extends StatelessWidget {
  const _SettingValueRow({required this.settingKey, required this.row});

  final SystemSettingKey settingKey;
  final SystemSetting row;

  @override
  Widget build(BuildContext context) {
    final value = row.value;
    final scopeLabel = switch (row.scope) {
      SystemSettingScope.global => SystemSettingsKeys.globalScope,
      SystemSettingScope.branch => SystemSettingsKeys.branchScope,
      SystemSettingScope.user => SystemSettingsKeys.userScope,
    };
    final cubit = context.read<SystemSettingsCubit>();
    final canDisable =
        cubit.canManage() &&
        settingKey == SystemSettingKey.requireCostOnSale &&
        value == 'Y';
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: context.ui.spacing.sm,
        runSpacing: context.ui.spacing.xs,
        children: [
          AppBadge(label: scopeLabel),
          if (row.branchId != null) AppText.raw('#${row.branchId}'),
          if (row.userId != null) AppText.raw(row.userId!.split('-').first),
          _value(value),
          if (canDisable)
            AppButton(
              SystemSettingsKeys.disableRequirement,
              onPressed: cubit.state.saving
                  ? null
                  : () => _confirmDisable(context, row),
            ),
          if (settingKey == SystemSettingKey.requireCostOnSale && value != 'Y')
            const AppText(SystemSettingsKeys.readinessUnverified),
          if (settingKey == SystemSettingKey.costMethod ||
              settingKey == SystemSettingKey.timezone)
            const AppText(SystemSettingsKeys.valuesUnverified),
        ],
      ),
    );
  }

  /// Known codes read as words; anything else is shown as stored.
  Widget _value(String value) {
    final key = switch ((settingKey, value)) {
      (SystemSettingKey.negativeStockPolicy, 'BLOCK') =>
        SystemSettingsKeys.valueBlock,
      (SystemSettingKey.costMethod, 'LAST') => SystemSettingsKeys.valueLastCost,
      (SystemSettingKey.requireCostOnSale, 'Y') => SystemSettingsKeys.valueOn,
      (SystemSettingKey.requireCostOnSale, 'N') => SystemSettingsKeys.valueOff,
      _ => null,
    };
    if (key != null) return AppText(key, type: AppTextType.titleMedium);
    final suffix = settingKey == SystemSettingKey.discountMaxPercent ? '%' : '';
    return AppText.raw(
      '\u2066$value$suffix\u2069',
      type: AppTextType.titleMedium,
    );
  }

  Future<void> _confirmDisable(BuildContext context, SystemSetting row) async {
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
