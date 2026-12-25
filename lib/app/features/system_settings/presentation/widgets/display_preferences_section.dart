import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/localization/keys/money_keys.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import '../../domain/entity/display_preferences.dart';
import '../cubit/display_preferences_cubit.dart';
import '../localization/system_settings_keys.dart';

class DisplayPreferencesSection extends StatelessWidget {
  const DisplayPreferencesSection({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<DisplayPreferencesCubit, DisplayPreferencesState>(
    builder: (context, state) {
      final cubit = context.read<DisplayPreferencesCubit>();
      final draft = state.draft;
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: context.ui.spacing.sm,
          children: [
            const AppText(SystemSettingsKeys.displayPreferences, type: AppTextType.titleMedium),
            if (state.busy) const LinearProgressIndicator(),
            if (state.failure != null) ...[
              AppText(state.failure!.messageKey),
              AppButton(SystemSettingsKeys.retry, onPressed: state.busy ? null : cubit.load),
            ],
            if (draft != null) ...[
              AppText(switch (draft.scope) {
                'USER' => SystemSettingsKeys.userScope,
                'BRANCH' => SystemSettingsKeys.branchScope,
                _ => SystemSettingsKeys.globalScope,
              }),
              _CurrencyField(
                label: SystemSettingsKeys.primaryCurrency,
                prefs: draft, selected: draft.primary, enabled: !state.busy,
                onChanged: (id) { if (id != null) cubit.edit(draft.copyWith(primary: id)); },
              ),
              _CurrencyField(
                label: SystemSettingsKeys.secondaryCurrency,
                prefs: draft, selected: draft.secondary, enabled: !state.busy,
                clearable: true,
                onChanged: (id) => cubit.edit(draft.copyWith(secondary: () => id)),
              ),
              const AppText(SystemSettingsKeys.displayMode),
              SegmentedButton<MoneyDisplayMode>(
                segments: const [
                  ButtonSegment(value: MoneyDisplayMode.primaryOnly, label: AppText(SystemSettingsKeys.primaryOnly)),
                  ButtonSegment(value: MoneyDisplayMode.primaryWithTooltip, label: AppText(SystemSettingsKeys.primaryTooltip)),
                  ButtonSegment(value: MoneyDisplayMode.both, label: AppText(SystemSettingsKeys.bothCurrencies)),
                ],
                selected: {draft.displayMode},
                onSelectionChanged: state.busy ? null : (value) => cubit.edit(draft.copyWith(displayMode: value.single)),
              ),
              const AppText(SystemSettingsKeys.printMode),
              SegmentedButton<MoneyPrintMode>(
                segments: const [
                  ButtonSegment(value: MoneyPrintMode.single, label: AppText(SystemSettingsKeys.singleCurrency)),
                  ButtonSegment(value: MoneyPrintMode.dual, label: AppText(SystemSettingsKeys.bothCurrencies)),
                ],
                selected: {draft.printMode},
                onSelectionChanged: state.busy ? null : (value) => cubit.edit(draft.copyWith(printMode: value.single)),
              ),
              AppButton(SystemSettingsKeys.swapCurrencies,
                variant: AppButtonVariant.outlined,
                onPressed: state.busy || draft.secondary == null ? null : () => cubit.edit(draft.swapped())),
              AppButton(SystemSettingsKeys.save,
                onPressed: state.busy || !state.dirty || !draft.valid ? null : cubit.save),
            ],
            if (state.policy.isNotEmpty) _FxSidePolicy(state: state),
          ],
        ),
      );
    },
  );
}

class _CurrencyField extends StatelessWidget {
  const _CurrencyField({
    required this.label, required this.prefs, required this.selected,
    required this.enabled, required this.onChanged, this.clearable = false,
  });
  final SystemSettingsKeys label;
  final DisplayPreferences prefs;
  final int? selected;
  final bool enabled, clearable;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => CoreEntityPickerField<int>(
    label: label.tr(context: context), enabled: enabled, clearable: clearable,
    selected: selected == null ? const [] : [selected!],
    options: [for (final c in prefs.currencies) AppEntityOption(value: c.id, label: c.name, code: c.code)],
    onChanged: (values) => onChanged(values.firstOrNull),
  );
}

class _FxSidePolicy extends StatelessWidget {
  const _FxSidePolicy({required this.state});
  final DisplayPreferencesState state;
  static const operations = {
    'SALE_PRICING': SystemSettingsKeys.salePricing,
    'LOCAL_PRICE_IN_USD': SystemSettingsKeys.localPriceInUsd,
    'RECEIPT_USD': SystemSettingsKeys.receiptUsd,
    'RECEIPT_LOCAL': SystemSettingsKeys.receiptLocal,
    'PAYMENT_LOCAL': SystemSettingsKeys.paymentLocal,
    'PAYMENT_USD': SystemSettingsKeys.paymentUsd,
    'EXPENSE_SALARY': SystemSettingsKeys.expenseSalary,
    'COST_PURCHASE': SystemSettingsKeys.costPurchase,
    'BOOK_VALUATION': SystemSettingsKeys.bookValuation,
  };

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DisplayPreferencesCubit>();
    final manageable = cubit.canManage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: context.ui.spacing.sm,
      children: [
        const AppText(SystemSettingsKeys.fxSidePolicy, type: AppTextType.titleMedium),
        const AppText(SystemSettingsKeys.fxSideImpact),
        if (!manageable) const AppText(SystemSettingsKeys.readOnly),
        for (final entry in operations.entries)
          if (state.policy[entry.key] case final String side)
            if (const ['BUY','SELL','BOOK'].contains(side)) ...[
              AppText(entry.value),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'BUY', label: AppText(MoneyKeys.buy)),
                  ButtonSegment(value: 'BOOK', label: AppText(MoneyKeys.book)),
                  ButtonSegment(value: 'SELL', label: AppText(MoneyKeys.sell)),
                ],
                selected: {side},
                onSelectionChanged: !manageable || state.busy ? null : (values) async {
                  final next = values.single;
                  if (next == side) return;
                  final confirmed = await showConfirmDialog(context,
                    titleKey: SystemSettingsKeys.fxSidePolicy,
                    messageKey: SystemSettingsKeys.fxSideImpact);
                  if (confirmed && context.mounted) await cubit.saveSide(entry.key, next);
                },
              ),
            ],
      ],
    );
  }
}
