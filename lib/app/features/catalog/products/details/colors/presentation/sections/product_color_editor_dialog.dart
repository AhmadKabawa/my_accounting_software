import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_name_suggester.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_composition.dart';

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
  late final List<ProductColorPartDraft> _parts;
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
        ? [ProductColorPartDraft(components: [ProductColorComponentDraft()])]
        : [
            for (final part in initial.parts)
              ProductColorPartDraft(
                name: part.partName,
                components: [
                  for (final component in part.components)
                    ProductColorComponentDraft.fromComponent(
                      component,
                      widget.cubit.state.references,
                    ),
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

  void _mutate(VoidCallback mutation) {
    setState(() {
      mutation();
      _dirty = true;
      _errorKey = null;
    });
  }

  void _setError(AppKey key) {
    if (!mounted) return;
    setState(() => _errorKey = key);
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

  ProductColorComponent _componentValue(ProductColorComponentDraft draft, int index) {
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
            ProductColorEditorComposition(
              parts: _parts,
              references: widget.cubit.state.references,
              cubit: widget.cubit,
              canManage: widget.canManage,
              busy: _busy,
              onMutate: _mutate,
              onSuggestName: _suggestName,
              onError: _setError,
            ),
            if (widget.canManage)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductColorsKeys.addPart,
                  variant: AppButtonVariant.secondary,
                  onPressed: _busy
                      ? null
                      : () => _mutate(
                          () => _parts.add(
                            ProductColorPartDraft(
                              components: [ProductColorComponentDraft()],
                            ),
                          ),
                        ),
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
}
