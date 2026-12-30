import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/keys/erp_error_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/entity_editor/entity_editor.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/money_transfer.dart';
import 'package:accounting_software/app/features/finance/transfers/domain/transfer_failure.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/money_transfer_keys.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_cubit.dart';
import 'package:accounting_software/app/features/finance/transfers/presentation/transfer_detail_page.dart';
import '../../../helpers/localized_app.dart';
import '../owners_transfers_fixtures.dart';

const restricted = TransferAccount(
  id: 3,
  name: 'Other branch',
  currencyId: 1,
  currencyCode: 'USD',
  decimalPlaces: 2,
  active: true,
  branchId: 2,
  glAccountId: 8,
);

MoneyTransfer record({
  TransferStatus status = TransferStatus.posted,
  int? original,
  TransferAccount from = sourceAccount,
  TransferAccount to = destinationAccount,
}) => MoneyTransfer(
  id: original == null ? 15 : 16,
  from: TransferLeg(from.id, fixtureTransfer.from.amount, from),
  to: TransferLeg(to.id, fixtureTransfer.to.amount, to),
  date: fixtureTransfer.date,
  status: status,
  updatedAt: fixtureTransfer.updatedAt,
  reversalOfId: original,
);

Future<TransferDetailCubit> detail(
  FixtureTransfers repo, {
  bool authorized = true,
}) async {
  final access = await fixtureAccess(FixtureAccess(grants: {
    Permissions.finance.view,
    if (authorized) Permissions.accounting.post else Permissions.finance.manage,
  }));
  final cubit = TransferDetailCubit(repo, access, 15);
  addTearDown(cubit.close);
  addTearDown(access.close);
  await cubit.load();
  return cubit;
}

