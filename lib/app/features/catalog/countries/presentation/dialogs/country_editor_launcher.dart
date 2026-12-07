import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/catalog/countries/domain/entity/country.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/cubit/country_form_cubit.dart';
import 'package:accounting_software/app/features/catalog/countries/presentation/dialogs/country_editor_dialog.dart';

Future<int?> showCountryEditor(
  BuildContext context, {
  String? initialName,
  Country? country,
}) =>
    showAppFormDialog<int>(
      context,
      (_) => BlocProvider(
        create: (_) => sl<CountryFormCubit>(),
        child: CountryEditorDialog(country: country, initialName: initialName),
      ),
    );
