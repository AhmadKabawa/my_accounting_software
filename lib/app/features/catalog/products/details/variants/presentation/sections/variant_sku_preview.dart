import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_preview_snapshot_store.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/domain/product_sku_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/localization/product_basic_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_header_access.dart';
import 'package:accounting_software/app/features/catalog/products/details/basic/presentation/cubit/product_header_state.dart';

class VariantsBlock extends StatefulWidget {
  const VariantsBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<VariantsBlock> createState() => _VariantsBlockState();
}

class _VariantsBlockState extends State<VariantsBlock> {
  late final _header = ensureProductDetailsHeader(widget.scope);
  final _draft = ProductSkuDraft();
  final _manual = TextEditingController();
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  StreamSubscription<ProductPreviewSlice>? _previewSubscription;
  String _slug = '';

  @override
  void initState() {
    super.initState();
    _headerSubscription = _header.stream.listen(_syncHeader);
    _previewSubscription = widget.scope.previewHub?.stream.listen(_syncPreview);
    _syncHeader(_header.state, notify: false);
    final snapshots = context.read<ProductPreviewSnapshotStore>();
    _syncPreview(snapshots.latest<ColorsPreviewSlice>(), notify: false);
    _syncPreview(snapshots.latest<SizesPreviewSlice>(), notify: false);
  }

  void _syncHeader(ProductHeaderState state, {bool notify = true}) {
    _draft.updateParts(modelCode: state.modelCode);
    _slug = state.slug;
    _syncManualController();
    if (notify && mounted) setState(() {});
  }

  void _syncPreview(ProductPreviewSlice? slice, {bool notify = true}) {
    if (slice is ColorsPreviewSlice) {
      _draft.updateParts(colorCode: _colorCode(slice.values));
    } else if (slice is SizesPreviewSlice) {
      _draft.updateParts(sizeCode: _sizeCode(slice.values));
    } else {
      return;
    }
    _syncManualController();
    if (notify && mounted) setState(() {});
  }

  String _colorCode(List<Map<String, Object?>> colors) {
    if (colors.isEmpty) return '';
    final parts = colors.first['parts'];
    if (parts is! List) return '';
    final codes = <String>[];
    for (final part in parts) {
      if (part is! Map) continue;
      final components = part['components'];
      if (components is! List) continue;
      final partCodes = <String>[];
      for (final component in components) {
        if (component is! Map) continue;
        final code = component['code']?.toString().trim() ?? '';
        if (code.isNotEmpty) partCodes.add(code);
      }
      if (partCodes.isNotEmpty) codes.add(partCodes.join());
    }
    return codes.join();
  }

  String _sizeCode(List<Map<String, Object?>> sizes) {
    if (sizes.isEmpty) return '';
    return sizes.first['code']?.toString() ?? '';
  }

  void _syncManualController() {
    if (_draft.hasManualOverride || _manual.text == _draft.generatedSku) return;
    _manual.value = TextEditingValue(
      text: _draft.generatedSku,
      selection: TextSelection.collapsed(offset: _draft.generatedSku.length),
    );
  }

  void _updateManualSku(String value) {
    _draft.updateManualSku(value);
    _syncManualController();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.scope.readOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(ProductVariantsKeys.skuPreview, type: AppTextType.titleSmall),
        SizedBox(height: context.ui.spacing.xs),
        Directionality(
          textDirection: TextDirection.ltr,
          child: AppText.raw(_draft.manualSku, type: AppTextType.titleMedium),
        ),
        SizedBox(height: context.ui.spacing.md),
        AppTextField(
          controller: _manual,
          enabled: !readOnly,
          labelKey: ProductVariantsKeys.manualSku,
          textDirection: TextDirection.ltr,
          onChanged: _updateManualSku,
        ),
        SizedBox(height: context.ui.spacing.sm),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: AppText(ProductVariantsKeys.advanced),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppText(ProductBasicKeys.slugLabel),
            ),
            SizedBox(height: context.ui.spacing.xs),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppText.raw(_slug, type: AppTextType.codeMono),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _headerSubscription?.cancel();
    _previewSubscription?.cancel();
    _manual.dispose();
    super.dispose();
  }
}
