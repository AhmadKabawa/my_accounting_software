import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/sections/barcode_scan_bar.dart';
import '../../../../../../../core/platform/scan/fake_scan_service.dart';
import '../../../../../../../helpers/localized_app.dart';

class _Repository implements ProductBarcodesRepository {
  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async =>
      const Right(ProductBarcodesData(variants: [], entries: []));

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async =>
      const Right(null);
}

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  for (final width in [360.0, 900.0]) {
    testWidgets('scan bar lays out at width $width', (tester) async {
      setScreenSize(tester, Size(width, 900));
      final repository = _Repository();
      final section = ProductBarcodesSection(
        productId: 7,
        repository: repository,
      )..variants = const [ProductBarcodeVariant(id: 1, sku: 'SKU-1')];
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: width,
                child: BarcodeScanBar(
                  cubit: cubit,
                  scanService: FakeScanService(),
                  readOnly: false,
                  productId: 7,
                  onFoundHere: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await cubit.close();
      section.dispose();
    });
  }
}
