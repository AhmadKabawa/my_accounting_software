import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/screen_matrix.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/types/paginated_result.dart';
import 'package:accounting_software/app/features/admin/audit/domain/audit.dart';
import 'package:accounting_software/app/features/admin/audit/domain/audit_query.dart';
import 'package:accounting_software/app/features/admin/audit/data/audit_remote.dart';
import 'package:accounting_software/app/features/admin/audit/presentation/audit_detail.dart';

final row = AuditRecord(
  4,
  DateTime.utc(2026),
  'UPDATE',
  'users',
  '123',
  'actor',
  'review',
  {'name': 'Jane', 'password': 'old'},
  {'name': 'Mary', 'password': 'new'},
);

class _Repo implements AuditRepository {
  int calls = 0;
  @override
  Future<PaginatedResult<AuditRecord>> list(AuditQuery q, int? branch) async {
    calls++;
    if (q.page > 1) throw const NetworkFailure();
    return PaginatedResult(
      items: [row],
      currentPage: 1,
      totalPages: 1,
      totalCount: 1,
    );
  }
}

void main() {
  test(
    'access, single in-flight request, server filters, redaction and failed page',
    () async {
      final repo = _Repo();
      bool allowed = false;
      final reads = AuditReads(repo, () => allowed);
      const q = AuditQuery(kind: 'UPDATE', entity: 'users', user: 'u');
      await expectLater(reads.fetch(q), throwsA(isA<PermissionFailure>()));
      allowed = true;
      await Future.wait([reads.fetch(q), reads.fetch(q)]);
      expect(repo.calls, 1);
      expect(row.changes.single, ('name', 'Jane', 'Mary'));
      expect(AuditRemote.parameters(q)['action'], 'eq.UPDATE');
      expect(AuditRemote.parameters(q)['entity_type'], 'eq.users');
      expect(AuditRemote.parameters(q)['user_id'], 'eq.u');
      await expectLater(
        reads.fetch(q.withPage(2)),
        throwsA(isA<NetworkFailure>()),
      );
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
          home: Scaffold(body: SingleChildScrollView(child: AuditDiff(row))),
        );
      });
    }
  }
}
