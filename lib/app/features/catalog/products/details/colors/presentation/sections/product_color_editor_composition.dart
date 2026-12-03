import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';

class ProductColorPartDraft {
  ProductColorPartDraft({String? name, required this.components})
      : nameController = TextEditingController(text: name ?? '');

  final TextEditingController nameController;
  final List<ProductColorComponentDraft> components;

  void dispose() {
    nameController.dispose();
    for (final component in components) {
      component.dispose();
    }
  }
}

class ProductColorComponentDraft {
  ProductColorComponentDraft({
    this.reference,
    this.original,
    this.isPrimary = false,
    int percentage = 100,
  }) : percentageController = TextEditingController(text: '$percentage');

  factory ProductColorComponentDraft.fromComponent(
    ProductColorComponent component,
    List<ProductColorReference> references,
  ) {
    ProductColorReference? reference;
    for (final item in references) {
      if (item.id == component.colorId) {
        reference = item;
        break;
      }
    }
    reference ??= ProductColorReference(
      id: component.colorId,
      name: component.colorName,
      isActive: component.isActive,
      hex: component.hex,
    );
    return ProductColorComponentDraft(
      reference: reference,
      original: component,
      isPrimary: component.isPrimary,
      percentage: component.percentage,
    );
  }

  ProductColorReference? reference;
  ProductColorComponent? original;
  bool isPrimary;
  final TextEditingController percentageController;

  void dispose() => percentageController.dispose();
}

class ProductColorEditorComposition extends StatelessWidget {
  const ProductColorEditorComposition({
    super.key,
    required this.parts,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final List<ProductColorPartDraft> parts;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var index = 0; index < parts.length; index++) _buildPart(context, index),
    ],
  );

  Widget _buildPart(BuildContext context, int partIndex) {
    final part = parts[partIndex];
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (parts.length > 1 || part.nameController.text.isNotEmpty)
              AppTextField(
                controller: part.nameController,
                labelKey: ProductColorsKeys.partNameLabel,
                enabled: canManage && !busy,
                onChanged: (_) => onMutate(() {}),
              ),
            for (var index = 0; index < part.components.length; index++)
              _buildComponent(context, partIndex, index),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppButton(
                  ProductColorsKeys.addComponent,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: canManage && !busy
                      ? () => onMutate(() => part.components.add(ProductColorComponentDraft()))
                      : null,
                ),
                if (parts.length > 1)
                  AppButton(
                    ProductColorsKeys.removePart,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    onPressed: canManage && !busy
                        ? () => onMutate(() {
                            part.dispose();
                            parts.removeAt(partIndex);
                          })
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComponent(BuildContext context, int partIndex, int componentIndex) {
    final part = parts[partIndex];
    final draft = part.components[componentIndex];
    final preserveInactive = draft.reference?.isActive == false &&
        draft.original?.isActive == false &&
        draft.reference?.id == draft.original?.colorId;
    final selected = draft.reference == null
        ? (draft.original == null
            ? null
            : CatalogLookup(id: draft.original!.colorId, name: draft.original!.colorName))
        : CatalogLookup(
            id: draft.reference!.id,
            name: draft.reference!.name,
            code: draft.reference!.code,
          );
    final options = [
      for (final reference in references)
        CatalogLookup(id: reference.id, name: reference.name, code: reference.code),
      if (selected != null && !references.any((item) => item.id == selected.id)) selected,
    ];
    final launcher = sl.isRegistered<QuickCreateLauncher>()
        ? sl<QuickCreateLauncher>()
        : null;
    final WidgetBuilder? quickAdd = canManage
        ? (buttonContext) => AppButton(
            ProductColorsKeys.addReferenceColor,
            variant: AppButtonVariant.outlined,
            size: AppButtonSize.small,
            onPressed: busy
                ? null
                : () async {
                    final coordinator = ProductColorQuickAddCoordinator(
                      canManage: canManage,
                      launcher: launcher,
                      openOwnerRoute: () async {
                        await buttonContext.push<void>('/catalog/colors');
                      },
                      refreshAfterReturn: cubit.refreshReferences,
                    );
                    final id = await coordinator.add();
                    final refreshFailure = cubit.state.failure;
                    if (refreshFailure != null) {
                      onError(
                        refreshFailure.statusCode == 403
                            ? ProductColorsKeys.permissionDenied
                            : refreshFailure.messageKey,
                      );
                      return;
                    }
                    if (id == null) {
                      onMutate(() {});
                      return;
                    }
                    ProductColorReference? added;
                    for (final reference in cubit.state.references) {
                      if (reference.id == id) {
                        added = reference;
                        break;
                      }
                    }
                    if (added != null) {
                      onMutate(() => draft.reference = added);
                      onSuggestName();
                    }
                  },
          )
        : null;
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
                child: SearchableDropdown<CatalogLookup>(
                  options: options,
                  labelKey: ProductColorsKeys.referenceColorLabel,
                  optionLabel: (item) => item.name,
                  value: selected,
                  filterLocally: true,
                  emptyKey: ProductColorsKeys.noReferenceColors,
                  enabled: canManage && !busy,
                  onChanged: (value) => onMutate(() {
                    if (value == null) {
                      draft.reference = null;
                      draft.original = null;
                    } else {
                      for (final reference in references) {
                        if (reference.id == value.id) {
                          draft.reference = reference;
                          break;
                        }
                      }
                    }
                    onSuggestName();
                  }),
                  onAddNew: quickAdd,
                ),
              ),
            ],
          ),
          if (draft.reference?.code != null && draft.reference!.code!.isNotEmpty)
            Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppText.raw(draft.reference!.code!, type: AppTextType.codeMono),
              ),
            ),
          AppTextField(
            controller: draft.percentageController,
            labelKey: ProductColorsKeys.percentageLabel,
            enabled: canManage && !busy && !preserveInactive,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textDirection: TextDirection.ltr,
            onChanged: (_) => onMutate(() {}),
          ),
          SizedBox(height: context.ui.spacing.xs),
          Wrap(
            spacing: context.ui.spacing.sm,
            runSpacing: context.ui.spacing.xs,
            children: [
              AppButton(
                draft.isPrimary ? ProductColorsKeys.primary : ProductColorsKeys.makePrimary,
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.small,
                onPressed: canManage && !busy && !preserveInactive && !draft.isPrimary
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
              (draft.reference == null && draft.original?.isActive == false)) ...[
            AppText(ProductColorsKeys.inactive, type: AppTextType.labelSmall),
            if (preserveInactive)
              AppText(ProductColorsKeys.inactivePreserved, type: AppTextType.bodySmall),
          ],
        ],
      ),
    );
  }
}
