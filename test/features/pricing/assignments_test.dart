import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import '../../core/network/api_client_test.dart' show clientFor;
import 'package:accounting_software/app/features/pricing/price_lists/data/assignments_remote.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/pricing/price_lists/domain/assignments.dart';
import 'package:accounting_software/app/features/pricing/price_lists/presentation/assignment_form.dart';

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
      testWidgets('layout $width rtl=$rtl', (tester) async {
        await pumpScreenMatrix(
          tester,
          width: width,
          direction: rtl ? TextDirection.rtl : TextDirection.ltr,
          dark: rtl,
          home: Scaffold(
            body: SingleChildScrollView(
              child: AssignmentForm(
                repository: _Repo(),
                user: 'u',
                allowed: () => true,
              ),
            ),
          ),
        );
      });
    }
  }
}
