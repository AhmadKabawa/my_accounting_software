import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/barcode_owner.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/entities/product_barcode_data.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/domain/repositories/product_barcodes_repository.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/barcode_scan_cubit.dart';
import 'package:accounting_software/app/features/catalog/products/details/barcodes/presentation/cubit/product_barcodes_section.dart';

class _Repository implements ProductBarcodesRepository {
  Either<Failure, BarcodeOwner?> ownerResult = const Right(null);
  ProductBarcodesData loadData = const ProductBarcodesData(
    variants: [],
    entries: [],
  );
  Completer<Either<Failure, BarcodeOwner?>>? completer;
  final List<Completer<Either<Failure, BarcodeOwner?>>> pending = [];
  final List<String> searchedBarcodes = [];
  int lookups = 0;

  @override
  Future<Either<Failure, ProductBarcodesData>> load(int productId) async =>
      Right(loadData);

  @override
  Future<Either<Failure, BarcodeOwner?>> findOwner(String barcode) async {
    lookups++;
    searchedBarcodes.add(barcode);
    if (pending.isNotEmpty) return pending.removeAt(0).future;
    return completer?.future ?? ownerResult;
  }

  @override
  Future<Either<Failure, Map<String, BarcodeOwner>>> findOwners(
    List<String> barcodes,
  ) async {
    lookups++;
    searchedBarcodes.addAll(barcodes);
    final result = pending.isNotEmpty
        ? await pending.removeAt(0).future
        : await (completer?.future ?? Future.value(ownerResult));
    return result.fold(
      (failure) => Left<Failure, Map<String, BarcodeOwner>>(failure),
      (owner) => Right<Failure, Map<String, BarcodeOwner>>({
        if (owner != null)
          for (final barcode in barcodes) barcode: owner,
      }),
    );
  }
}

ScanEvent _event(String value) => ScanEvent(
  raw: value,
  value: value,
  source: ScanSourceKind.keyboardWedge,
  at: DateTime.utc(2026),
);

ProductBarcodesSection _section(
  _Repository repository, {
  List<ProductBarcodeVariant> variants = const [],
  List<ProductBarcodeEntry> entries = const [],
}) {
  final section = ProductBarcodesSection(productId: 7, repository: repository);
  section.variants = variants;
  section.entries = entries;
  return section;
}

