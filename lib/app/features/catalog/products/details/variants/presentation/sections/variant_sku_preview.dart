import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/colors/presentation/cubit/product_colors_state.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/sizes/presentation/cubit/sizes_section_cubit.dart'
    show SizesSectionState;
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
  final _manual = TextEditingController();
  StreamSubscription<ProductHeaderState>? _headerSubscription;
  StreamSubscription<ProductColorsState>? _colorsSubscription;
  StreamSubscription<SizesSectionState>? _sizesSubscription;
  ProductColorsCubit? _colorsSection;
  SizesSectionCubit? _sizesSection;
  String _colorCode = '';
  String _sizeCode = '';
  bool _manualOverride = false;

  @override
  void initState() {
    super.initState();
    _headerSubscription = _header.stream.listen(_syncHeader);
    _syncHeader(_header.state);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindLookupSections();
  }

  void _bindLookupSections() {
    ProductColorsCubit? colors;
    SizesSectionCubit? sizes;
    for (final section in widget.scope.loadedSections) {
      if (section is ProductColorsCubit) colors = section;
      if (section is SizesSectionCubit) sizes = section;
    }
    if (!identical(colors, _colorsSection)) {
      _colorsSubscription?.cancel();
      _colorsSection = colors;
      _colorsSubscription = colors?.stream.listen((_) => _syncLookupCodes());
    }
    if (!identical(sizes, _sizesSection)) {
      _sizesSubscription?.cancel();
      _sizesSection = sizes;
      _sizesSubscription = sizes?.stream.listen((_) => _syncLookupCodes());
    }
    _syncLookupCodes(rebuild: false);
  }

  void _syncHeader(ProductHeaderState state) {
    if (_model.text == state.modelCode) return;
    _model.text = state.modelCode;
    if (!_manualOverride) _manual.text = _preview;
    if (mounted) setState(() {});
  }

  void _syncLookupCodes({bool rebuild = true}) {
    final colorCode = _readColorCode();
    final sizeCode = _readSizeCode();
    if (colorCode == _colorCode && sizeCode == _sizeCode) return;
    _colorCode = colorCode;
    _sizeCode = sizeCode;
    if (!_manualOverride) _manual.text = _preview;
    if (rebuild && mounted) setState(() {});
  }

  String _readColorCode() {
    final colors = [...?_colorsSection?.state.colors]
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
    if (colors.isEmpty) return '';
    for (final part in colors.first.parts) {
      final components = [...part.components]
        ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
      final selected = components.where((item) => item.isPrimary);
      final component = selected.isNotEmpty
          ? selected.first
          : (components.isEmpty ? null : components.first);
      final code = component?.code?.trim() ?? '';
      if (code.isNotEmpty) return code;
    }
    return '';
  }

  String _readSizeCode() {
    final state = _sizesSection?.state;
    if (state == null || state.selectedSizeIds.isEmpty) return '';
    final selected = state.sizes
        .where((size) => state.selectedSizeIds.contains(size.id))
        .toList()
      ..sort((left, right) => left.sortOrder.compareTo(right.sortOrder));
    return selected.isEmpty ? '' : selected.first.code;
  }

  String get _preview => ProductSkuGenerator.generate(
    modelCode: _model.text,
    colorCode: _colorCode,
    sizeCode: _sizeCode,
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
        Row(
          children: [
            const AppText(ProductVariantsKeys.colorCode),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(_colorCode),
          ],
        ),
        SizedBox(height: context.ui.spacing.xs),
        Row(
          children: [
            const AppText(ProductVariantsKeys.sizeCode),
            SizedBox(width: context.ui.spacing.xs),
            AppText.raw(_sizeCode),
          ],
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
          title: const AppText(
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
    _colorsSubscription?.cancel();
    _sizesSubscription?.cancel();
    _model.dispose();
    _manual.dispose();
    super.dispose();
  }
}
