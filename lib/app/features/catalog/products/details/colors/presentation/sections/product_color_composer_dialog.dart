import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_name_suggester.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_parts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_draft_builder.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_editor_drafts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_issue_key.dart';

/// Redesigned color editor. Keeps the same constructor as the previous dialog,
/// so the callers in product_blocks.dart only change their class name.
class ProductColorComposerDialog extends StatefulWidget {
  const ProductColorComposerDialog({
    super.key,
    required this.cubit,
    required this.canManage,
    this.initial,
    this.template,
    this.composite = false,
  });

  final ProductColorsCubit cubit;
  final bool canManage;

  /// Existing color being edited. Null when creating.
  final ProductColor? initial;

  /// Existing color to copy from. Creates a new color with the same parts,
  /// colors and percentages, which the user then changes.
  final ProductColor? template;

  final bool composite;

  @override
  State<ProductColorComposerDialog> createState() =>
      _ProductColorComposerDialogState();
}

class _ProductColorComposerDialogState
    extends State<ProductColorComposerDialog> {
  late final TextEditingController _nameController;
  late final List<ProductColorPartDraft> _parts;
  late final bool _editing;
  late final String? _tempId;
  bool _dirty = false;
  bool _busy = false;
  AppKey? _errorKey;
  String? _lastSuggestedName;
  bool _seededCopyName = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final source = initial ?? widget.template;
    _editing = initial != null;
    _tempId =
        initial?.tempId ??
        (initial == null ? widget.cubit.createTempId() : null);
    _nameController = TextEditingController(text: initial?.name ?? '');
    _parts = source == null
        ? [
            ProductColorPartDraft(
              components: widget.composite
                  ? [
                      ProductColorComponentDraft(
                        percentage: 50,
                        isPrimary: true,
                      ),
                      ProductColorComponentDraft(percentage: 50),
                    ]
                  : [ProductColorComponentDraft(isPrimary: true)],
            ),
          ]
        : [
            for (final part in source.parts)
              ProductColorPartDraft(
                name: part.partName,
                components: [
                  for (final component in part.components)
                    _draftFrom(component, asCopy: widget.template != null),
                ],
              ),
          ];
  }

  ProductColorComponentDraft _draftFrom(
    ProductColorComponent component, {
    required bool asCopy,
  }) {
    final draft = ProductColorComponentDraft.fromComponent(
      component,
      widget.cubit.state.references,
    );
    // A copy is a new link, so historical inactive preservation does not apply.
    if (asCopy) draft.original = null;
    return draft;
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
    if (!mounted) return;
    setState(() {
      mutation();
      syncPrimary(_parts);
      _dirty = true;
      _errorKey = null;
    });
  }

  void _setError(AppKey key) {
    if (!mounted) return;
    setState(() => _errorKey = key);
  }

  void _suggestName() {
    if (!mounted) return;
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

  void _addPart() {
    _mutate(
      () => _parts.add(
        ProductColorPartDraft(components: [ProductColorComponentDraft()]),
      ),
    );
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    final color = buildProductColorDraft(
      name: _nameController.text.trim(),
      tempId: _tempId,
      sortOrder: widget.initial?.sortOrder ?? widget.cubit.state.colors.length,
      parts: _parts,
      initialId: widget.initial?.id,
    );
    final issues = const ProductColorValidator().validate(color);
    final duplicateName = widget.cubit.state.colors.any(
      (existing) =>
          existing.name.trim() == color.name.trim() &&
          existing.id != widget.initial?.id &&
          existing.tempId != widget.initial?.tempId,
    );
    if (issues.isNotEmpty || duplicateName) {
      setState(() {
        _busy = false;
        _errorKey = duplicateName
            ? ProductColorsKeys.nameDuplicate
            : productColorIssueKey(issues.first.code);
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final template = widget.template;
    if (_seededCopyName || template == null) return;
    _seededCopyName = true;
    final suffix = ProductColorsKeys.copyNameSuffix.tr(context: context);
    _nameController.text = '${template.name} ($suffix)';
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final references = widget.cubit.state.references;
    final composite = _parts.length > 1 || _parts.first.components.length > 1;
    return AppFormDialog(
      titleKey: _editing
          ? ProductColorsKeys.editColorTitle
          : ProductColorsKeys.addColorTitle,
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
          padding: EdgeInsets.all(ui.spacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _nameController,
                labelKey: ProductColorsKeys.nameLabel,
                enabled: widget.canManage && !_busy,
                onChanged: (_) => _markDirty(),
              ),
              SizedBox(height: ui.spacing.md),
              if (composite) ...[
                ProductColorPreviewBar(parts: _parts),
                SizedBox(height: ui.spacing.md),
              ],
              for (var p = 0; p < _parts.length; p++) ...[
                ProductColorPartCard(
                  parts: _parts,
                  index: p,
                  references: references,
                  cubit: widget.cubit,
                  canManage: widget.canManage,
                  busy: _busy,
                  onMutate: _mutate,
                  onSuggestName: _suggestName,
                  onError: _setError,
                ),
                SizedBox(height: ui.spacing.md),
              ],
              if (widget.canManage)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    ProductColorsKeys.addPart,
                    variant: AppButtonVariant.secondary,
                    onPressed: _busy ? null : _addPart,
                  ),
                ),
              SizedBox(height: ui.spacing.sm),
              AppText(
                composite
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
}
