import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/routing/catalog_route_paths.dart';
import 'package:accounting_software/app/core/routing/catalog_size_management_route.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/domain/sizes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/localization/sizes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_suggestion_comparison_panel.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/sections/sizes_panel.dart';

class SizesSelectionBlock extends StatefulWidget {
  const SizesSelectionBlock({super.key, required this.scope});
  final ProductDetailsScope scope;

  @override
  State<SizesSelectionBlock> createState() => _SizesSelectionBlockState();
}

class _SizesSelectionBlockState extends State<SizesSelectionBlock> {
  late final SizesSectionCubit _section;

  @override
  void initState() {
    super.initState();
    _section =
        widget.scope.ensure(
              ProductSectionKey.sizeGroups,
              () => SizesSectionCubit(
                productId: widget.scope.productId ?? 0,
                repository: sl<SizesRepository>(),
                scope: widget.scope,
              ),
            )
            as SizesSectionCubit;
    if (widget.scope.productId != null &&
        _section.state.status == SizesLoadStatus.initial) {
      _section.load();
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<SizesSectionCubit, SizesSectionState>(
    bloc: _section,
    builder: (context, state) {
      if (state.status == SizesLoadStatus.loading)
        return const Center(child: CircularProgressIndicator());
      if (state.status == SizesLoadStatus.error) {
        return SizesPanel(
          title: state.failure?.statusCode == 403
              ? ProductSizesKeys.forbidden
              : ProductSizesKeys.loadFailed,
          action: AppButton(
            ProductSizesKeys.retry,
            onPressed: _section.load,
            variant: AppButtonVariant.secondary,
          ),
        );
      }
      if (widget.scope.productId == null) {
        return SizesPanel(
          title: ProductSizesKeys.unavailableTitle,
          body: ProductSizesKeys.unavailableDescription,
        );
      }
      if (state.status != SizesLoadStatus.ready) return const SizedBox.shrink();

      final suggestionOrder = {
        for (var index = 0; index < state.suggestedGroupIds.length; index++)
          state.suggestedGroupIds[index]: index,
      };
      final groups = [...state.groups]
        ..sort((a, b) {
          final aOrder = suggestionOrder[a.id];
          final bOrder = suggestionOrder[b.id];
          if (aOrder != null && bOrder != null) {
            return aOrder.compareTo(bOrder);
          }
          if (aOrder != null) return -1;
          if (bOrder != null) return 1;
          final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          return byName == 0 ? a.id.compareTo(b.id) : byName;
        });
      final selectedGroups = groups
          .where((group) => state.selectedGroupIds.contains(group.id))
          .toList();
      final availableGroups = groups
          .where(
            (group) =>
                group.isActive && !state.selectedGroupIds.contains(group.id),
          )
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(
            ProductSizesKeys.selectionDescription,
            type: AppTextType.bodyMedium,
          ),
          if (state.showSuggestionComparison)
            SizesSuggestionComparisonPanel(
              state: state,
              cubit: _section,
              readOnly: widget.scope.readOnly,
            ),
          if (widget.scope.canManage && !widget.scope.readOnly)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton(
                ProductSizesKeys.manageCentralSizes,
                size: AppButtonSize.small,
                variant: AppButtonVariant.secondary,
                onPressed: () async {
                  CatalogSizeManagementResult? created;
                  await context.push<void>(
                    CatalogRoutePaths.sizeSystems,
                    extra: CatalogSizeManagementSession(
                      onResult: (result) {
                        created = CatalogSizeManagementResult(
                          groupId: result.groupId ?? created?.groupId,
                          sizeId: result.sizeId ?? created?.sizeId,
                        );
                      },
                    ),
                  );
                  if (!context.mounted) return;
                  await _section.refreshCatalogOptions(
                    createdGroupId: created?.groupId,
                    createdSizeId: created?.sizeId,
                  );
                },
              ),
            ),
          if (state.failure != null) ...[
            InlineBanner(
              messageKey: state.failure!.messageKey,
              variant: InlineBannerVariant.error,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton(
                ProductSizesKeys.retry,
                size: AppButtonSize.small,
                onPressed: _section.refreshCatalogOptions,
                variant: AppButtonVariant.secondary,
              ),
            ),
          ],
          if (state.selectedSizeIds.isEmpty)
            Padding(
              padding: context.ui.padding.vertical(AppSpacing.sm),
              child: AppText(
                ProductSizesKeys.noSizesSelected,
                type: AppTextType.bodySmall,
              ),
            ),
          SearchableDropdown<ProductSizeGroup>(
            options: availableGroups,
            labelKey: ProductSizesKeys.addGroup,
            optionLabel: (group) => group.name,
            optionSubtitle: (group) => group.code,
            value: null,
            onChanged: (group) {
              if (group != null) _section.toggleGroup(group.id, true);
            },
            enabled: !widget.scope.readOnly && availableGroups.isNotEmpty,
            clearable: false,
            mode: SearchableDropdownMode.panel,
            searchable: true,
            showAllOption: false,
          ),
          for (final group in selectedGroups)
            Card(
              child: Padding(
                padding: context.ui.padding.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.sizes.any(
                      (size) =>
                          size.groupId == group.id &&
                          state.variantSizeIds.contains(size.id),
                    ))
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
                          widget.scope.readOnly ||
                              (!group.isActive &&
                                  !state.selectedGroupIds.contains(group.id)) ||
                              state.sizes.any(
                                (size) =>
                                    size.groupId == group.id &&
                                    state.variantSizeIds.contains(size.id),
                              )
                          ? null
                          : (value) =>
                                _section.toggleGroup(group.id, value ?? false),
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
                          enabled: !widget.scope.readOnly,
                          options: [
                            for (final size in state.sizes.where(
                              (item) => item.groupId == group.id,
                            ))
                              AppChipOption<int>(
                                value: size.id,
                                label: '${size.name} · ${size.code}',
                                enabled:
                                    group.isActive &&
                                    !state.variantSizeIds.contains(size.id) &&
                                    (size.isActive ||
                                        state.selectedSizeIds.contains(
                                          size.id,
                                        )),
                              ),
                          ],
                          selected: state.selectedSizeIds,
                          onChanged: (values) {
                            for (final id in state.selectedSizeIds.difference(
                              values,
                            )) {
                              _section.toggleSize(id, false);
                            }
                            for (final id in values.difference(
                              state.selectedSizeIds,
                            )) {
                              _section.toggleSize(id, true);
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

