import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permissions.dart';
import 'package:accounting_software/app/core/di/service_locator.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/features/pricing/price_lists/data/assignments_remote.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/assignments.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/assignment_form.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/assignment_keys.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/routing/assignment_actions.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/network/api_client_test.dart' show clientFor;
import '../../helpers/localized_app.dart';
import '../../helpers/screen_matrix.dart';

class _Access implements AccessRepository {
  @override
  Future<Either<Failure, AccessSnapshot>> getMyAccess() async => Right(
    AccessSnapshot(
      userId: 'operator',
      username: 'operator',
      email: null,
      isSuperAdmin: false,
      roles: const [],
      permissions: {Permissions.users.manage},
      branches: const [],
      warehouses: const [],
      posTerminals: const [],
    ),
  );
}

class _Repo implements AssignmentRepository {
  final links = {1: true};
  int adds = 0;
  bool fail = false;
  @override
  Future<PriceChoices> choices({int? terminalBranch}) async => {
    1: 'Retail',
    2: 'Trade',
  };
  @override
  Future<ListLinks> read(Object target) async => {...links};
  @override
  Future<void> insert(Object target, int id) async {
    adds++;
    links[id] = false;
  }

  @override
  Future<void> toggle(Object target, int id, bool primary) async {
    if (fail) throw const NetworkFailure();
    links[id] = primary;
  }

  @override
  Future<void> remove(Object target, int id) async {
    links.remove(id);
  }
}

void main() {
  test('assignment insert and default update accept empty REST responses', () async {
    final repository = AssignmentsRemote(clientFor('', status: 204));
    await repository.insert('user-id', 3);
    await repository.toggle('user-id', 3, true);
  });

  test(
    'permission, one default, duplicate, partial failure and authoritative refresh',
    () async {
      final repo = _Repo();
      bool allowed = false;
      final save = SaveAssignments(repo, () => allowed);
      Future<dynamic> attempt() => save('user', {1: true}, {2}, 2);
      await expectLater(attempt(), throwsA(isA<PermissionFailure>()));
      allowed = true;
      await expectLater(
        save('user', {1: true}, {2}, 1),
        throwsA(isA<ValidationFailure>()),
      );
      repo.fail = true;
      final attempts = await Future.wait([attempt(), attempt()]);
      expect(attempts.last, isNull);
      expect(attempts.first.actual, {1: true, 2: false});
      expect(attempts.first.complete, isFalse);
      repo.fail = false;
      expect((await save('user', {...repo.links}, {2}, 2))!.complete, isTrue);
      expect(repo.adds, 1);
    },
  );
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final rtl in [true, false]) {
      testWidgets('assignment opens at $width rtl=$rtl', (tester) async {
        useTranslations(Locale(rtl ? 'ar' : 'en'));
        final access = AccessCubit(getMyAccess: GetMyAccessUseCase(_Access()));
        sl.registerSingleton<AssignmentRepository>(_Repo());
        addTearDown(() async {
          await access.close();
          await sl.unregister<AssignmentRepository>();
        });
        await access.load();

        await pumpScreenMatrix(
          tester,
          width: width,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          dark: rtl,
          home: Scaffold(
            body: Center(child: AssignmentButton(access: access, user: 'u')),
          ),
        );
        final launcher = find.byWidgetPredicate(
          (widget) =>
              widget is AppButton && widget.labelKey == AssignmentKeys.title,
        );
        expect(launcher, findsOneWidget);
        await tester.tap(launcher);
        await tester.pumpAndSettle();
        expect(find.byType(AssignmentForm), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
