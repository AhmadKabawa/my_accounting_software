import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/purchasing/returns/domain/return_access.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/pages/return_document_page.dart';
import 'package:accounting_software/app/features/purchasing/returns/presentation/return_editor_cubit.dart';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';
import 'return_fixture.dart';

class _Access extends Mock implements AccessRepository {}

void main() {
  test('return scope ignores other grants but detects effective access changes', () {
    final original = ReturnAccess(returnSnapshot()).scopeKey(1);
    expect(
      ReturnAccess(returnSnapshot(permissions: {...returnPermissions,
        const Permission('sales.view')})).scopeKey(1),
      original,
    );
    expect(ReturnAccess(returnSnapshot(operate: false)).scopeKey(1),
      isNot(original));
    expect(ReturnAccess(returnSnapshot()).scopeKey(2), isNot(original));
    expect(const ReturnAccess(null).scopeKey(1), isNull);
  });

  testWidgets('a scope-equivalent access refresh preserves return draft and request identity', (tester) async {
    useTranslations(const Locale('en'));
    final accessRepo = _Access();
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(returnSnapshot()));
    final access = AccessCubit(getMyAccess: GetMyAccessUseCase(accessRepo));
    addTearDown(access.close);
    await access.load();
    final returns = ReturnRepositoryFake();
    await pumpScreenMatrix(
      tester, width: 900, direction: TextDirection.ltr, dark: false,
      home: Scaffold(body: ReturnDocumentPage(
        repository: returns, access: access, invoice: 4, warehouse: 2, variant: 20,
      )),
    );

    ReturnEditorCubit editor() => tester.element(
      find.byType(ReturnDocumentView),
    ).read<ReturnEditorCubit>();
    final initial = editor();
    initial.update(initial.draft.change(reason: 'Keep my draft'));
    initial.quantity(10, '1');
    await tester.pump();
    final requestId = initial.draft.requestId;
    final stockChecks = returns.stockChecks;
    expect(initial.dirty, isTrue);

    final pending = Completer<Either<Failure, AccessSnapshot>>();
    when(accessRepo.getMyAccess).thenAnswer((_) => pending.future);
    final refresh = access.load();
    await tester.pump();
    expect(find.byType(ReturnDocumentView), findsNothing);
    expect(initial.isClosed, isFalse);
    expect(initial.access().canWrite, isFalse);
    pending.complete(const Left(ServerFailure()));
    await refresh;
    await tester.pumpAndSettle();
    expect(find.byType(ReturnDocumentView), findsNothing);
    expect(initial.isClosed, isFalse);
    expect(initial.access().canWrite, isFalse);
    when(accessRepo.getMyAccess).thenAnswer((_) async => Right(returnSnapshot(permissions: {
      ...returnPermissions, const Permission('sales.view'),
    })));
    await access.retry();
    await tester.pumpAndSettle();
    expect(editor(), same(initial));
    expect(editor().draft.requestId, requestId);
    expect(editor().draft.reason, 'Keep my draft');
    expect(editor().draft.quantities[10], '1');
    expect(returns.stockChecks, stockChecks);

    when(accessRepo.getMyAccess).thenAnswer(
      (_) async => Right(returnSnapshot(permissions: const {})),
    );
    await access.load();
    await tester.pumpAndSettle();
    expect(find.byType(ReturnDocumentView), findsNothing);
    expect(initial.isClosed, isTrue);
    expect(initial.access().canWrite, isFalse);
  });
}
