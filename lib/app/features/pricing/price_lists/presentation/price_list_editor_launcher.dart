import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_loader.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

/// Opens at once; currencies load inside the dialog.
Future<int?> showPriceListEditor(
  BuildContext context, {
  PriceList? item,
  bool duplicate = false,
}) => showAppFormDialog<int>(
  context,
  (_) => BlocProvider(
    create: (_) => sl<PriceListFormCubit>(),
    child: PriceListEditorLoader(
      repository: sl<PricingRepository>(),
      item: item,
      duplicate: duplicate,
    ),
  ),
);
