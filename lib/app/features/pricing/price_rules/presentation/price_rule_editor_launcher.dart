import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_rules/domain/price_rule.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_editor_dialog.dart';
import 'package:accounting_software/app/features/pricing/price_rules/presentation/price_rule_form_cubit.dart';
import 'package:accounting_software/app/features/pricing/shared/domain/pricing_repository.dart';

Future<int?> showPriceRuleEditor(
  BuildContext context, {
  PriceRule? item,
  bool duplicate = false,
  int? productId,
  int? priceListId,
  int? suggestedPriority,
}) async {
  final repository = sl<PricingRepository>();
  if (item != null) {
    final detail = await repository.getPriceRuleDetail(item.id);
    if (!context.mounted) return null;
    final loaded = detail.fold((_) => null, (value) => value);
    if (loaded == null) return null;
    item = loaded;
  }
  final names = ['price_lists', 'product_types', 'categories', 'brands', 'tags', 'products'];
  final results = await Future.wait(names.map((name) => repository.getLookup(name)));
  final lookups = <String, List<PricingLookupOption>>{};
  for (var i = 0; i < names.length; i++) {
    lookups[names[i]] = results[i].fold((_) => <PricingLookupOption>[], (rows) => rows).toList();
  }
  if (!context.mounted) return null;
  void retain(String table, int? id, String label, String? code) {
      if (id == null || lookups[table]!.any((row) => row.id == id)) return;
      lookups[table]!.add(PricingLookupOption(id: id, label: label.isEmpty ? id.toString() : label, code: code, isActive: false));
    }
  if (item != null) {
    retain('price_lists', item.priceListId, item.priceListName ?? '', null);
    final targets = <(String, int?)>[
      ('product_types', item.productTypeId), ('categories', item.categoryId),
      ('brands', item.brandId), ('tags', item.tagId), ('products', item.productId),
    ];
    var labelIndex = 0;
    for (final (table, id) in targets) {
      if (id == null) continue;
      retain(table, id, labelIndex < item.scopeLabels.length ? item.scopeLabels[labelIndex] : '', null);
      labelIndex++;
    }
  }
  retain('products', productId, '', null);
  retain('price_lists', priceListId, '', null);
  return showAppFormDialog<int>(
    context,
    (_) => MultiBlocProvider(
      providers: [BlocProvider(create: (_) => sl<PriceRuleFormCubit>())],
      child: PriceRuleEditorDialog(
        item: duplicate ? null : item,
        seed: duplicate ? item : null,
        duplicate: duplicate,
        lookups: lookups,
        repository: repository,
        productId: productId,
        priceListId: priceListId,
        suggestedPriority: suggestedPriority,
      ),
    ),
  );
}