Future<void> render(WidgetTester tester, TransferDetailCubit cubit) async {
  useTranslations(const Locale('ar'));
  setScreenSize(tester, const Size(360, 800));
  await tester.pumpWidget(buildTestApp(
    locale: const Locale('ar'),
    home: BlocProvider<AccessCubit>.value(
      value: cubit.access,
      child: BlocProvider.value(
        value: cubit,
        child: const Scaffold(body: TransferDetailPage()),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final (label, row) in [
    ('manage only', record()),
    ('source branch', record(from: restricted)),
    ('destination branch', record(to: restricted)),
    ('draft', fixtureTransfer),
    ('cancelled', record(status: TransferStatus.cancelled)),
    ('reversed', record(status: TransferStatus.reversed)),
    ('reversal', record(original: 15)),
    ('existing opposite', record()),
  ]) {
    testWidgets('hide reverse for $label', (tester) async {
      final repo = FixtureTransfers()..record = row;
      if (label == 'existing opposite') repo.opposite = record(original: 15);
      final cubit = await detail(repo, authorized: label != 'manage only');
      await render(tester, cubit);
      expect(find.text(MoneyTransferKeys.reverse.ar), findsNothing);
      expect((await cubit.reverse('duplicate')).isLeft(), isTrue);
      expect(repo.reversals, 0);
    });
  }

  testWidgets('Arabic phone reversal requires reason and submits once', (tester) async {
    final repo = FixtureTransfers()
      ..record = record()
      ..reversing = Completer<Either<Failure, int>>();
    final cubit = await detail(repo);
    await render(tester, cubit);
    await tester.tap(find.text(MoneyTransferKeys.reverse.ar));
    await tester.pumpAndSettle();
    final editor = find.byType(EntityEditor);
    expect(Directionality.of(tester.element(editor)), TextDirection.rtl);
    expect(find.byType(BottomSheet), findsOneWidget);
    Finder inside(String text) =>
        find.descendant(of: editor, matching: find.text(text));
    expect(inside(sourceAccount.name), findsOneWidget);
    expect(inside(destinationAccount.name), findsOneWidget);
    expect(inside(MoneyTransferKeys.reverseWarning.ar), findsOneWidget);
    final input = find.byType(EditableText);
    final submit = inside(MoneyTransferKeys.reverse.ar);
    await tester.enterText(input, '   ');
    await tester.pumpAndSettle();
    await tester.tap(submit, warnIfMissed: false);
    await tester.pump();
    expect(repo.reversals, 0);
    expect(inside(MoneyTransferKeys.requiredReason.ar), findsOneWidget);
    await tester.enterText(input, '  مكرر  ');
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(repo.reason, 'مكرر');
    expect(repo.reversals, 1);
    expect(cubit.state.busy, isTrue);
    repo.record = record(status: TransferStatus.reversed);
    repo.opposite = record(original: 15);
    repo.reversing!.complete(const Right(16));
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(cubit.state.reversal?.id, 16);
    expect(find.text(MoneyTransferKeys.reversal.ar), findsWidgets);
    expect(find.text(MoneyTransferKeys.reverse.ar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ERP22 explains the missing journal and keeps the reason', (tester) async {
    final repo = FixtureTransfers()
      ..record = record()
      ..reversing = Completer<Either<Failure, int>>();
    final cubit = await detail(repo);
    await render(tester, cubit);
    await tester.tap(find.text(MoneyTransferKeys.reverse.ar));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'مكرر');
    await tester.pumpAndSettle();
    repo.reversing!.complete(
      const Left(ValidationFailure(messageKey: ErpErrorKeys.invalidState)),
    );
    await tester.tap(find.descendant(
      of: find.byType(EntityEditor),
      matching: find.text(MoneyTransferKeys.reverse.ar),
    ));
    await tester.pumpAndSettle();
    expect(find.text(MoneyTransferKeys.missingJournal.ar), findsOneWidget);
    expect(find.text('مكرر'), findsOneWidget);
  });

  testWidgets('open reversal hides financial details when access is lost', (
    tester,
  ) async {
    final repo = FixtureTransfers()..record = record();
    final cubit = await detail(repo);
    await render(tester, cubit);
    await tester.tap(find.text(MoneyTransferKeys.reverse.ar));
    await tester.pumpAndSettle();
    final editor = find.byType(EntityEditor);
    Finder inside(Finder matching) =>
        find.descendant(of: editor, matching: matching);

    expect(inside(find.text(sourceAccount.name)), findsOneWidget);
    expect(inside(find.byType(EditableText)), findsOneWidget);
    await tester.enterText(inside(find.byType(EditableText)), 'سبب خاص');
    cubit.access.clear();
    await tester.pumpAndSettle();

    expect(inside(find.text(ErpErrorKeys.permissionDenied.ar)), findsOneWidget);
    expect(inside(find.text(sourceAccount.name)), findsNothing);
    expect(inside(find.text(destinationAccount.name)), findsNothing);
    expect(inside(find.text(MoneyTransferKeys.sent.ar)), findsNothing);
    expect(inside(find.text(MoneyTransferKeys.received.ar)), findsNothing);
    expect(inside(find.byType(EditableText)), findsNothing);
    expect(repo.reversals, 0);
  });

  test('pending blocks writes until reload and ERP02 refreshes details', () async {
    final repo = FixtureTransfers()
      ..record = record()
      ..reversing = Completer<Either<Failure, int>>();
    final cubit = await detail(repo);
    repo.reversing!.complete(const Left(TransferWritePending(15)));
    await cubit.reverse('duplicate');
    expect(cubit.state.blocked, isTrue);
    expect(cubit.canReverse, isFalse);
    await cubit.load();
    expect(cubit.canReverse, isTrue);
    repo.record = record(status: TransferStatus.reversed);
    repo.opposite = record(original: 15);
    repo.reversing = Completer<Either<Failure, int>>()
      ..complete(const Left(ValidationFailure(messageKey: ErpErrorKeys.docBadTransition)));
    await cubit.reverse('duplicate');
    expect(cubit.state.reversal?.id, 16);
    expect(cubit.canReverse, isFalse);
  });
}
