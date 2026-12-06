import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_section_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';

class SizesSelectedGroupCard extends StatelessWidget {
  const SizesSelectedGroupCard({
    super.key,
    required this.group,
    required this.state,
    required this.cubit,
    required this.readOnly,
  });

  final ProductSizeGroup group;
  final SizesSectionState state;
  final SizesSectionCubit cubit;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final groupSizes = state.sizes
        .where((size) => size.groupId == group.id)
        .toList();
    final hasUsedSize = groupSizes.any(
      (size) => state.variantSizeIds.contains(size.id),
    );

    return Card(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasUsedSize)
              Padding(
                padding: context.ui.padding.horizontal(AppSpacing.sm),
                child: AppText(
                  ProductSizesKeys.usedGroup,
                  type: AppTextType.bodySmall,
                ),
              ),
            CheckboxListTile(
              value: state.selectedGroupIds.contains(group.id),
              onChanged:
                  readOnly ||
                      (!group.isActive &&
                          !state.selectedGroupIds.contains(group.id)) ||
                      hasUsedSize
                  ? null
                  : (value) => cubit.toggleGroup(group.id, value ?? false),
              title: AppText.raw(group.name, type: AppTextType.titleSmall),
              subtitle: AppText.raw(group.code, type: AppTextType.codeMono),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (state.selectedGroupIds.contains(group.id))
              AppEntityPicker<int>(
                options: [
                  for (final size in groupSizes)
                    AppEntityOption<int>(
                      value: size.id,
                      label: size.name,
                      code: size.code,
                      subtitle: state.variantSizeIds.contains(size.id)
                          ? ProductSizesKeys.usedSize.tr(context: context)
                          : null,
                      isActive:
                          group.isActive &&
                          !state.variantSizeIds.contains(size.id) &&
                          (size.isActive ||
                              state.selectedSizeIds.contains(size.id)),
                    ),
                ],
                selectionMode: AppEntitySelectionMode.multi,
                selected: state.selectedSizeIds
                    .intersection(groupSizes.map((size) => size.id).toSet())
                    .toList(growable: false),
                label: ProductSizesKeys.selectionTitle.tr(context: context),
                hint: ProductSizesKeys.selectionTitle.tr(context: context),
                enabled: !readOnly,
                clearable: true,
                filters: [
                  AppEntityFilter<int>(
                    id: 'size_code',
                    label: ProductSizesKeys.codeFilter.tr(context: context),
                    values: [
                      AppEntityFilterValue<int>(
                        id: 'with_code',
                        label: ProductSizesKeys.withCode.tr(context: context),
                        matches: (option) =>
                            option.code?.trim().isNotEmpty ?? false,
                      ),
                      AppEntityFilterValue<int>(
                        id: 'without_code',
                        label: ProductSizesKeys.withoutCode.tr(
                          context: context,
                        ),
                        matches: (option) =>
                            option.code?.trim().isNotEmpty != true,
                      ),
                    ],
                  ),
                ],
                sorts: [
                  AppEntitySort<int>(
                    id: 'size_name',
                    label: ProductSizesKeys.sortName.tr(context: context),
                    compare: (a, b) =>
                        a.label.toLowerCase().compareTo(b.label.toLowerCase()),
                  ),
                  AppEntitySort<int>(
                    id: 'size_code',
                    label: ProductSizesKeys.sortCode.tr(context: context),
                    compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
                      (b.code ?? '').toLowerCase(),
                    ),
                  ),
                ],
                onChanged: (values) {
                  final groupIds = groupSizes.map((size) => size.id).toSet();
                  final next = state.selectedSizeIds
                      .difference(groupIds)
                      .union(values.toSet());
                  for (final id in state.selectedSizeIds.difference(next)) {
                    cubit.toggleSize(id, false);
                  }
                  for (final id in next.difference(state.selectedSizeIds)) {
                    cubit.toggleSize(id, true);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
