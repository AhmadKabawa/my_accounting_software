import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart' as mocks;
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/foundation/money/money_rounding.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/core/platform/scan/scan.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_form_dialog/app_form_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_matrix_editor/app_matrix_editor.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_scan_input/app_scan_input.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_draft_line_scope.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_data.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_reference_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/localization/purchasing_invoice_keys.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/matrix/purchase_draft_lines_dialog.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/matrix/purchase_variant_matrix.dart';
import '../../core/platform/scan/fake_scan_service.dart';
import '../../helpers/localized_app.dart';

import 'package:dartz/dartz.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_draft.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoice_save_failure.dart';
import 'package:accounting_software/app/features/purchasing/invoices/domain/purchase_invoices_repository.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_cubit.dart';
import 'package:accounting_software/app/features/purchasing/invoices/presentation/cubit/purchase_invoice_editor_state.dart';

PurchaseInvoice _invoice(PurchaseInvoiceStatus status) => PurchaseInvoice(
  id: 9,
  supplierId: 1,
  branchId: 1,
  currencyId: 1,
  baseCurrencyId: 1,
  currency: PurchaseCurrencyOption(
    id: 1,
    code: 'USD',
    name: 'US dollar',
    isBase: true,
    rounding: MoneyRounding(decimalPlaces: 2),
  ),

  exchangeRate: Decimal.one,
  invoiceDate: DateTime(2026, 12, 19),
  subtotal: Money.parse('10', 1),
  discount: Money.zero(1),
  tax: Money.zero(1),
  total: Money.parse('10', 1),
  totalBase: Money.parse('10', 1),
  status: status,
  paymentStatus: PurchaseInvoicePaymentStatus.unpaid,
  items: [
    PurchaseInvoiceItem(
      id: 4,
      variantId: 3,
      productId: 6,
      warehouseId: 2,
      quantity: Decimal.one,
      unitCost: Money.parse('10', 1),
      discount: Money.zero(1),
      tax: Money.zero(1),
      totalCost: Money.parse('10', 1),
    ),
  ],
);

PurchaseInvoiceDraft _draft({int warehouseId = 2, int? lineId}) =>
    PurchaseInvoiceDraft(
      supplierId: 1,
      branchId: 1,
      currencyId: 1,
      exchangeRate: Decimal.one,
      invoiceDate: DateTime(2026, 12, 19),
      invoiceDiscount: Money.zero(1),
      lines: [
        PurchaseInvoiceLineDraft(
          id: lineId,
          variantId: 3,
          warehouseId: warehouseId,
          quantity: Decimal.one,
          unitCost: Money.parse('10', 1),
          discount: Money.zero(1),
          tax: Money.zero(1),
        ),
      ],
    );

AccessSnapshot _access({
  bool post = true,
  Set<Permission>? permissions,
  int branchId = 1,
}) => AccessSnapshot(
  userId: 'buyer',
  username: 'buyer',
  email: null,
  isSuperAdmin: false,
  roles: const [],
  permissions:
      permissions ??
      {
        const Permission('purchasing.view'),
        const Permission('purchasing.create'),
        if (post) const Permission('purchasing.post'),
      },
  branches: [
    AccessBranch(
      id: branchId,
      code: 'B',
      name: 'Branch',
      canView: true,
      canOperate: true,
    ),
  ],
  warehouses: const [
    AccessWarehouse(
      id: 2,
      code: 'G',
      name: 'General',
      type: 'GENERAL',
      branchId: 1,
      isSellable: false,
    ),
  ],
  posTerminals: const [],
);

class _Repository extends Fake implements PurchaseInvoicesRepository {
  int reads = 0;
  int saves = 0;
  PurchaseInvoiceDraft? savedDraft;
  int posts = 0;
  bool partial = false;
  bool postError = false;
  bool readFails = false;
  bool missing = false;
  bool posted = false;

  @override
  Future<Either<Failure, PurchaseInvoice>> getInvoice(int id) async {
    reads++;
    if (readFails) return const Left(NetworkFailure());
    if (missing) return const Left(NotFoundFailure());
    return Right(
      _invoice(
        posted ? PurchaseInvoiceStatus.posted : PurchaseInvoiceStatus.draft,
      ),
    );
  }

