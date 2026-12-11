import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/price_list.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/price_list_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

Future<int?> showPriceListEditor(BuildContext context, {PriceList? item, bool duplicate = false}) async {
  final source = item;
  final repository = sl<PricingRepository>();
  final lookups = await repository.getLookup('currencies');
  final currencies = lookups.fold((_) => <PricingLookupOption>[], (rows) => rows).toList();
  if (!duplicate && item != null && !currencies.any((row) => row.id == item.currencyId)) {
    currencies.add(PricingLookupOption(id: item.currencyId, label: item.currencyName.isEmpty ? item.currencyCode : item.currencyName, code: item.currencyCode, isActive: false));
  }
  final editable = item == null || duplicate ? true :
    (await repository.canChangePriceListCurrency(item.id)).fold((_) => false, (can) => can);
  if (!context.mounted) return null;
  return showAppFormDialog<int>(
    context,
    (_) => MultiBlocProvider(
      providers: [BlocProvider(create: (_) => sl<PriceListFormCubit>())],
      child: PriceListEditorDialog(item: duplicate ? null : item, seed: duplicate ? source : null,
        duplicate: duplicate, currencies: currencies, currencyEditable: editable, repository: repository),
    ),
  );
}
