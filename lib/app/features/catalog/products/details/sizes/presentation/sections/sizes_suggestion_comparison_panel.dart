import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';

class SizesSuggestionComparisonPanel extends StatelessWidget {
  const SizesSuggestionComparisonPanel({
    super.key,
    required this.state,
    required this.cubit,
    required this.readOnly,
  });

  final SizesSectionState state;
  final SizesSectionCubit cubit;
  final bool readOnly;

  String _groupName(int groupId) {
    for (final group in state.groups) {
      if (group.id == groupId) return group.name;
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final currentGroups = state.groups
        .where((group) => state.selectedGroupIds.contains(group.id))
        .map((group) => group.name)
        .toList();
    final currentSizes = state.sizes
        .where((size) => state.selectedSizeIds.contains(size.id))
        .map((size) => size.name)
        .toList();
    final hasPending =
        state.pendingGroupIds.isNotEmpty || state.pendingSizeIds.isNotEmpty;

    return Card(
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              ProductSizesKeys.suggestionChangesTitle,
              type: AppTextType.titleSmall,
            ),
            SizedBox(height: context.ui.spacing.xs),
            AppText(
              ProductSizesKeys.suggestionChangesDescription,
              type: AppTextType.bodySmall,
            ),
            context.ui.spacing.gap(AppSpacing.sm),
            AppText(
              ProductSizesKeys.currentSelection,
              type: AppTextType.labelLarge,
            ),
            SizedBox(height: context.ui.spacing.xs),
            if (currentGroups.isEmpty && currentSizes.isEmpty)
              AppText(
                ProductSizesKeys.noCurrentSelection,
                type: AppTextType.bodySmall,
              )
            else ...[
              if (currentGroups.isNotEmpty)
                AppText.raw(currentGroups.join(' · ')),
              if (currentSizes.isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: AppText.raw(currentSizes.join(' · ')),
                ),
            ],
            context.ui.spacing.gap(AppSpacing.md),
            AppText(
              ProductSizesKeys.proposedSelection,
              type: AppTextType.labelLarge,
            ),
            SizedBox(height: context.ui.spacing.xs),
            for (final group in state.groups)
              if (state.proposedGroupIds.contains(group.id))
                CheckboxListTile(
                  value: state.pendingGroupIds.contains(group.id),
                  onChanged: readOnly || !group.isActive
                      ? null
                      : (value) =>
                            cubit.toggleProposedGroup(group.id, value ?? false),
                  title: AppText.raw(group.name),
                  subtitle: AppText.raw(group.code),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
            for (final size in state.sizes)
              if (state.proposedSizeIds.contains(size.id))
                CheckboxListTile(
                  value: state.pendingSizeIds.contains(size.id),
                  onChanged:
                      readOnly ||
                          !size.isActive ||
                          state.variantSizeIds.contains(size.id) ||
                          !state.groups.any(
                            (group) =>
                                group.id == size.groupId && group.isActive,
                          )
                      ? null
                      : (value) =>
                            cubit.toggleProposedSize(size.id, value ?? false),
                  title: Directionality(
                    textDirection: TextDirection.ltr,
                    child: AppText.raw('${size.name} · ${size.code}'),
                  ),
                  subtitle: state.variantSizeIds.contains(size.id)
                      ? AppText(ProductSizesKeys.usedSize)
                      : AppText.raw(_groupName(size.groupId)),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
            SizedBox(height: context.ui.spacing.md),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.sm,
              children: [
                AppButton(
                  ProductSizesKeys.applySuggestedAdditions,
                  onPressed: !readOnly && hasPending
                      ? cubit.applyProposedAdditions
                      : null,
                ),
                AppButton(
                  ProductSizesKeys.dismissSuggestedChanges,
                  variant: AppButtonVariant.secondary,
                  onPressed: cubit.dismissSuggestionComparison,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
