import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_composition_rules.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

class ProductColorEditorComponentFields extends StatelessWidget {
  const ProductColorEditorComponentFields({
    super.key,
    required this.parts,
    required this.part,
    required this.draft,
    required this.componentIndex,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final List<ProductColorPartDraft> parts;
  final ProductColorPartDraft part;
  final ProductColorComponentDraft draft;
  final int componentIndex;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  /// Typing a share in this field rebalances the other colors of the same
  /// part so the total stays at 100. A value below 1 is treated as
  /// mid-typing (for example, the user cleared the field) and is left alone.
  void _onPercentChanged(String text) {
    final typed = int.tryParse(text);
    final components = part.components;
    if (typed == null || typed < 1 || components.length < 2) {
      onMutate(() {});
      return;
    }
    onMutate(() {
      final values = [
        for (final c in components)
          int.tryParse(c.percentageController.text) ?? 0,
      ];
      final next = ProductColorPercentages.rebalance(
        values,
        componentIndex,
        typed,
      );
      for (var i = 0; i < components.length; i++) {
        final controller = components[i].percentageController;
        if (i == componentIndex && controller.text == '$typed') continue;
        final nextText = '${next[i]}';
        if (controller.text != nextText) controller.text = nextText;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final preserveInactive =
        draft.reference?.isActive == false &&
        draft.original?.isActive == false &&
        draft.reference?.id == draft.original?.colorId;
    final selected = draft.reference == null
        ? (draft.original == null
              ? null
              : CatalogLookup(
                  id: draft.original!.colorId,
                  name: draft.original!.colorName,
                ))
        : CatalogLookup(
            id: draft.reference!.id,
            name: draft.reference!.name,
            code: draft.reference!.code,
          );
    final launcher = sl.isRegistered<QuickCreateLauncher>()
        ? sl<QuickCreateLauncher>()
        : null;
    final quickAddEnabled = canManage && !busy && launcher != null;
    return Padding(
      padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (draft.reference?.hex != null) ...[
                AppColorSwatch(hex: draft.reference!.hex),
                SizedBox(width: context.ui.spacing.sm),
              ],
              Expanded(
                child: AppEntityPicker<int>(
                  options: [
                    for (final reference in references)
                      AppEntityOption<int>(
                        value: reference.id,
                        label: reference.name,
                        code: reference.code,
                        isActive: reference.isActive,
                      ),
                    if (selected != null &&
                        !references.any((item) => item.id == selected.id))
                      AppEntityOption<int>(
                        value: selected.id,
                        label: selected.name,
                        isActive: preserveInactive,
                      ),
                  ],
                  selectionMode: AppEntitySelectionMode.single,
                  selected: selected == null ? const [] : [selected.id],
                  label: ProductColorsKeys.referenceColorLabel.tr(
                    context: context,
                  ),
                  hint: ProductColorsKeys.referenceColorLabel.tr(
                    context: context,
                  ),
                  enabled: canManage && !busy,
                  clearable: true,
                  canQuickAdd: quickAddEnabled,
                  quickAdd: quickAddEnabled
                      ? AppEntityQuickAdd<int>(
                          label: ProductColorsKeys.addReferenceColor.tr(
                            context: context,
                          ),
                          onAdd: (dialogContext, name) async {
                            final coordinator = ProductColorQuickAddCoordinator(
                              canManage: canManage,
                              launcher: launcher,
                              refreshAfterReturn: cubit.refreshReferences,
                            );
                            final id = await coordinator.add();
                            final failure = cubit.state.failure;
                            if (failure != null) {
                              onError(
                                failure.statusCode == 403
                                    ? ProductColorsKeys.permissionDenied
                                    : failure.messageKey,
                              );
                              return null;
                            }
                            if (id == null) return null;
                            for (final reference in cubit.state.references) {
                              if (reference.id == id) {
                                return AppEntityOption<int>(
                                  value: reference.id,
                                  label: reference.name,
                                  code: reference.code,
                                  isActive: reference.isActive,
                                );
                              }
                            }
                            return null;
                          },
                        )
                      : null,
                  filters: [
                    AppEntityFilter<int>(
                      id: 'color_code',
                      label: ProductColorsKeys.codeFilter.tr(context: context),
                      values: [
                        AppEntityFilterValue<int>(
                          id: 'with_code',
                          label: ProductColorsKeys.withCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty ?? false,
                        ),
                        AppEntityFilterValue<int>(
                          id: 'without_code',
                          label: ProductColorsKeys.withoutCode.tr(
                            context: context,
                          ),
                          matches: (option) =>
                              option.code?.trim().isNotEmpty != true,
                        ),
                      ],
                    ),
                    AppEntityFilter<int>(
                      id: 'color_status',
                      label: ProductColorsKeys.statusFilter.tr(
                        context: context,
                      ),
                      values: [
                        AppEntityFilterValue<int>(
                          id: 'active',
                          label: ProductColorsKeys.active.tr(context: context),
                          matches: (option) => option.isActive,
                        ),
                        AppEntityFilterValue<int>(
                          id: 'inactive',
                          label: ProductColorsKeys.inactive.tr(
                            context: context,
                          ),
                          matches: (option) => !option.isActive,
                        ),
                      ],
                    ),
                  ],
                  sorts: [
                    AppEntitySort<int>(
                      id: 'color_name',
                      label: ProductColorsKeys.sortName.tr(context: context),
                      compare: (a, b) => a.label.toLowerCase().compareTo(
                        b.label.toLowerCase(),
                      ),
                    ),
                    AppEntitySort<int>(
                      id: 'color_code',
                      label: ProductColorsKeys.sortCode.tr(context: context),
                      compare: (a, b) => (a.code ?? '').toLowerCase().compareTo(
                        (b.code ?? '').toLowerCase(),
                      ),
                    ),
                  ],
                  onChanged: (values) => onMutate(() {
                    if (values.isEmpty) {
                      draft.reference = null;
                      draft.original = null;
                    } else {
                      for (final reference in cubit.state.references) {
                        if (reference.id == values.first) {
                          draft.reference = reference;
                          break;
                        }
                      }
                    }
                    onSuggestName();
                  }),
                ),
              ),
            ],
          ),
          if (draft.reference?.code != null &&
              draft.reference!.code!.isNotEmpty)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppText.raw(
                  draft.reference!.code!,
                  type: AppTextType.codeMono,
                ),
              ),
            ),
          AppTextField(
            controller: draft.percentageController,
            labelKey: ProductColorsKeys.percentageLabel,
            enabled: canManage && !busy && !preserveInactive,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textDirection: TextDirection.ltr,
            onChanged: _onPercentChanged,
          ),
          SizedBox(height: context.ui.spacing.xs),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppButton(
                draft.isPrimary
                    ? ProductColorsKeys.primary
                    : ProductColorsKeys.makePrimary,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.small,
                onPressed:
                    canManage && !busy && !preserveInactive && !draft.isPrimary
                    ? () => onMutate(() {
                        for (final currentPart in parts) {
                          for (final component in currentPart.components) {
                            component.isPrimary = false;
                          }
                        }
                        draft.isPrimary = true;
                      })
                    : null,
              ),
              if (part.components.length > 1)
                AppButton(
                  ProductColorsKeys.removeComponent,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: canManage && !busy
                      ? () => onMutate(() {
                          draft.dispose();
                          part.components.removeAt(componentIndex);
                        })
                      : null,
                ),
            ],
          ),
          if (draft.reference?.isActive == false ||
              (draft.reference == null &&
                  draft.original?.isActive == false)) ...[
            AppText(ProductColorsKeys.inactive, type: AppTextType.labelSmall),
            if (preserveInactive)
              AppText(
                ProductColorsKeys.inactivePreserved,
                type: AppTextType.bodySmall,
              ),
          ],
        ],
      ),
    );
  }
}