void main() {
  test(
    'search finds local unsaved and inactive entries without dirtying section',
    () async {
      final repository = _Repository();
      repository.loadData = const ProductBarcodesData(
        variants: [ProductBarcodeVariant(id: 1, sku: 'A')],
        entries: [
          ProductBarcodeEntry(
            tempId: 'draft',
            variantId: 1,
            barcode: 'LOCAL-1',
            barcodeType: 'CODE128',
            source: 'factory',
            isPrimary: false,
            isActive: false,
          ),
        ],
      );
      final section = _section(repository);
      await section.load();
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );

      await cubit.submit(_event('LOCAL-1'));

      expect(cubit.state.outcome, isA<BarcodeFoundHere>());
      expect((cubit.state.outcome as BarcodeFoundHere).sku, 'A');
      expect(section.isDirty, isFalse);
      expect(repository.lookups, 0);
      await cubit.close();
      section.dispose();
    },
  );

  test('search resolves a barcode owned by another product', () async {
    final repository = _Repository()
      ..ownerResult = Right(
        const BarcodeOwner(
          barcodeId: 9,
          variantId: 4,
          productId: 22,
          sku: 'OTHER',
          isActive: true,
        ),
      );
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    await cubit.submit(_event('REMOTE'));

    expect(cubit.state.outcome, isA<BarcodeFoundElsewhere>());
    expect((cubit.state.outcome as BarcodeFoundElsewhere).owner.sku, 'OTHER');
    expect(repository.lookups, 1);
    await cubit.close();
    section.dispose();
  });

  test('search reports not found and repository failure', () async {
    final repository = _Repository();
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    await cubit.submit(_event('MISSING'));
    expect(cubit.state.outcome, isA<BarcodeNotFound>());

    repository.ownerResult = Left(const NetworkFailure());
    await cubit.submit(_event('BROKEN'));
    expect(cubit.state.outcome, isA<BarcodeScanFailed>());
    await cubit.close();
    section.dispose();
  });

  test(
    'invalid check digit is rejected before section draft validation',
    () async {
      final repository = _Repository();
      final section = _section(
        repository,
        variants: const [ProductBarcodeVariant(id: 1, sku: 'A')],
      );
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );
      cubit.setMode(BarcodeScanMode.add);

      await cubit.submit(_event('4006381333932'));

      expect(cubit.state.outcome, isA<BarcodeInvalidCheckDigit>());
      expect(section.hasInvalidFactoryDraft, isFalse);
      expect(section.isDirty, isFalse);
      await cubit.close();
      section.dispose();
    },
  );

  test('duplicate barcode is rejected without adding an entry', () async {
    final repository = _Repository();
    final section = _section(
      repository,
      variants: const [
        ProductBarcodeVariant(id: 1, sku: 'A'),
        ProductBarcodeVariant(id: 2, sku: 'B'),
      ],
      entries: const [
        ProductBarcodeEntry(
          id: 8,
          variantId: 2,
          barcode: '4006381333931',
          barcodeType: 'EAN13',
          source: 'factory',
          isPrimary: true,
          isActive: true,
        ),
      ],
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    cubit.setMode(BarcodeScanMode.add);

    await cubit.submit(_event('4006381333931'));

    expect(cubit.state.outcome, isA<BarcodeDuplicate>());
    expect(section.entries, hasLength(1));
    expect(section.hasInvalidFactoryDraft, isFalse);
    await cubit.close();
    section.dispose();
  });

  test('valid scan preserves a pre-existing invalid factory draft', () async {
    final repository = _Repository();
    final section = _section(
      repository,
      variants: const [ProductBarcodeVariant(id: 1, sku: 'A')],
    )..markInvalidFactoryDraft(true);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    cubit.setMode(BarcodeScanMode.add);

    await cubit.submit(_event('4006381333931'));

    expect(section.primaryOf(1)?.barcode, '4006381333931');
    expect(section.hasInvalidFactoryDraft, isTrue);
    await cubit.close();
    section.dispose();
  });

  test(
    'add scan fails closed when global barcode owner lookup fails',
    () async {
      final repository = _Repository()
        ..ownerResult = Left(const NetworkFailure());
      final section = _section(
        repository,
        variants: const [ProductBarcodeVariant(id: 1, sku: 'A')],
      );
      final cubit = BarcodeScanCubit(
        section: section,
        repository: repository,
        canManage: true,
      );
      cubit.setMode(BarcodeScanMode.add);

      await cubit.submit(_event('4006381333931'));

      expect(cubit.state.outcome, isA<BarcodeScanFailed>());
      expect(section.entries, isEmpty);
      expect(repository.lookups, 1);
      await cubit.close();
      section.dispose();
    },
  );

  test('add scan reports a barcode already owned by another product', () async {
    final repository = _Repository()
      ..ownerResult = Right(
        const BarcodeOwner(
          barcodeId: 10,
          variantId: 20,
          productId: 30,
          sku: 'EXISTING-SKU',
          isActive: true,
        ),
      );
    final section = _section(
      repository,
      variants: const [ProductBarcodeVariant(id: 1, sku: 'A')],
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    cubit.setMode(BarcodeScanMode.add);

    await cubit.submit(_event('4006381333931'));

    expect(cubit.state.outcome, isA<BarcodeFoundElsewhere>());
    expect(section.entries, isEmpty);
    await cubit.close();
    section.dispose();
  });

  test('successful assignment advances and completes the session', () async {
    final repository = _Repository();
    final section = _section(
      repository,
      variants: const [
        ProductBarcodeVariant(id: 1, sku: 'A'),
        ProductBarcodeVariant(id: 2, sku: 'B'),
      ],
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    cubit.setMode(BarcodeScanMode.add);

    await cubit.submit(_event('4006381333931'));
    expect(section.primaryOf(1)?.barcode, '4006381333931');
    expect(cubit.state.currentVariantId, 2);
    expect(cubit.state.outcome, isA<BarcodeAssigned>());

    await cubit.submit(_event('5901234123457'));
    expect(section.primaryOf(2)?.barcode, '5901234123457');
    expect(cubit.state.currentVariantId, isNull);
    expect(cubit.state.outcome, isA<BarcodeScanSessionDone>());
    await cubit.close();
    section.dispose();
  });

  test('skip advances to the next empty active variant', () async {
    final repository = _Repository();
    final section = _section(
      repository,
      variants: const [
        ProductBarcodeVariant(id: 1, sku: 'A'),
        ProductBarcodeVariant(id: 2, sku: 'B'),
      ],
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );
    cubit.setMode(BarcodeScanMode.add);
    cubit.skip();

    expect(cubit.state.currentVariantId, 2);
    expect(section.isDirty, isFalse);
    await cubit.submit(_event('4006381333931'));
    expect(section.primaryOf(2)?.barcode, '4006381333931');
    expect(section.primaryOf(1), isNull);
    expect(cubit.state.currentVariantId, isNull);
    expect(cubit.state.outcome, isA<BarcodeScanSessionDone>());
    await cubit.close();
    section.dispose();
  });

  test('read-only cannot switch to add mode', () async {
    final repository = _Repository();
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: false,
    );
    cubit.setMode(BarcodeScanMode.add);

    expect(cubit.state.mode, BarcodeScanMode.search);
    await cubit.close();
    section.dispose();
  });

  test('queues scans submitted during a remote lookup in FIFO order', () async {
    final firstLookup = Completer<Either<Failure, BarcodeOwner?>>();
    final secondLookup = Completer<Either<Failure, BarcodeOwner?>>();
    final repository = _Repository()
      ..pending.addAll([firstLookup, secondLookup]);
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    final first = cubit.submit(_event('FIRST'));
    await Future<void>.delayed(Duration.zero);
    final second = cubit.submit(_event('SECOND'));
    expect(repository.searchedBarcodes, ['FIRST']);

    firstLookup.complete(const Right(null));
    await Future<void>.delayed(Duration.zero);
    expect(repository.searchedBarcodes, ['FIRST', 'SECOND']);
    secondLookup.complete(const Right(null));
    await Future.wait([first, second]);

    expect(cubit.state.outcome, isA<BarcodeNotFound>());
    await cubit.close();
    section.dispose();
  });

  test('drops scans beyond the fixed queue limit', () async {
    final repository = _Repository()
      ..completer = Completer<Either<Failure, BarcodeOwner?>>();
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    final first = cubit.submit(_event('FIRST'));
    await Future<void>.delayed(Duration.zero);
    final queued = [
      for (var index = 0; index < BarcodeScanCubit.maxQueuedScans + 1; index++)
        cubit.submit(_event('QUEUED-$index')),
    ];
    expect(repository.lookups, 1);
    repository.completer!.complete(const Right(null));
    await Future.wait([first, ...queued]);

    expect(repository.lookups, 2);
    expect(repository.searchedBarcodes.last, 'QUEUED-19');
    await cubit.close();
    section.dispose();
  });

  test('mode changes clear pending scans', () async {
    final repository = _Repository()
      ..completer = Completer<Either<Failure, BarcodeOwner?>>();
    final section = _section(
      repository,
      variants: const [ProductBarcodeVariant(id: 1, sku: 'A')],
    );
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    final first = cubit.submit(_event('FIRST'));
    await Future<void>.delayed(Duration.zero);
    final queued = cubit.submit(_event('SHOULD-CLEAR'));
    cubit.setMode(BarcodeScanMode.add);
    repository.completer!.complete(const Right(null));
    await Future.wait([first, queued]);

    expect(repository.searchedBarcodes, ['FIRST']);
    expect(section.entries, isEmpty);
    await cubit.close();
    section.dispose();
  });

  test('closing during a remote lookup safely abandons queued scans', () async {
    final repository = _Repository()
      ..completer = Completer<Either<Failure, BarcodeOwner?>>();
    final section = _section(repository);
    final cubit = BarcodeScanCubit(
      section: section,
      repository: repository,
      canManage: true,
    );

    final first = cubit.submit(_event('FIRST'));
    await Future<void>.delayed(Duration.zero);
    final queued = cubit.submit(_event('SECOND'));
    await cubit.close();
    repository.completer!.complete(const Right(null));
    await Future.wait([first, queued]);

    expect(repository.lookups, 1);
    section.dispose();
  });
}