  @override
  Future<Either<Failure, PurchaseInvoice>> createDraft(
    PurchaseInvoiceDraft draft,
  ) async {
    saves++;
    return Right(_invoice(PurchaseInvoiceStatus.draft));
  }

  @override
  Future<Either<Failure, PurchaseInvoice>> updateDraft(
    int id,
    PurchaseInvoiceDraft draft,
  ) async {
    saves++;
    savedDraft = draft;
    if (partial) {
      return Left(
        PurchaseInvoiceSaveFailure(
          invoiceId: id,
          cause: const NetworkFailure(),
          current: _invoice(PurchaseInvoiceStatus.draft),
          cleanupFailed: false,
        ),
      );
    }
    return Right(_invoice(PurchaseInvoiceStatus.draft));
  }

  int deletes = 0;

  @override
  Future<Either<Failure, Unit>> deleteDraft(int id) async {
    deletes++;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Map<String, Object?>>> postInvoice(int id) async {
    posts++;
    if (postError) {
      return const Left(
        ValidationFailure(messageKey: ErpErrorKeys.docBadTransition),
      );
    }
    posted = true;
    return const Right({'invoice_id': 9});
  }
}

const _variant = PurchaseVariantOption(id: 3, productId: 6, sku: '001');
const _outside = PurchaseVariantOption(id: 4, productId: 7, sku: '002');

class _AccessRepository extends mocks.Mock implements AccessRepository {}

class _References extends Fake implements PurchaseInvoiceReferenceRepository {
  final lookups = <Completer<Either<Failure, PurchaseVariantOption>>>[];
  final codes = <String>[];

