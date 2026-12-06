import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_entity_picker/app_entity_picker.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_composition_rules.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';

/// Keeps exactly one primary color across all parts.
void syncPrimary(List<ProductColorPartDraft> parts) {
  final all = [for (final part in parts) ...part.components];
  if (all.isEmpty) return;
  final primaries = all.where((c) => c.isPrimary).toList();
  if (primaries.length == 1) return;
  for (final c in all) {
    c.isPrimary = false;
  }
  final keep = primaries.isEmpty ? all.first : primaries.first;
  keep.isPrimary = true;
}

/// Reads the percentage fields of [part] in order.
List<int> readPercentages(ProductColorPartDraft part) => [
  for (final c in part.components)
    int.tryParse(c.percentageController.text) ?? 0,
];

/// Writes [values] into the percentage fields of [part], in order.
void applyPercentages(ProductColorPartDraft part, List<int> values) {
  for (var i = 0; i < part.components.length && i < values.length; i++) {
    final controller = part.components[i].percentageController;
    final text = '${values[i]}';
    if (controller.text != text) controller.text = text;
  }
}

/// Rescales the shares of [part] so they sum to 100 again, after a removal.
void renormalize(ProductColorPartDraft part) {
  final values = readPercentages(part);
  if (values.isEmpty) return;
  applyPercentages(
    part,
    ProductColorPercentages.rebalance(values, 0, values.first),
  );
}

String _nameOf(ProductColorComponentDraft draft) =>
    draft.reference?.name ?? draft.original?.colorName ?? '';

String? _hexOf(ProductColorComponentDraft draft) => draft.reference?.hex;

Color? _colorOf(String? hex) {
  if (hex == null) return null;
  final clean = hex.startsWith('#') ? hex.substring(1) : hex;
  if (clean.length != 6) return null;
  final value = int.tryParse(clean, radix: 16);
  if (value == null) return null;
  return Color(0xFF000000 | value);
}

Color _textColorOn(BuildContext context, String? hex) {
  final clean = hex == null
      ? ''
      : (hex.startsWith('#') ? hex.substring(1) : hex);
  final value = clean.length == 6 ? int.tryParse(clean, radix: 16) : null;
  if (value == null) return Theme.of(context).colorScheme.onSurface;
  final r = (value >> 16) & 0xFF;
  final g = (value >> 8) & 0xFF;
  final b = value & 0xFF;
  return (0.299 * r + 0.587 * g + 0.114 * b) > 150
      ? Theme.of(context).colorScheme.onSurface
      : Theme.of(context).colorScheme.onInverseSurface;
}

/// Stacked preview of every part. Each part is one full-width strip, and the
/// width of each color inside it follows its percentage.
class ProductColorPreviewBar extends StatelessWidget {
  const ProductColorPreviewBar({super.key, required this.parts});

  final List<ProductColorPartDraft> parts;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final multi = parts.length > 1;
    final partWord = ProductColorsKeys.partNumber.tr(context: context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (multi)
            Padding(
              padding: EdgeInsets.only(bottom: ui.spacing.xs),
              child: AppText.raw(
                parts[i].nameController.text.trim().isEmpty
                    ? '$partWord ${i + 1}'
                    : parts[i].nameController.text.trim(),
                type: AppTextType.labelSmall,
              ),
            ),
          _PreviewStrip(part: parts[i]),
          SizedBox(height: ui.spacing.sm),
        ],
      ],
    );
  }
}

class _PreviewStrip extends StatelessWidget {
  const _PreviewStrip({required this.part});

  final ProductColorPartDraft part;

