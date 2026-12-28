import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/error_keys.dart';
import 'package:accounting_software/app/features/purchasing/returns/data/return_repository.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/purchase_return.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_draft.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/localization/return_keys.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/return_editor_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import 'return_fixture.dart';

class _CommittedReturnRepository extends ReturnRepositoryFake {
  final committed = <String, int>{};
  bool loseNextResponse = true;

  @override
  Future<int> save(
    ReturnDraft draft,
    ReturnInvoice invoice,
    ReturnAccess access, {
    PurchaseReturn? record,
  }) async {
    final previous = committed[draft.requestId];
    if (previous != null) return previous;
    await super.save(draft, invoice, access, record: record);
    final id = 7 + committed.length;
    committed[draft.requestId] = id;
    if (loseNextResponse) {
      loseNextResponse = false;
      throw TimeoutException('draft response lost after commit');
    }
    return id;
  }
}

void main() {
  late ReturnRepositoryFake repository;
  late ReturnAccess access;
  late ReturnEditorCubit editor;

  LaunchReturnRefund unexpectedVoucher = (_, _, _, _, _) async =>
      fail('No voucher expected');

  ReturnEditorCubit open({int? id, int? variant}) {
    final result = ReturnEditorCubit(
      repository,
      () => access,
      id: id,
      invoiceId: id == null ? 4 : null,
      warehouse: 2,
      variant: variant,
    );
    addTearDown(result.close);
    return result;
  }

  Future<void> chooseCashAndSave() async {
    editor.update(
      editor.draft.change(
        reason: 'Damaged in stock',
        settlement: ReturnSettlement.cashRefund,
      ),
    );
    editor.quantity(10, '1');
    await editor.advance(unexpectedVoucher);
    expect(editor.action, ReturnAction.refund);
  }

  setUp(() async {
    repository = ReturnRepositoryFake();
    access = ReturnAccess(returnSnapshot());
    editor = open();
    await editor.load();
  });

  test('retrying a draft after a lost response resumes the original request', () async {
    final committed = _CommittedReturnRepository();
    repository = committed;
    final current = open();
    await current.load();
    current.update(current.draft.change(reason: 'Damaged in stock'));
    current.quantity(10, '1');
    final requestId = current.draft.requestId;
    await current.advance(unexpectedVoucher);
    expect(current.record, isNull);
    expect(committed.committed, {requestId: 7});

    await current.advance(unexpectedVoucher);
    expect(current.record?.id, 7);
    expect(committed.committed, {requestId: 7});
    expect(current.dirty, isFalse);
  });

  test('reopen without a return ID resumes the same unresolved save', () async {
    final committed = _CommittedReturnRepository();
    repository = committed;
    final original = open();
    await original.load();
    original.update(original.draft.change(reason: 'Damaged in stock'));
    original.quantity(10, '1');
    await original.advance(unexpectedVoucher);
    expect(original.record, isNull);
    expect(committed.committed.values, [7]);
    await original.close();

    final reopened = open();
    await reopened.load();
    reopened.update(reopened.draft.change(reason: 'Damaged in stock'));
    reopened.quantity(10, '1');
    await reopened.advance(unexpectedVoucher);
    expect(committed.committed.values, [7]);
    expect(reopened.record?.id, 7);
  });

  test('rounds gross and prorated tax per original line', () {
    final invoice = originalInvoice();
    final preview = ReturnPreview.calculate(invoice, {
      10: Decimal.parse('0.01'),
    });
    expect(preview.value.amount, Decimal.parse('0.1235'));
    expect(preview.tax.amount, Decimal.zero);
    final tie = ReturnPreview.calculate(invoice, {10: Decimal.one});
    expect(tie.tax.amount, Decimal.parse('0.0001'));
    expect(tie.total.amount, Decimal.parse('12.3451'));
  });

  test(
    'available comes from posted quantities and fill respects physical stock',
    () async {
      expect(editor.invoice!.lines.single.available, Decimal.fromInt(2));
      repository.available = Decimal.one;
      await editor.selectWarehouse(2);
      editor.fillAvailable();
      expect(editor.draft.parsed, {10: Decimal.one});
      editor.update(editor.draft.change(reason: 'Damaged in stock'));
      editor.quantity(10, '2.0001');
      expect(editor.disabledReason, ReturnKeys.invalidDraft);
    },
  );

  for (final lineDiscount in [false, true]) {
    test(
      'blocks any discount before credit posting or refund (line=$lineDiscount)',
      () async {
        repository.original = originalInvoice(
          discount: lineDiscount ? '0' : '1',
          lineDiscount: lineDiscount ? '1' : '0',
        );
        await editor.load();
        await chooseCashAndSave();
        expect(editor.disabledReason, ReturnKeys.discountBlocked);
        await editor.advance(unexpectedVoucher);
        expect(repository.posts, 0);
      },
    );
  }

  test('scope requires costs and an operating warehouse', () async {
    access = ReturnAccess(returnSnapshot(operate: false));
    editor.update(editor.draft.change(reason: 'Damage'));
    expect(editor.disabledReason, ReturnKeys.branchDenied);
    await editor.advance(unexpectedVoucher);
    expect(repository.saves, 0);

    access = ReturnAccess(
      returnSnapshot(
        permissions: {
          const Permission('purchasing.view'),
          const Permission('purchasing.return'),
        },
      ),
    );
    final denied = open();
    await denied.load();
    expect(denied.state, const ReturnEditorUnavailable(ErrorKeys.permission));
  });

  test('unavailable save RPC disables saving and keeps the form', () async {
    repository.saveFailure = const ReturnSaveUnavailable();
    editor.update(editor.draft.change(reason: 'Damaged in stock'));
    editor.quantity(10, '1');
    await editor.advance(unexpectedVoucher);
    expect(editor.disabledReason, ReturnKeys.missingRpc);
    expect(editor.dirty, isTrue);
    expect(editor.draft.parsed, {10: Decimal.one});
    await editor.advance(unexpectedVoucher);
    expect(repository.saves, 1);
  });

  test(
    'a legacy cash draft cannot open finance before the link RPC is deployed',
    () async {
      await chooseCashAndSave();
      repository.saveFailure = const ReturnSaveUnavailable();
      await editor.advance(unexpectedVoucher);
      expect(editor.error, ReturnKeys.missingRpc);
      expect(editor.disabledReason, ReturnKeys.missingRpc);
      expect(repository.posts, 0);
    },
  );

  test('rechecks stock before opening a voucher', () async {
    await chooseCashAndSave();
    repository.available = Decimal.zero;
    await editor.advance(unexpectedVoucher);
    expect(editor.error, ReturnKeys.stockChanged);
    expect(repository.posts, 0);
  });

  test('unknown allocation state blocks opening a second voucher', () async {
    await chooseCashAndSave();
    repository.refundFailure = const NetworkFailure();
    await editor.advance(unexpectedVoucher);
    expect(editor.action, ReturnAction.checkRefund);
    expect(editor.locked, isTrue);
    repository.refundFailure = null;
    await editor.advance(unexpectedVoucher);
    expect(editor.action, ReturnAction.refund);
  });

  test(
    'cancel leaves a saved return; an allocated draft reopens the same voucher',
    () async {
      await chooseCashAndSave();
      var opened = 0;
      await editor.advance((returnId, amount, branch, supplier, draftId) async {
        opened++;
        expect((returnId, branch, supplier, draftId), (7, 1, 5, null));
      });
      expect(repository.posts, 0);
      expect(editor.action, ReturnAction.refund);
      repository.allocated = const ReturnRefund(42, 'REF-42', posted: false);
      final reopened = open(id: 7);
      await reopened.load();
      expect(reopened.locked, isTrue);
      await reopened.advance((
        returnId,
        amount,
        branch,
        supplier,
        draftId,
      ) async {
        opened++;
        expect(draftId, 42);
      });
      expect(opened, 2);
      expect(repository.posts, 0);
    },
  );

  test(
    'after reopening a funded draft, link and post retry the same voucher',
    () async {
      await chooseCashAndSave();
      repository.linkFailure = const NetworkFailure();
      var launches = 0;
      await editor.advance((returnId, amount, branch, supplier, draftId) async {
        launches++;
        repository.allocated = const ReturnRefund(42, 'REF-42', posted: true);
      });
      expect(editor.action, ReturnAction.retryPost);
      expect(editor.locked, isTrue);
      expect(repository.refundId, isNull);

      final reopened = open(id: 7);
      await reopened.load();
      expect(reopened.refund?.id, 42);
      expect(reopened.action, ReturnAction.retryPost);
      expect(reopened.locked, isTrue);
      reopened.quantity(10, '2');
      expect(reopened.draft.parsed, {10: Decimal.one});
      repository.linkFailure = null;
      repository.postFailure = const NetworkFailure();
      await reopened.advance(unexpectedVoucher);
      expect(reopened.error, ErrorKeys.network);
      expect(repository.refundId, 42);
      expect(reopened.action, ReturnAction.retryPost);

      final reopenedAgain = open(id: 7);
      await reopenedAgain.load();
      expect(reopenedAgain.refund?.id, 42);
      expect(reopenedAgain.action, ReturnAction.retryPost);
      repository.postFailure = null;
      await reopenedAgain.advance(unexpectedVoucher);
      expect(reopenedAgain.record?.status, ReturnStatus.posted);
      expect(repository.saves, 1);
      expect(repository.links, 2);
      expect(repository.posts, 2);
      expect(launches, 1);
    },
  );
}
