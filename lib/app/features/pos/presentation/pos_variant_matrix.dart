import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import '../domain/pos_keys.dart';
import '../domain/pos_models.dart';
import 'pos_branch_stock.dart';
import 'pos_catalog_variant_dialog.dart';
import 'pos_controller.dart';

Future<PosVariant?> showPosMatrix(
  BuildContext context,
  PosController c,
  PosVariant current,
) async {
  final productId = current.productId;
  if (productId == null) return null;
  final basket = c.basket;
  final result = await choosePosCatalogVariant(
    context, c,
    productId: productId,
    title: current.title ?? PosKeys.unknownProduct.tr(context: context),
    current: current,
  );
  return identical(c.basket, basket) ? result : null;
}

Future<void> showOtherBranches(
  BuildContext context,
  PosController c,
  PosVariant variant,
) => showBranchStock(context, c, variant.id, variant.details);
