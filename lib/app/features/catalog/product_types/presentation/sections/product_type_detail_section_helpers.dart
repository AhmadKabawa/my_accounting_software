import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/features/catalog/product_types/domain/entity/product_type_size_group_link.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/cubit/product_type_details/product_type_details_cubit.dart';
import 'package:accounting_software/app/features/catalog/product_types/presentation/localization/product_types_keys.dart';

Future<void> confirmProductTypeSizeGroupRemoval(
  BuildContext context,
  ProductTypeSizeGroupLink item,
  ProductTypeDetailsCubit cubit,
) async {
  await confirmProductTypeLinkRemoval(
    context,
    () => cubit.removeSizeGroup(item),
  );
}

Future<void> confirmProductTypeLinkRemoval(
  BuildContext context,
  Future<void> Function() remove,
) async {
  final confirmed = await showConfirmDialog(
    context,
    titleKey: ProductTypesKeys.removeLink,
    messageKey: ProductTypesKeys.removeLinkConfirmation,
    severity: ConfirmDialogSeverity.warning,
    confirmLabelKey: ProductTypesKeys.removeLink,
  );
  if (confirmed) await remove();
}
