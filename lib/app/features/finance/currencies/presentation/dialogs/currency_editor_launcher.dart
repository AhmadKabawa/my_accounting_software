import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/finance/currencies/domain/entity/currency.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/currency_form_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/cubit/country_picker_cubit.dart';
import 'package:accounting_software/app/features/finance/currencies/presentation/dialogs/currency_editor_dialog.dart';

Future<int?> showCurrencyEditor(BuildContext context, {Currency? currency}) =>
    showAppFormDialog<int>(
      context,
      (_) => BlocProvider.value(
        value: context.read<CountryPickerCubit>(),
        child: BlocProvider(
          create: (_) => sl<CurrencyFormCubit>(),
          child: CurrencyEditorDialog(currency: currency),
        ),
      ),
    );