  @override
  Widget build(BuildContext context) {
    final values = readPercentages(part);
    final fallback = Theme.of(context).dividerColor;
    return ClipRRect(
      borderRadius: context.ui.radius.lg,
      child: SizedBox(
        height: AppComponentSize.large.of(context),
        child: Row(
          children: [
            for (var i = 0; i < part.components.length; i++)
              Expanded(
                flex: values[i] < 1 ? 1 : values[i],
                child: _segment(
                  _nameOf(part.components[i]),
                  values[i],
                  _colorOf(_hexOf(part.components[i])) ?? fallback,
                  _hexOf(part.components[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _segment(String name, int percent, Color background, String? hex) {
    final label = name.isEmpty ? '$percent%' : '$name $percent%';
    return ColoredBox(
      color: background,
      child: percent >= 18
          ? Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: context.ui.spacing.xs),
                child: AppText.raw(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  type: AppTextType.labelSmall,
                  color: _textColorOn(context, hex),
                  weight: FontWeight.w600,
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// One part of the product: optional name, its colors, and an add-color action.
class ProductColorPartCard extends StatelessWidget {
  const ProductColorPartCard({
    super.key,
    required this.parts,
    required this.index,
    required this.references,
    required this.cubit,
    required this.canManage,
    required this.busy,
    required this.onMutate,
    required this.onSuggestName,
    required this.onError,
  });

  final List<ProductColorPartDraft> parts;
  final int index;
  final List<ProductColorReference> references;
  final ProductColorsCubit cubit;
  final bool canManage;
  final bool busy;
  final ValueChanged<VoidCallback> onMutate;
  final VoidCallback onSuggestName;
  final ValueChanged<AppKey> onError;

  bool get _editable => canManage && !busy;

  void _addColor(ProductColorPartDraft part) {
    onMutate(() {
      part.components.add(ProductColorComponentDraft());
      applyPercentages(
        part,
        ProductColorPercentages.equal(part.components.length),
      );
      syncPrimary(parts);
    });
  }

  void _removePart(int partIndex) {
    onMutate(() {
      parts[partIndex].dispose();
      parts.removeAt(partIndex);
      syncPrimary(parts);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final part = parts[index];
    final multi = parts.length > 1;
    return Container(
      padding: EdgeInsets.all(ui.spacing.md),
      decoration: BoxDecoration(
        borderRadius: ui.radius.lg,
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: part.nameController,
                  labelKey: ProductColorsKeys.partNameLabel,
                  enabled: _editable,
                  onChanged: (_) => onMutate(() {}),
                ),
              ),
              if (multi)
                Tooltip(
                  message: ProductColorsKeys.removePart.tr(context: context),
                  child: Semantics(
                    label: ProductColorsKeys.removePart.tr(context: context),
                    button: true,
                    child: AppButton.raw(
                      '',
                      icon: AppIcons.delete,
                      size: AppButtonSize.small,
                      variant: AppButtonVariant.secondary,
                      onPressed: _editable ? () => _removePart(index) : null,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: ui.spacing.sm),
          for (var c = 0; c < part.components.length; c++) ...[
            ProductColorComponentRow(
              parts: parts,
              part: part,
              draft: part.components[c],
              componentIndex: c,
              references: references,
              cubit: cubit,
              canManage: canManage,
              busy: busy,
              onMutate: onMutate,
              onSuggestName: onSuggestName,
              onError: onError,
            ),
            SizedBox(height: ui.spacing.sm),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              ProductColorsKeys.addComponent,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              onPressed: _editable ? () => _addColor(part) : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// One color inside a part: swatch and picker on the first line, share, star
/// and remove on the second. Typing a share rebalances its siblings.
class ProductColorComponentRow extends StatelessWidget {
  const ProductColorComponentRow({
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

  bool get _preserveInactive =>
      draft.reference?.isActive == false &&
      draft.original?.isActive == false &&
      draft.reference?.id == draft.original?.colorId;

  CatalogLookup? get _selected {
    if (draft.reference != null) {
      return CatalogLookup(
        id: draft.reference!.id,
        name: draft.reference!.name,
        code: draft.reference!.code,
      );
    }
    if (draft.original != null) {
      return CatalogLookup(
        id: draft.original!.colorId,
        name: draft.original!.colorName,
      );
    }
    return null;
  }

  void _onPercentChanged(String text) {
    final typed = int.tryParse(text);
    if (typed == null || typed < 1 || part.components.length < 2) {
      onMutate(() {});
      return;
    }
    onMutate(() {
      final next = ProductColorPercentages.rebalance(
        readPercentages(part),
        componentIndex,
        typed,
      );
      applyPercentages(part, next);
    });
  }

  void _makePrimary() {
    onMutate(() {
      for (final currentPart in parts) {
        for (final component in currentPart.components) {
          component.isPrimary = false;
        }
      }
      draft.isPrimary = true;
    });
  }

  void _remove() {
    onMutate(() {
      draft.dispose();
      part.components.removeAt(componentIndex);
      renormalize(part);
      syncPrimary(parts);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final editable = canManage && !busy && !_preserveInactive;
    final inactive =
        draft.reference?.isActive == false ||
        (draft.reference == null && draft.original?.isActive == false);
    final hex = draft.reference?.hex;
    final swatchColor = _colorOf(hex);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (swatchColor != null)
              AppColorSwatch(hex: hex!)
            else
              SizedBox.square(
                dimension: AppComponentSize.small.of(context),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            SizedBox(width: ui.spacing.sm),
            Expanded(child: _buildPicker(context)),
          ],
        ),
        SizedBox(height: ui.spacing.xs),
        Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: draft.percentageController,
                labelKey: ProductColorsKeys.percentageLabel,
                enabled: editable,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textDirection: TextDirection.ltr,
                onChanged: _onPercentChanged,
              ),
            ),
            Tooltip(
              message: ProductColorsKeys.makePrimary.tr(context: context),
              child: Semantics(
                label: ProductColorsKeys.makePrimary.tr(context: context),
                button: true,
                child: AppButton.raw(
                  '',
                  icon: draft.isPrimary ? AppIcons.star : AppIcons.starOutline,
                  size: AppButtonSize.small,
                  variant: draft.isPrimary
                      ? AppButtonVariant.primary
                      : AppButtonVariant.secondary,
                  onPressed: editable && !draft.isPrimary ? _makePrimary : null,
                ),
              ),
            ),
            if (part.components.length > 1)
              Tooltip(
                message: ProductColorsKeys.removeComponent.tr(context: context),
                child: Semantics(
                  label: ProductColorsKeys.removeComponent.tr(context: context),
                  button: true,
                  child: AppButton.raw(
                    '',
                    icon: AppIcons.close,
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.secondary,
                    onPressed: canManage && !busy ? _remove : null,
                  ),
                ),
              ),
          ],
        ),
        if (draft.reference?.code != null && draft.reference!.code!.isNotEmpty)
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
        if (inactive) ...[
          AppText(ProductColorsKeys.inactive, type: AppTextType.labelSmall),
          if (_preserveInactive)
            AppText(
              ProductColorsKeys.inactivePreserved,
              type: AppTextType.bodySmall,
            ),
        ],
      ],
    );
  }

  Widget _buildPicker(BuildContext context) {
    final preserveInactive = _preserveInactive;
    final selected = _selected;
    final launcher = sl.isRegistered<QuickCreateLauncher>()
        ? sl<QuickCreateLauncher>()
        : null;
    final quickAddEnabled = canManage && !busy && launcher != null;
    return AppEntityPicker<int>(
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
      label: ProductColorsKeys.referenceColorLabel.tr(context: context),
      hint: ProductColorsKeys.referenceColorLabel.tr(context: context),
      enabled: canManage && !busy,
      clearable: true,
      canQuickAdd: quickAddEnabled,
      quickAdd: quickAddEnabled
          ? AppEntityQuickAdd<int>(
              label: ProductColorsKeys.addReferenceColor.tr(context: context),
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
              label: ProductColorsKeys.withCode.tr(context: context),
              matches: (option) => option.code?.trim().isNotEmpty ?? false,
            ),
            AppEntityFilterValue<int>(
              id: 'without_code',
              label: ProductColorsKeys.withoutCode.tr(context: context),
              matches: (option) => option.code?.trim().isNotEmpty != true,
            ),
          ],
        ),
        AppEntityFilter<int>(
          id: 'color_status',
          label: ProductColorsKeys.statusFilter.tr(context: context),
          values: [
            AppEntityFilterValue<int>(
              id: 'active',
              label: ProductColorsKeys.active.tr(context: context),
              matches: (option) => option.isActive,
            ),
            AppEntityFilterValue<int>(
              id: 'inactive',
              label: ProductColorsKeys.inactive.tr(context: context),
              matches: (option) => !option.isActive,
            ),
          ],
        ),
      ],
      sorts: [
        AppEntitySort<int>(
          id: 'color_name',
          label: ProductColorsKeys.sortName.tr(context: context),
          compare: (a, b) =>
              a.label.toLowerCase().compareTo(b.label.toLowerCase()),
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
    );
  }
}
