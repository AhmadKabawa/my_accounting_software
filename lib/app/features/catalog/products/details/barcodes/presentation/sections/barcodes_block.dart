import 'dart:async';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_chip_select/app_chip_select.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/localization/barcodes_keys.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_variant_card.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/product_details_contracts.dart';
import 'package:accounting_software/app/features/catalog/products/details/shared/presentation/widgets/product_details_placeholder.dart';

enum _BarcodeView { list, matrix }

class BarcodesBlock extends StatefulWidget {
  const BarcodesBlock({super.key, this.scope});

  final ProductDetailsScope? scope;

  @override
  State<BarcodesBlock> createState() => _BarcodesBlockState();
}

class _BarcodesBlockState extends State<BarcodesBlock> {
  static const _barcodeTypes = <String>[
    'EAN13',
    'EAN8',
    'UPC',
    'UPCE',
    'CODE128',
    'CODE39',
    'ITF14',
  ];

  ProductBarcodesSection? _section;
  final Map<int, TextEditingController> _factoryControllers = {};
  final Map<int, String> _factoryBarcodeTypes = {};
  bool _duplicateFactory = false;
  bool _duplicateInternal = false;
  bool _invalidFactory = false;
  _BarcodeView _view = _BarcodeView.list;
  MatrixController? _matrixController;
  StreamSubscription<ProductDetailsEvent>? _eventsSubscription;

  @override
  void initState() {
    super.initState();
    final scope = widget.scope;
    final productId = scope?.productId;
    if (scope == null || productId == null) return;
    _section = scope.ensure(
          ProductSectionKey.barcodes,
          () => ProductBarcodesSection(
            productId: productId,
            api: sl<IApiClient>(),
          ),
        )
        as ProductBarcodesSection;
    unawaited(_section!.load());
    _eventsSubscription = scope.events?.stream.listen((event) {
      final section = _section;
      if (event is SaveCompleted && section != null && !section.isDirty) {
        _resetMatrixController();
        unawaited(section.load());
      }
    });
  }

  TextEditingController _controllerFor(int variantId) =>
      _factoryControllers.putIfAbsent(variantId, TextEditingController.new);

  String _barcodeTypeFor(int variantId) =>
      _factoryBarcodeTypes[variantId] ?? 'EAN13';

  void _addFactoryBarcode(int variantId) {
    final section = _section;
    if (section == null) return;
    final value = _controllerFor(variantId).text.trim();
    if (value.isEmpty) {
      setState(() {
        _invalidFactory = true;
        _duplicateFactory = false;
        _duplicateInternal = false;
      });
      return;
    }
    final added = section.addFactoryBarcode(
      variantId: variantId,
      barcode: value,
      barcodeType: _barcodeTypeFor(variantId),
    );
    setState(() {
      _duplicateFactory = !added;
      _duplicateInternal = false;
      _invalidFactory = false;
    });
    if (added) _controllerFor(variantId).clear();
  }

  void _generateInternalBarcode(int variantId) {
    final added = _section?.requestInternalBarcode(variantId: variantId) ?? false;
    setState(() {
      _duplicateInternal = !added;
      _duplicateFactory = false;
      _invalidFactory = false;
    });
  }

  void _resetMatrixController() {
    _matrixController?.dispose();
    _matrixController = null;
  }

