import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/display_preferences_cubit.dart';
import '../localization/system_settings_keys.dart';

class DisplayCurrencySwitch extends StatelessWidget {
  const DisplayCurrencySwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<DisplayPreferencesCubit>();
    final display = cubit.state.effectiveDisplay;
    if (display == null || !cubit.state.canSwapDisplay) {
      return const SizedBox.shrink();
    }

    final codes = {
      for (final currency in display.currencies) currency.id: currency.code,
    };
    final primary = codes[display.primary];
    final secondary = codes[display.secondary];
    if (primary == null || secondary == null) return const SizedBox.shrink();

    return Tooltip(
      message: SystemSettingsKeys.switchDisplayCurrency.tr(
        context: context,
        namedArgs: {'currency': secondary},
      ),
      child: AppButton.raw(
        primary,
        variant: AppButtonVariant.text,
        icon: AppIcons.sort,
        onPressed: cubit.toggleDisplayCurrencies,
      ),
    );
  }
}
