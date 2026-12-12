import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_card/app_card.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/domain/repositories/product_descriptive_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/descriptive_material_composition_fields.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/sections/product_descriptive_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/cubit/lookup_picker_params.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_spec.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_field_specs.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/lookup_picker_field.dart';
import 'package:accounting_software/app/features/catalog/products/domain/entities/catalog_lookup.dart';

class DescriptiveLookupEditor extends StatefulWidget {
  const DescriptiveLookupEditor({
    super.key,
    required this.scope,
    required this.kinds,
    this.materialComposition = false,
  });

  final ProductDetailsScope scope;
  final List<CatalogLookupKind> kinds;
  final bool materialComposition;

  @override
  State<DescriptiveLookupEditor> createState() =>
      _DescriptiveLookupEditorState();
}

class _DescriptiveLookupEditorState extends State<DescriptiveLookupEditor> {
  late final ProductDescriptiveSection _section =
      widget.scope.ensure(
            ProductSectionKey.descriptive,
            () => ProductDescriptiveSection(
              productId: widget.scope.productId ?? 0,
              repository: sl<ProductDescriptiveRepository>(),
            ),
          )
          as ProductDescriptiveSection;

  final Map<CatalogLookupKind, LookupPickerCubit> _pickers = {};
  bool _preparing = true;
  bool _preparationFailed = false;

  @override
  void initState() {
    super.initState();
    _section.addListener(_onSectionChanged);
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    await _section.load();
    if (!mounted) return;
    if (_section.failure != null) {
      setState(() {
        _preparing = false;
        _preparationFailed = true;
      });
      return;
    }
    final entries = <MapEntry<CatalogLookupKind, LookupPickerCubit>>[];
    for (final kind in widget.kinds) {
      final selectedIds = _section.idsFor(kind);
      final cubit = sl<LookupPickerCubit>(
        param1: CatalogLookupPickerParams(
          kind,
          selectedIds: selectedIds.toSet(),
        ),
      );
      _pickers[kind] = cubit;
      entries.add(MapEntry(kind, cubit));
    }
    await Future.wait(entries.map((entry) => entry.value.load()));
    if (!mounted) {
      for (final entry in entries) {
        await entry.value.close();
      }
      return;
    }
    await Future.wait([
      for (final entry in entries)
        for (final id in _section.idsFor(entry.key))
          if (entry.value.resolve(id) == null) entry.value.loadById(id),
    ]);
    setState(() {
      _preparing = false;
      _preparationFailed = false;
    });
  }

  void _onSectionChanged() {
    if (!mounted) return;
    if (!_section.loading &&
        _section.failure == null &&
        _pickers.isEmpty &&
        !_preparing) {
      _preparing = true;
      unawaited(_prepare());
    }
    setState(() {});
  }

  Future<void> _retry() async {
    setState(() {
      _preparing = true;
      _preparationFailed = false;
    });
    await _section.load();
    if (!mounted) return;
    if (_section.failure != null) {
      setState(() {
        _preparing = false;
        _preparationFailed = true;
      });
      return;
    }
    for (final cubit in _pickers.values) {
      await cubit.close();
    }
    _pickers.clear();
    await _prepare();
  }

  @override
  Widget build(BuildContext context) {
    if (_preparing) return const AppSkeleton.tableRow(columns: 2);
    if (_preparationFailed || _section.failure != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InlineBanner(
            messageKey: ProductDescriptiveKeys.loadFailed,
            variant: InlineBannerVariant.error,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton(
              TemplateKeys.retry,
              variant: AppButtonVariant.text,
              onPressed: _retry,
            ),
          ),
        ],
      );
    }

    if (widget.materialComposition) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final kind in widget.kinds) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppText(
                    kind == CatalogLookupKind.materials
                        ? ProductDescriptiveKeys.materialsTitle
                        : ProductDescriptiveKeys.fabricsTitle,
                    type: AppTextType.titleSmall,
                  ),
                  SizedBox(height: context.ui.spacing.xs),
                  AppText(
                    kind == CatalogLookupKind.materials
                        ? ProductDescriptiveKeys.materialsDescription
                        : ProductDescriptiveKeys.fabricsDescription,
                    type: AppTextType.bodySmall,
                  ),
                  SizedBox(height: context.ui.spacing.md),
                  _picker(context, kind),
                  SizedBox(height: context.ui.spacing.sm),
                  DescriptiveMaterialCompositionFields(
                    section: _section,
                    materialPicker: _pickers[CatalogLookupKind.materials],
                    fabricPicker: _pickers[CatalogLookupKind.fabricTypes],
                    readOnly: widget.scope.readOnly,
                    showMaterials: kind == CatalogLookupKind.materials,
                    showFabrics: kind == CatalogLookupKind.fabricTypes,
                  ),
                ],
              ),
            ),
            SizedBox(height: context.ui.spacing.md),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final kind in widget.kinds) ...[
          _picker(context, kind),
          SizedBox(height: context.ui.spacing.md),
        ],
      ],
    );
  }

  Widget _picker(BuildContext context, CatalogLookupKind kind) =>
      LookupPickerField(
        spec: _specFor(kind).copyWith(
          selectionMode: LookupFieldSelectionMode.multi,
        ),
        cubit: _pickers[kind]!,
        value: _section.idsFor(kind),
        readOnly: widget.scope.readOnly,
        enabled: !widget.scope.readOnly,
        onChanged: (ids) {
          _section.updateLookup(kind, ids);
          _pickers[kind]!.setSelected(ids.toSet());
        },
      );

  LookupFieldSpec _specFor(CatalogLookupKind kind) => switch (kind) {
    CatalogLookupKind.ageGroups => LookupFieldSpecs.ageGroups,
    CatalogLookupKind.seasons => LookupFieldSpecs.seasons,
    CatalogLookupKind.collections => LookupFieldSpecs.collections,
    CatalogLookupKind.sports => LookupFieldSpecs.sports,
    CatalogLookupKind.tags => LookupFieldSpecs.tags,
    CatalogLookupKind.materials => LookupFieldSpecs.materials,
    CatalogLookupKind.fabricTypes => LookupFieldSpecs.fabricTypes,
    CatalogLookupKind.careInstructions => LookupFieldSpecs.careInstructions,
    _ => throw ArgumentError.value(kind, 'kind'),
  };

  @override
  void dispose() {
    _section.removeListener(_onSectionChanged);
    for (final cubit in _pickers.values) {
      unawaited(cubit.close());
    }
    super.dispose();
  }
}
