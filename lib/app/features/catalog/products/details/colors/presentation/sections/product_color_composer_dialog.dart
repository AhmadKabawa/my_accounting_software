import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/entities/product_color.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_name_suggester.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/domain/services/product_color_validator.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/localization/colors_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_parts.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/sections/product_color_composer_form_content.dart';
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
  Widget build(BuildContext context) => ProductColorComposerFormContent(
    editing: _editing,
    isNew: widget.initial == null,
    dirty: _dirty,
    busy: _busy,
    canManage: widget.canManage,
    errorKey: _errorKey,
    nameController: _nameController,
    parts: _parts,
    cubit: widget.cubit,
    onSave: _save,
    onMarkDirty: _markDirty,
    onMutate: _mutate,
    onSuggestName: _suggestName,
    onError: _setError,
    onAddPart: _addPart,
    lockRemoval: widget.initial != null && widget.cubit.isUsed(widget.initial!),
  );
}
