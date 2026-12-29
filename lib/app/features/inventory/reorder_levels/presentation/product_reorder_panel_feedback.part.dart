part of 'product_reorder_policy_screen.dart';

Widget _policyNotice(ProductReorderState state) {
  if (state.failure case final error?) {
    final key = state.pending != null
        ? ProductReorderKeys.uncertain
        : error is NotFoundFailure
        ? ProductReorderKeys.unavailable
        : error.messageKey;
    return InlineBanner(
      messageKey: key,
      titleKey: state.policy != null && state.pending == null
          ? ProductReorderKeys.refreshed
          : null,
      variant: InlineBannerVariant.error,
    );
  }
  final receipt = state.receipt!;
  return InlineBanner(
    messageKey: ProductReorderKeys.receipt,
    messageArgs: {
      'variants': receipt.affectedVariants.toString(),
      'warehouses': receipt.affectedWarehouses.toString(),
      'overrides': receipt.preservedOverrides.toString(),
      'skipped': receipt.skippedWarehouses.toString(),
    },
    variant: InlineBannerVariant.success,
  );
}

Widget _policySelector(
  BuildContext context,
  ProductReorderPolicy? policy, {
  required bool editing,
  required ValueChanged<int> onSelected,
}) {
  if (policy == null) return const SizedBox.shrink();
  if (policy.warehouses.isEmpty) return const AppText(ReorderKeys.noWarehouse);
  return CoreEntityPickerField<int>(
    fieldWidth: AppFieldWidth.medium,
    label: ReorderKeys.warehouseLevelScope.tr(context: context),
    selected: [?policy.warehouseId],
    clearable: false,
    readOnly: editing,
    options: [
      for (final row in policy.warehouses)
        AppEntityOption(value: row.id, label: row.name),
    ],
    onChanged: (ids) {
      if (ids.firstOrNull case final id?) {
        onSelected(id);
      }
    },
  );
}

Widget _policyIdentity(String product, PolicyWarehouse? warehouse) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    AppText.raw(product, type: AppTextType.titleSmall),
    if (warehouse != null)
      AppText.raw(warehouse.name, type: AppTextType.bodySmall),
  ],
);