  @override
  Future<Either<Failure, PaginatedResult<PurchaseVariantOption>>> variants({
    required String search,
    required int page,
    int? productId,
  }) async => const Right(
    PaginatedResult(
      items: [_variant],
      totalCount: 1,
      currentPage: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Either<Failure, PurchaseVariantOption>> variantForBarcode(
    String code,
  ) {
    codes.add(code);
    final pending = Completer<Either<Failure, PurchaseVariantOption>>();
    lookups.add(pending);
    return pending.future;
  }
}

void main() {
  late _Repository repository;
  late AccessSnapshot? access;
  late PurchaseInvoiceEditorCubit cubit;

  setUp(() {
    repository = _Repository();
    access = _access();
    cubit = PurchaseInvoiceEditorCubit(
      repository: repository,
      readAccess: () => access,
    );
  });

  Future<({_References refs, AccessCubit guard})> openMatrix(
    WidgetTester tester,
  ) async {
    final permissions = _AccessRepository();
    mocks.when(permissions.getMyAccess).thenAnswer((_) async => Right(access!));
    final guard = AccessCubit(getMyAccess: GetMyAccessUseCase(permissions));
    await guard.load();
    await cubit.load(9);
    final invoice = (cubit.state as PurchaseInvoiceEditorReady).invoice!;
    sl.registerSingleton<ScanService>(FakeScanService());
    addTearDown(() async {
      await guard.close();
      await sl.reset();
    });
    useTranslations(const Locale('en'));
    setScreenSize(tester, const Size(1200, 900));
    final refs = _References();
    await tester.pumpWidget(
      buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppFormDialog<bool>(
                context,
                (_) => PurchaseDraftLinesDialog(
                  invoice: invoice,
                  scope: const PurchaseDraftLineScope(6, 2),
                  references: refs,
                  editor: cubit,
                  access: guard,
                  snapshot: access!,
                ),
              ),
              child: const Text('Open matrix'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open matrix'));
    await tester.pumpAndSettle();
    return (refs: refs, guard: guard);
  }

  Future<void> scan(WidgetTester tester, String code) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(AppScanInput),
        matching: find.byType(EditableText),
      ),
      code,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  testWidgets(
    'Save waits for two rapid valid scans and a failed lookup does not stop them',
    (tester) async {
      final (:refs, guard: _) = await openMatrix(tester);
      final save = find.text(PurchasingInvoiceKeys.saveDraft.en);
      await scan(tester, '001');
      await scan(tester, 'network');
      await scan(tester, '001');
      await tester.tap(save);
      expect(repository.saves, 0);
      expect(refs.codes, ['001']);
      refs.lookups[0].complete(const Right(_variant));
      await tester.pump();
      refs.lookups[1].complete(const Left(NetworkFailure()));
      await tester.pump();
      expect(find.text(const NetworkFailure().messageKey.en), findsOneWidget);
      expect(find.text(PurchasingInvoiceKeys.scanUnknown.en), findsNothing);
      expect(refs.codes, ['001', 'network', '001']);
      expect(
        tester.widget<AppFormDialog>(find.byType(AppFormDialog)).saveEnabled,
        isFalse,
      );
      refs.lookups[2].complete(const Right(_variant));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repository.saves, 1);
      expect(repository.savedDraft!.lines.single.quantity, Decimal.fromInt(3));
    },
  );

  testWidgets('scanner distinguishes missing, outside and invalid quantity', (
    tester,
  ) async {
    final (:refs, guard: _) = await openMatrix(tester);
    await scan(tester, 'missing');
    refs.lookups.last.complete(const Left(NotFoundFailure()));
    await tester.pumpAndSettle();
    expect(find.text(PurchasingInvoiceKeys.scanUnknown.en), findsOneWidget);
    await scan(tester, '002');
    refs.lookups.last.complete(const Right(_outside));
    await tester.pumpAndSettle();
    expect(
      find.text(PurchasingInvoiceKeys.scanOutsideMatrix.en),
      findsOneWidget,
    );
    final matrix = tester
        .widget<AppMatrixEditor>(find.byType(AppMatrixEditor))
        .controller;
    matrix.setCell(
      PurchaseVariantMatrix.quantityLayer,
      matrix.activeKeys.single,
      'bad',
    );
    await scan(tester, '001');
    refs.lookups.last.complete(const Right(_variant));
    await tester.pumpAndSettle();
    expect(find.text(PurchasingInvoiceKeys.invalidQuantity.en), findsOneWidget);
    expect(find.text(PurchasingInvoiceKeys.scanOutsideMatrix.en), findsNothing);
  });

  testWidgets(
    'equivalent access refresh preserves applied scans and drops pending ones',
    (tester) async {
      final (:refs, :guard) = await openMatrix(tester);
      await scan(tester, '001');
      refs.lookups.last.complete(const Right(_variant));
      await tester.pumpAndSettle();
      await scan(tester, 'delayed');
      await guard.load();
      await tester.pumpAndSettle();
      refs.lookups.last.complete(const Right(_variant));
      await tester.pumpAndSettle();
      final matrix = tester
          .widget<AppMatrixEditor>(find.byType(AppMatrixEditor))
          .controller;
      expect(
        matrix
            .valueOf(
              PurchaseVariantMatrix.quantityLayer,
              matrix.activeKeys.single,
            )
            .text,
        '2',
      );
      expect(repository.saves, 0);
    },
  );

  testWidgets('revoking edit access discards an in-flight scan', (
    tester,
  ) async {
    final (:refs, :guard) = await openMatrix(tester);
    await scan(tester, '001');
    access = _access(permissions: {const Permission('purchasing.view')});
    await guard.load();
    await tester.pumpAndSettle();
    refs.lookups.single.complete(const Right(_variant));
    await tester.pumpAndSettle();
    expect(find.byType(AppScanInput), findsNothing);
    expect(repository.saves, 0);
  });

  testWidgets('pending scan is discarded on close', (tester) async {
    final (:refs, guard: _) = await openMatrix(tester);
    await scan(tester, '001');
    Navigator.of(tester.element(find.byType(PurchaseDraftLinesDialog))).pop();
    await tester.pumpAndSettle();
    refs.lookups.single.complete(const Right(_variant));
    await tester.pumpAndSettle();
    expect(repository.saves, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending scan is discarded when the invoice is posted', (
    tester,
  ) async {
    final (:refs, guard: _) = await openMatrix(tester);
    await scan(tester, '001');
    repository.posted = true;
    await cubit.load(9);
    refs.lookups.single.complete(const Right(_variant));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AppFormDialog>(find.byType(AppFormDialog)).dirty,
      isFalse,
    );
    expect(repository.saves, 0);
  });

  test('deletes a saved draft once when the branch allows it', () async {
    await cubit.load(9);
    expect(await cubit.deleteDraft(), isTrue);
    expect(repository.deletes, 1);
  });

  test('never deletes a posted invoice', () async {
    repository.posted = true;
    await cubit.load(9);
    expect(await cubit.deleteDraft(), isFalse);
    expect(repository.deletes, 0);
  });

  tearDown(() => cubit.close());

  test('failed access does not read any invoice', () async {
    access = null;
    await cubit.load(9);
    expect(cubit.state, isA<PurchaseInvoiceEditorDenied>());
    expect(repository.reads, 0);
  });

  test('accounting only can read, not mutate', () async {
    access = _access(permissions: {const Permission('accounting.view')});
    await cubit.load(9);
    final ready = cubit.state as PurchaseInvoiceEditorReady;
    expect(ready.invoice?.id, 9);
    expect(ready.readOnly, isTrue);
    expect(ready.canPost, isFalse);
  });

  test(
    'known disallowed branch is distinguished from permission denial',
    () async {
      access = _access(branchId: 2);
      await cubit.load(9);
      expect(
        cubit.state,
        const PurchaseInvoiceEditorDenied(branchDenied: true),
      );
    },
  );

  test('missing invoice stays a not-found failure', () async {
    repository.missing = true;
    await cubit.load(9);
    expect(
      cubit.state,
      const PurchaseInvoiceEditorLoadFailed(NotFoundFailure()),
    );
  });

  test('network failure remains a load failure', () async {
    repository.readFails = true;
    await cubit.load(9);
    expect(
      cubit.state,
      const PurchaseInvoiceEditorLoadFailed(NetworkFailure()),
    );
  });

  test('new invoice cannot save a warehouse outside selected access', () async {
    cubit.startNew(1);
    cubit.setDraft(_draft(warehouseId: 99));
    await cubit.save();
    expect(repository.saves, 0);
    expect(
      (cubit.state as PurchaseInvoiceEditorReady).failure,
      isA<PermissionFailure>(),
    );
  });

  test('partial edit blocks another mutation until explicit reload', () async {
    await cubit.load(9);
    cubit.setDraft(_draft(lineId: 4));
    repository.partial = true;
    await cubit.save();
    final ready = cubit.state as PurchaseInvoiceEditorReady;
    expect(ready.requiresReview, isTrue);
    expect(ready.recoveryId, 9);
    expect(ready.invoice?.id, 9);
    expect(ready.failure, isA<PurchaseInvoiceSaveFailure>());
    await cubit.save();
    expect(repository.saves, 1);
    await cubit.reloadForReview();
    expect((cubit.state as PurchaseInvoiceEditorReady).requiresReview, isFalse);
    expect(repository.reads, 2);
  });

  test('payment retry never posts the purchase twice', () async {
    access = _access(
      permissions: const {
        Permission('purchasing.view'),
        Permission('purchasing.post'),
        Permission('finance.payments'),
      },
    );
    await cubit.load(9);
    var attempts = 0;
    await cubit.postWithPayment(() async {
      if (++attempts == 1) throw const NetworkFailure();
    });
    expect(cubit.pendingPayment(9), isTrue);
    expect(
      (cubit.state as PurchaseInvoiceEditorReady).invoice!.isPosted,
      isTrue,
    );
    await cubit.retryPayment();
    expect(attempts, 2);
    expect(repository.posts, 1);
    expect(cubit.pendingPayment(9), isFalse);
  });
  test('posting rechecks permission at request time', () async {
    await cubit.load(9);
    access = _access(post: false);
    await cubit.postOnCredit();
    expect(repository.posts, 0);
    expect(cubit.state, isA<PurchaseInvoiceEditorDenied>());
  });

  test('ERP02 reloads the invoice rather than retrying the RPC', () async {
    await cubit.load(9);
    repository.postError = true;
    await cubit.postOnCredit();
    expect(repository.posts, 1);
    expect(repository.reads, 2);
    expect(
      (cubit.state as PurchaseInvoiceEditorReady).failure?.messageKey,
      ErpErrorKeys.docBadTransition,
    );
  });

  test('posting reads persisted result and is not repeated', () async {
    await cubit.load(9);
    await cubit.postOnCredit();
    await cubit.postOnCredit();
    expect(repository.posts, 1);
    expect(repository.reads, 2);
    final ready = cubit.state as PurchaseInvoiceEditorReady;
    expect(ready.invoice?.isPosted, isTrue);
    expect(ready.canEdit, isFalse);
  });
}
