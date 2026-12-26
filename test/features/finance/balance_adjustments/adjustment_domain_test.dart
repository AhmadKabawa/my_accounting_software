import 'dart:async';

import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/foundation/money/money.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_lookups.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/data/adjustment_repository.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_access.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_query.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/adjustment_submission.dart';
import 'package:accounting_software/app/features/finance/balance_adjustments/domain/balance_adjustment.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';

final _draft = AdjustmentDraft(
  partyId: 7,
  amount: Money.parse('123456789012.1234', 1),
  side: AdjustmentSide.credit,
  reasonId: 6,
  date: DateTime(2026, 12, 26),
);

BalanceAdjustment _row(String status) => BalanceAdjustment(
  id: 81,
  number: 'A-81',
  partyId: 7,
  partyName: 'Test',
  currency: const AdjustmentCurrency(1, 'USD', 2),
  side: _draft.side,
  amount: _draft.amount,
  reasonId: 6,
  reason: 'Test',
  status: status,
  date: _draft.date,
);

void main() {
  test('read and write access match global adjustment RLS', () {
    for (final read in [
      'accounting.view',
      'parties.view',
      'balance.adjust',
      'finance.view',
    ]) {
      expect(Permission(read).covers(AdjustmentAccess.read), isTrue);
    }
    expect(
      const Permission('accounting.post').covers(AdjustmentAccess.manage),
      isFalse,
    );
    expect(
      const Permission('balance.adjust').covers(AdjustmentAccess.manage),
      isTrue,
    );
  });

  test(
    'search, sorting, date and side apply before paging without branch filter',
    () {
      final params = AdjustmentRepository.parameters(
        AdjustmentQuery(
          search: 'invoice',
          sort: AdjustmentSort.amount,
          partyId: 3,
          currencyId: 2,
          side: AdjustmentSide.credit,
          status: 'DRAFT',
          from: DateTime(2026, 12, 1),
          through: DateTime(2026, 12, 26),
        ),
      );
      expect(params['party_search.name'], 'ilike."*invoice*"');
      expect(params['or'], contains('adjustment_number.ilike.'));
      expect(params['order'], 'currency_id.asc,amount.desc,id.asc');
      expect(params['party_id'], 'eq.3');
      expect(params['currency_id'], 'eq.2');
      expect(params['side'], 'eq.CREDIT');
      expect(params['status'], 'eq.DRAFT');
      expect(
        params['and'],
        contains(DateTime(2026, 12, 27).toUtc().toIso8601String()),
      );
      expect(params, isNot(contains('branch_id')));
    },
  );

  test('amount is exact; draft payload cannot transition status', () {
    final fields = AdjustmentRepository.draftFields(_draft);
    expect(fields['amount'], '123456789012.1234');
    expect(fields['side'], 'CREDIT');
    expect(fields, isNot(contains('status')));
    expect(fields, isNot(contains('branch_id')));
    expect(
      _draft.after(Money.parse('100', 1)),
      Money.parse('-123456788912.1234', 1),
    );
    expect(_draft.after(null), isNull);
  });

  test('default reason is last valid or unique; no arbitrary reason', () {
    const reasons = [AdjustmentOption(2, 'B'), AdjustmentOption(4, 'A')];
    expect(AdjustmentLookups.defaultReason(reasons, 4), 4);
    expect(AdjustmentLookups.defaultReason(reasons, 10), isNull);
    expect(AdjustmentLookups.defaultReason(reasons.take(1).toList(), null), 2);
  });

  test(
    'post failure retains id, repeated submit is blocked, retry same draft',
    () async {
      final savedIds = <int?>[];
      final posts = <int>[];
      final firstPost = Completer<Either<Failure, Unit>>();
      final submission = AdjustmentSubmission(
        read: (id) async => Right(_row('DRAFT')),
        save: (_, {id}) async {
          savedIds.add(id);
          return const Right(81);
        },
        post: (id) async {
          posts.add(id);
          return posts.length == 1 ? firstPost.future : const Right(unit);
        },
        allowed: () => true,
      );
      final first = submission.submit(_draft, shouldPost: true);
      expect(submission.busy, isTrue);
      expect(
        (await submission.submit(_draft, shouldPost: true)).isLeft(),
        isTrue,
      );
      firstPost.complete(const Left(NetworkFailure()));
      expect((await first).isLeft(), isTrue);
      expect(submission.id, 81);
      expect(
        (await submission.submit(_draft, shouldPost: true)).isRight(),
        isTrue,
      );
      expect(savedIds, [null, 81]);
      expect(posts, [81, 81]);
    },
  );

  test(
    'lost successful post response is reconciled without another RPC',
    () async {
      final submission = AdjustmentSubmission(
        originalId: 81,
        read: (_) async => Right(_row('POSTED')),
        save: (_, {id}) async => throw StateError('must not save'),
        post: (_) async => throw StateError('must not post'),
        allowed: () => true,
      );
      expect(
        (await submission.submit(_draft, shouldPost: true)).isRight(),
        isTrue,
      );
    },
  );

  test('no permission means no network calls', () async {
    final submission = AdjustmentSubmission(
      read: (_) async => throw StateError('must not read'),
      save: (_, {id}) async => throw StateError('must not save'),
      post: (_) async => throw StateError('must not post'),
      allowed: () => false,
    );
    expect(
      (await submission.submit(_draft, shouldPost: true)).isLeft(),
      isTrue,
    );
  });
}
