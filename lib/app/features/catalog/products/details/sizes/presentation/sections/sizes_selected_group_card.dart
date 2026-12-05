import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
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
              onChanged: readOnly ||
                      (!group.isActive &&
                          !state.selectedGroupIds.contains(group.id)) ||
                      hasUsedSize
                  ? null
                  : (value) => cubit.toggleGroup(group.id, value ?? false),
              title: AppText.raw(
                group.name,
                type: AppTextType.titleSmall,
              ),
              subtitle: AppText.raw(
                group.code,
                type: AppTextType.codeMono,
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (state.selectedGroupIds.contains(group.id))
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppChipSelect<int>(
                  searchable: true,
                  enabled: !readOnly,
                  options: [
                    for (final size in groupSizes)
                      AppChipOption<int>(
                        value: size.id,
                        label: '${size.name} · ${size.code}',
                        enabled:
                            group.isActive &&
                            !state.variantSizeIds.contains(size.id) &&
                            (size.isActive ||
                                state.selectedSizeIds.contains(size.id)),
                      ),
                  ],
                  selected: state.selectedSizeIds,
                  onChanged: (values) {
                    for (final id in state.selectedSizeIds.difference(values)) {
                      cubit.toggleSize(id, false);
                    }
                    for (final id in values.difference(state.selectedSizeIds)) {
                      cubit.toggleSize(id, true);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
