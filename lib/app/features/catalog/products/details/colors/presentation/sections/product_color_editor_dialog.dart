import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_color_swatch/app_color_swatch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/foundation/quick_create/quick_create_launcher.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_searchable_dropdown/searchable_dropdown.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/repositories/product_color_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_name_suggester.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/quick_add/product_color_quick_add_coordinator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';

class ProductColorEditorDialog extends StatefulWidget {
  const ProductColorEditorDialog({
    super.key,
    required this.cubit,
    required this.canManage,
    this.initial,
    this.composite = false,
  });

  final ProductColorsCubit cubit;
  final bool canManage;
  final ProductColor? initial;
  final bool composite;

  @override
  State<ProductColorEditorDialog> createState() => _ProductColorEditorDialogState();
}

class _ProductColorEditorDialogState extends State<ProductColorEditorDialog> {
  late final TextEditingController _nameController;
  late final List<_PartDraft> _parts;
  late final bool _editing;
  late final String? _tempId;
  bool _dirty = false;
  bool _busy = false;
  AppKey? _errorKey;
  String? _lastSuggestedName;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _editing = initial != null;
    _tempId = initial?.tempId ?? (initial == null ? widget.cubit.createTempId() : null);
    _nameController = TextEditingController(text: initial?.name ?? '');
    _parts = initial == null
        ? [_PartDraft(components: [_ComponentDraft()])]
        : [
            for (final part in initial.parts)
              _PartDraft(
                name: part.partName,
                components: [
                  for (final component in part.components)
                    _ComponentDraft.fromComponent(component, widget.cubit.state.references),
                ],
              ),
          ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    for (final part in _parts) {
      part.dispose();
    }
    super.dispose();
  }

  void _markDirty() {
    setState(() {
      _dirty = true;
      _errorKey = null;
    });
  }

