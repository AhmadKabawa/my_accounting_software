import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/domain/sku_generator.dart';
import 'package:accounting_software/app/features/catalog/products/details/variants/presentation/localization/variants_keys.dart';
import 'package:accounting_software/app/features/catalog/products/presentation/product_details_header_access.dart';

class VariantsBlock extends StatefulWidget {
  const VariantsBlock({super.key, required this.scope});

  final ProductDetailsScope scope;

  @override
  State<VariantsBlock> createState() => _VariantsBlockState();
}

class _VariantsBlockState extends State<VariantsBlock> {
  late final _header = ensureProductDetailsHeader(widget.scope);
  final _model = TextEditingController();
  final _color = TextEditingController();
  final _size = TextEditingController();
  final _manual = TextEditingController();
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  bool _manualOverride = false;

  @override
  void initState() {
    super.initState();
    _headerSubscription = _header.stream.listen(_sync);
    _sync(_header.state);
  }

  void _sync(ProductHeaderState state) {
    if (_model.text == state.modelCode) return;
    _model.text = state.modelCode;
    if (!_manualOverride) _manual.text = _preview;
    if (mounted) setState(() {});
  }

  String get _preview => ProductSkuGenerator.generate(
    modelCode: _model.text,
    colorCode: _color.text,
    sizeCode: _size.text,
  );

  void _refreshGeneratedSku() {
    if (!_manualOverride) _manual.text = _preview;
    setState(() {});
  }

  void _onManualSkuChanged(String value) {
    _manualOverride = value != _preview;
  }

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.scope.readOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _model,
          enabled: !readOnly,
          labelKey: ProductVariantsKeys.modelCode,
          hideLabel: true,
          textDirection: TextDirection.ltr,
          onChanged: (_) => _refreshGeneratedSku(),
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppTextField(
          controller: _color,
          enabled: !readOnly,
          labelKey: ProductVariantsKeys.colorCode,
          hideLabel: true,
          textDirection: TextDirection.ltr,
          onChanged: (_) => _refreshGeneratedSku(),
        ),
        SizedBox(height: context.ui.spacing.xs),
        AppTextField(
          controller: _size,
          enabled: !readOnly,
          labelKey: ProductVariantsKeys.sizeCode,
          hideLabel: true,
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() => _manual.text = _preview),
        ),
        SizedBox(height: context.ui.spacing.md),
        AppText.raw(_preview, type: AppTextType.titleMedium),
        SizedBox(height: context.ui.spacing.xs),
        AppTextField(
          controller: _manual,
          enabled: !readOnly,
          labelKey: ProductVariantsKeys.manualSku,
          textDirection: TextDirection.ltr,
          onChanged: _onManualSkuChanged,
        ),
        SizedBox(height: context.ui.spacing.xs),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: AppText(
            ProductVariantsKeys.advanced,
            type: AppTextType.bodyMedium,
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppText.raw(
                _header.state.slug,
                type: AppTextType.bodySmall,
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
    _model.dispose();
    _color.dispose();
    _size.dispose();
    _manual.dispose();
    super.dispose();
  }
}
