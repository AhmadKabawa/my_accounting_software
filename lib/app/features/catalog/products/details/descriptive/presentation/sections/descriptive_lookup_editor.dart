import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_switch/app_switch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/descriptive/presentation/localization/descriptive_keys.dart';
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
              api: sl<IApiClient>(),
            ),
          )
          as ProductDescriptiveSection;

  final Map<CatalogLookupKind, LookupPickerCubit> _pickers = {};
  final Map<int, TextEditingController> _percentageControllers = {};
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
    for (final kind in widget.kinds) {
      final cubit = sl<LookupPickerCubit>(
        param: CatalogLookupPickerParams(
          kind,
          selectedIds: _section.idsFor(kind).toSet(),
        ),
      );
      _pickers[kind] = cubit;
      await cubit.load();
      if (!mounted) {
        await cubit.close();
        return;
      }
    }
    _syncPercentageControllers();
    setState(() {
      _preparing = false;
      _preparationFailed = false;
    });
  }

  void _onSectionChanged() {
    if (!mounted) return;
    _syncPercentageControllers();
    setState(() {});
  }

  void _syncPercentageControllers() {
    if (!widget.materialComposition) return;
    final selected = _section.idsFor(CatalogLookupKind.materials).toSet();
    final removed = _percentageControllers.keys
        .where((id) => !selected.contains(id))
        .toList(growable: false);
    for (final id in removed) {
      _percentageControllers.remove(id)?.dispose();
    }
    for (final id in selected) {
      _percentageControllers.putIfAbsent(id, () {
        final controller = TextEditingController(
          text: _section.materialPercentages[id] ?? '',
        );
        return controller;
      });
    }
    for (final entry in _percentageControllers.entries) {
      final value = _section.materialPercentages[entry.key] ?? '';
      if (entry.value.text != value) {
        entry.value.value = TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        );
      }
    }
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final kind in widget.kinds) ...[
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
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
        if (widget.materialComposition) ...[
          _buildComposition(context),
          _buildFabricPrimaries(context),
        ],
      ],
    );
  }

  Widget _buildComposition(BuildContext context) {
    final materials = _section.idsFor(CatalogLookupKind.materials);
    if (materials.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in materials) ...[
          AppText.raw(
            _pickers[CatalogLookupKind.materials]!.resolve(id)?.name ??
                'Material #$id',
            type: AppTextType.labelMedium,
          ),
          SizedBox(height: context.ui.spacing.xs),
          AppTextField(
            controller: _percentageControllers[id]!,
            labelKey: ProductDescriptiveKeys.materialPercentageLabel,
            enabled: !widget.scope.readOnly,
            readOnly: widget.scope.readOnly,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: (value) =>
                _section.updateMaterialPercentage(id, value),
          ),
          SizedBox(height: context.ui.spacing.xs),
          AppSwitch(
            value: _section.primaryMaterials.contains(id),
            labelKey: ProductDescriptiveKeys.primaryMaterialLabel,
            onChanged: widget.scope.readOnly
                ? null
                : (value) => _section.setPrimaryMaterial(id, value),
          ),
          SizedBox(height: context.ui.spacing.md),
        ],
      ],
    );
  }

  Widget _buildFabricPrimaries(BuildContext context) {
    final fabrics = _section.idsFor(CatalogLookupKind.fabricTypes);
    if (fabrics.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final id in fabrics)
          AppSwitch(
            value: _section.primaryFabrics.contains(id),
            labelKey: ProductDescriptiveKeys.primaryFabricLabel,
            onChanged: widget.scope.readOnly
                ? null
                : (value) => _section.setPrimaryFabric(id, value),
          ),
      ],
    );
  }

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
    for (final controller in _percentageControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
