import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/domain/entity/exchange_rate.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/cubit/exchange_rate_form_cubit.dart';
import 'package:accounting_software/app/features/finance/exchange_rates/presentation/dialogs/exchange_rate_editor_dialog.dart';
import 'package:accounting_software/app/features/finance/shared/currency_options_cubit.dart';

Future<int?> showExchangeRateEditor(
  BuildContext context, {
  ExchangeRate? seed,
  bool duplicate = false,
}) => showAppFormDialog<int>(
  context,
  (_) => BlocProvider.value(
    value: context.read<CurrencyOptionsCubit>(),
    child: BlocProvider(
      create: (_) => sl<ExchangeRateFormCubit>(),
      child: ExchangeRateEditorDialog(seed: seed, duplicate: duplicate),
    ),
  ),
);