  MatrixController _createMatrixController(ProductBarcodesSection section) {
    const layerId = 'barcode';
    const columnId = 'primary';
    final rows = [
      for (final variant in section.variants)
        MatrixAxisItem(id: variant.id.toString(), label: variant.sku),
    ];
    const columns = [
      MatrixAxisItem(id: columnId, label: 'Primary barcode'),
    ];
    final values = <MatrixCellKey, MatrixCellValue>{};
    final external = <String>{};

    for (final variant in section.variants) {
      final key = MatrixCellKey(variant.id.toString(), columnId);
      final primary = section.entries.where(
        (entry) =>
            entry.variantId == variant.id && entry.isActive && entry.isPrimary,
      );
      if (primary.isNotEmpty) {
        final entry = primary.first;
        values[key] = entry.generateInternal
            ? const MatrixCellValue('', MatrixSource.auto)
            : MatrixCellValue(entry.barcode, MatrixSource.manual);
      }
    }

    for (final entry in section.entries) {
      if (!entry.isActive || entry.generateInternal) continue;
      final isDisplayedPrimary = section.entries.any(
        (candidate) =>
            candidate.variantId == entry.variantId &&
            candidate.isActive &&
            candidate.isPrimary &&
            (candidate.id != null
                ? candidate.id == entry.id
                : candidate.tempId == entry.tempId),
      );
      if (!isDisplayedPrimary) external.add(entry.barcode);
    }

    final controller = MatrixController(
      rows: rows,
      columns: columns,
      layers: const [
        MatrixLayer(
          id: layerId,
          labelKey: ProductBarcodesKeys.matrixCellLabel,
          kind: MatrixValueKind.text,
          unique: true,
          scannable: true,
        ),
      ],
      initialValues: {layerId: values},
    );
    controller.setExternalConflicts(layerId, external);
    return controller;
  }

  @override
  Widget build(BuildContext context) {
    final section = _section;
    if (section == null) {
      return const ProductDetailsPlaceholder(
        titleKey: ProductBarcodesKeys.barcodesTitle,
        descriptionKey: ProductBarcodesKeys.barcodesDescription,
      );
    }
    return AnimatedBuilder(
      animation: section,
      builder: (context, _) {
        if (section.loading) return const AppSkeleton.tableRow(columns: 2);
        if (section.failed) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const InlineBanner(
                messageKey: ProductBarcodesKeys.loadFailed,
                variant: InlineBannerVariant.error,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: AppButton(
                  ProductBarcodesKeys.retry,
                  variant: AppButtonVariant.text,
                  onPressed: section.load,
                ),
              ),
            ],
          );
        }
        if (section.variants.isEmpty) {
          return const AppText(ProductBarcodesKeys.noVariants);
        }
        final readOnly = widget.scope!.readOnly;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_duplicateFactory)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.duplicateBarcode,
                variant: InlineBannerVariant.error,
              ),
            if (_invalidFactory)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.invalidBarcode,
                variant: InlineBannerVariant.error,
              ),
            if (_duplicateInternal)
              const InlineBanner(
                messageKey: ProductBarcodesKeys.duplicateInternalBarcode,
                variant: InlineBannerVariant.error,
              ),
            AppChipSelect<_BarcodeView>(
              multiple: false,
              options: [
                AppChipOption(
                  value: _BarcodeView.list,
                  label: ProductBarcodesKeys.listView.tr(context: context),
                ),
                AppChipOption(
                  value: _BarcodeView.matrix,
                  label: ProductBarcodesKeys.matrixView.tr(context: context),
                ),
              ],
              selected: {_view},
              onChanged: (value) {
                if (value.isEmpty) return;
                setState(() {
                  _view = value.first;
                  _resetMatrixController();
                });
              },
            ),
            SizedBox(height: context.ui.spacing.sm),
            if (_view == _BarcodeView.list)
              for (final variant in section.variants)
                BarcodeVariantCard(
                  section: section,
                  variant: variant,
                  readOnly: readOnly,
                  controller: _controllerFor(variant.id),
                  barcodeType: _barcodeTypeFor(variant.id),
                  barcodeTypes: _barcodeTypes,
                  onBarcodeTypeChanged: (type) => setState(
                    () => _factoryBarcodeTypes[variant.id] = type,
                  ),
                  onAddFactory: () => _addFactoryBarcode(variant.id),
                  onGenerateInternal: () => _generateInternalBarcode(variant.id),
                )
            else ...[
              const InlineBanner(
                messageKey: ProductBarcodesKeys.matrixPreviewNotice,
                variant: InlineBannerVariant.info,
              ),
              SizedBox(height: context.ui.spacing.sm),
              IgnorePointer(
                ignoring: readOnly,
                child: AppMatrixEditor(
                  controller: _matrixController ??= _createMatrixController(section),
                  rowHeaderBuilder: (context, item) =>
                      AppText.raw(item.label),
                  columnHeaderBuilder: (context, item) =>
                      AppText.raw(item.label, type: AppTextType.labelMedium),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _eventsSubscription?.cancel();
    _matrixController?.dispose();
    for (final controller in _factoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