  void _suggestName() {
    final suggestion = const ProductColorNameSuggester().suggest(
      currentName: _nameController.text,
      previousSuggestion: _lastSuggestedName,
      referenceNames: [
        for (final part in _parts)
          for (final component in part.components)
            if (component.reference != null) component.reference!.name,
      ],
    );
    if (suggestion == null) return;
    _nameController.text = suggestion;
    _lastSuggestedName = suggestion;
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    final color = _buildColor();
    final issues = const ProductColorValidator().validate(color);
    final duplicateName = widget.cubit.state.colors.any((existing) =>
        existing.name.trim() == color.name.trim() &&
        existing.id != widget.initial?.id &&
        existing.tempId != widget.initial?.tempId);
    if (issues.isNotEmpty || duplicateName) {
      setState(() {
        _busy = false;
        _errorKey = duplicateName
            ? ProductColorsKeys.nameDuplicate
            : _keyFor(issues.first.code);
      });
      return;
    }
    if (widget.initial == null) {
      widget.cubit.add(color);
    } else {
      widget.cubit.update(color);
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  ProductColor _buildColor() {
    var componentOrder = 0;
    return ProductColor(
      id: widget.initial?.id,
      tempId: _tempId,
      name: _nameController.text.trim(),
      sortOrder: widget.initial?.sortOrder ?? widget.cubit.state.colors.length,
      parts: List.unmodifiable([
        for (final part in _parts)
          ProductColorPart(
            partName: part.nameController.text.trim().isEmpty
                ? null
                : part.nameController.text.trim(),
            components: List.unmodifiable([
              for (final component in part.components)
                _componentValue(component, componentOrder++),
            ]),
          ),
      ]),
    );
  }

  ProductColorComponent _componentValue(_ComponentDraft draft, int index) {
    final reference = draft.reference;
    return ProductColorComponent(
      colorId: reference?.id ?? draft.original?.colorId ?? 0,
      colorName: reference?.name ?? draft.original?.colorName ?? '',
      code: reference?.code ?? draft.original?.code,
      percentage: int.tryParse(draft.percentageController.text.trim()) ?? 0,
      isPrimary: draft.isPrimary,
      sortOrder: index,
      isActive: reference?.isActive ?? false,
      hex: reference?.hex ?? draft.original?.hex,
      persistedColorId: reference?.id == draft.original?.colorId
          ? draft.original?.persistedColorId ?? draft.original?.colorId
          : null,
    );
  }

  AppKey _keyFor(ProductColorIssueCode code) => switch (code) {
    ProductColorIssueCode.emptyName => ProductColorsKeys.nameRequired,
    ProductColorIssueCode.missingReferenceColor => ProductColorsKeys.referenceRequired,
    ProductColorIssueCode.emptyParts => ProductColorsKeys.partRequired,
    ProductColorIssueCode.unnamedPart => ProductColorsKeys.partNameRequired,
    ProductColorIssueCode.duplicatePartName => ProductColorsKeys.partNameDuplicate,
    ProductColorIssueCode.emptyComponents => ProductColorsKeys.componentRequired,
    ProductColorIssueCode.invalidPercentage => ProductColorsKeys.percentageInvalid,
    ProductColorIssueCode.percentagesDoNotTotalOneHundred => ProductColorsKeys.percentageTotalInvalid,
    ProductColorIssueCode.duplicateComponent => ProductColorsKeys.componentDuplicate,
    ProductColorIssueCode.inactiveColor => ProductColorsKeys.inactiveColor,
    ProductColorIssueCode.multiplePrimaryComponents => ProductColorsKeys.primaryInvalid,
  };

  @override
  Widget build(BuildContext context) => AppFormDialog(
          titleKey: _editing ? ProductColorsKeys.editColorTitle : ProductColorsKeys.addColorTitle,
          subtitleKey: widget.initial == null
              ? ProductColorsKeys.addColorDescription
              : ProductColorsKeys.composition,
          isEditing: _editing,
          dirty: _dirty,
          busy: _busy,
          errorKey: _errorKey,
          saveEnabled: widget.canManage && !_busy,
          saveLabelKey: ProductColorsKeys.save,
          cancelLabelKey: ProductColorsKeys.cancel,
          onSave: _save,
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(context.ui.spacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _nameController,
                    labelKey: ProductColorsKeys.nameLabel,
                    enabled: widget.canManage && !_busy,
                    onChanged: (_) => _markDirty(),
                  ),
                  SizedBox(height: context.ui.spacing.md),
                  for (var partIndex = 0; partIndex < _parts.length; partIndex++)
                    _buildPart(context, widget.cubit.state.references, partIndex),
                  if (widget.canManage)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AppButton(
                        ProductColorsKeys.addPart,
                        variant: AppButtonVariant.secondary,
                        onPressed: _busy
                            ? null
                            : () {
                                setState(() {
                                  _parts.add(_PartDraft(components: [_ComponentDraft()]));
                                  _dirty = true;
                                });
                              },
                      ),
                    ),
                  SizedBox(height: context.ui.spacing.sm),
                  AppText(
                    _parts.length > 1
                        ? ProductColorsKeys.compositeColorHint
                        : ProductColorsKeys.simpleColorHint,
                    type: AppTextType.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );

  Widget _buildPart(
    BuildContext context,
    List<ProductColorReference> references,
    int partIndex,
  ) {
    final part = _parts[partIndex];
    return Card(
      child: Padding(
        padding: EdgeInsets.all(context.ui.spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_parts.length > 1 || part.nameController.text.isNotEmpty)
              AppTextField(
                controller: part.nameController,
                labelKey: ProductColorsKeys.partNameLabel,
                enabled: widget.canManage && !_busy,
                onChanged: (_) => _markDirty(),
              ),
            for (var index = 0; index < part.components.length; index++)
              _buildComponent(context, references, partIndex, index),
            Wrap(
              spacing: context.ui.spacing.sm,
              runSpacing: context.ui.spacing.xs,
              children: [
                AppButton(
                  ProductColorsKeys.addComponent,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.small,
                  onPressed: widget.canManage && !_busy
                      ? () {
                          setState(() {
                            part.components.add(_ComponentDraft());
                            _dirty = true;
                          });
                        }
                      : null,
                ),
                if (_parts.length > 1)
                  AppButton(
                    ProductColorsKeys.removePart,
                    variant: AppButtonVariant.secondary,
                    size: AppButtonSize.small,
                    onPressed: widget.canManage && !_busy
                        ? () {
                            setState(() {
                              part.dispose();
                              _parts.removeAt(partIndex);
                              _dirty = true;
                            });
                          }
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComponent(
    BuildContext context,
    List<ProductColorReference> references,
    int partIndex,
    int componentIndex,
  ) {
    final part = _parts[partIndex];
    final draft = part.components[componentIndex];
    final preserveInactive = draft.reference?.isActive == false &&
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
    final options = [
      for (final reference in references)
        CatalogLookup(
          id: reference.id,
          name: reference.name,
          code: reference.code,
        ),
      if (selected != null && !references.any((item) => item.id == selected.id))
        selected,
    ];
    final launcher = sl.isRegistered<QuickCreateLauncher>()
        ? sl<QuickCreateLauncher>()
        : null;
    final WidgetBuilder? quickAdd = widget.canManage
        ? (buttonContext) => AppButton(
            ProductColorsKeys.addReferenceColor,
            variant: AppButtonVariant.outlined,
            size: AppButtonSize.small,
            onPressed: _busy
                ? null
                : () async {
                    final coordinator = ProductColorQuickAddCoordinator(
                      canManage: widget.canManage,
                      launcher: launcher,
                      openOwnerRoute: () async {
                        await buttonContext.push<void>('/catalog/colors');
                      },
                      refreshAfterReturn: widget.cubit.refreshReferences,
                    );
                    final id = await coordinator.add();
                    if (!mounted) return;
                    final refreshFailure = widget.cubit.state.failure;
                    if (refreshFailure != null) {
                      setState(() {
                        _errorKey = refreshFailure.statusCode == 403
                            ? ProductColorsKeys.permissionDenied
                            : refreshFailure.messageKey;
                      });
                      return;
                    }
                    if (id == null) {
                      setState(() {});
                      return;
                    }
                    ProductColorReference? added;
                    for (final reference in widget.cubit.state.references) {
                      if (reference.id == id) {
                        added = reference;
                        break;
                      }
                    }
                    if (added != null) {
                      setState(() {
                        draft.reference = added;
                        _dirty = true;
                        _suggestName();
                      });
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
                  enabled: widget.canManage && !_busy,
                  onChanged: (value) {
                    setState(() {
                      if (value == null) {
                        draft.reference = null;
                        draft.original = null;
                      } else {
                        for (final reference in widget.cubit.state.references) {
                          if (reference.id == value.id) {
                            draft.reference = reference;
                            break;
                          }
                        }
                      }
                      _dirty = true;
                      _suggestName();
                    });
                  },
                  onAddNew: quickAdd,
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: draft.percentageController,
                labelKey: ProductColorsKeys.percentageLabel,
                enabled: widget.canManage && !_busy && !preserveInactive,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textDirection: TextDirection.ltr,
                onChanged: (_) => _markDirty(),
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
                    onPressed: widget.canManage && !_busy && !preserveInactive && !draft.isPrimary
                        ? () {
                            setState(() {
                              for (final currentPart in _parts) {
                                for (final component in currentPart.components) {
                                  component.isPrimary = false;
                                }
                              }
                              draft.isPrimary = true;
                              _dirty = true;
                            });
                          }
                        : null,
                  ),
                  if (part.components.length > 1)
                    AppButton(
                      ProductColorsKeys.removeComponent,
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.small,
                      onPressed: widget.canManage && !_busy
                          ? () {
                              setState(() {
                                draft.dispose();
                                part.components.removeAt(componentIndex);
                                _dirty = true;
                              });
                            }
                          : null,
                    ),
                ],
              ),
            ],
          ),
          if (draft.reference?.isActive == false ||
              (draft.reference == null && draft.original?.isActive == false)) ...[
            AppText(
              ProductColorsKeys.inactive,
              type: AppTextType.labelSmall,
              color: context.ui.theme.semanticColors.warning,
            ),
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

class _PartDraft {
  _PartDraft({String? name, required this.components})
      : nameController = TextEditingController(text: name ?? '');

  final TextEditingController nameController;
  final List<_ComponentDraft> components;

  void dispose() {
    nameController.dispose();
    for (final component in components) {
      component.dispose();
    }
  }
}

class _ComponentDraft {
  _ComponentDraft({
    this.reference,
    this.original,
    this.isPrimary = false,
    int percentage = 100,
  }) : percentageController = TextEditingController(text: '$percentage');

  factory _ComponentDraft.fromComponent(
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
    return _ComponentDraft(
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
