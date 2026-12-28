import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/access/domain/access_repository.dart';
import 'package:accounting_software/app/core/access/domain/get_my_access_usecase.dart';
import 'package:accounting_software/app/core/access/models/access_snapshot.dart';
import 'package:accounting_software/app/core/access/permission.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_display_batch.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/flash_messages.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation_repository.dart';
import 'package:accounting_software/app/features/finance/revaluation/data/revaluation_mapping.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation_query.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_page.dart';

import '../../../helpers/localized_app.dart';
import '../../../helpers/screen_matrix.dart';

class _Access extends Mock implements AccessRepository {}

class _Remote implements RevaluationRepository {
  final actions = <RevaluationAction>[];

  @override
  Future<Either<Failure, RevaluationData>> page(
    int branch, RevaluationQuery query,
  ) => read(branch, null);

  @override
  Future<Either<Failure, RevaluationData>> read(int branch, int? period) async {
    expect(branch, 4);
    return Right(
      decodeRevaluationData({
        'base': 1,
        'periods': [
          {
            'id': 5,
            'name': 'November 2026',
            'end_date': '2026-11-30',
            'can_draft': true,
            'can_reverse': true,
          },
        ],
        'currencies': [
          {
            'id': 1,
            'code': 'USD',
            'decimal_places': 2,
            'rounding_method': 'HALF_UP',
          },
          {
            'id': 2,
            'code': 'SYP',
            'decimal_places': 0,
            'rounding_method': 'HALF_UP',
          },
        ],
        'draft': period == null || actions.isEmpty
            ? null
            : {
                'valued_on': '2026-11-30',
                'journal_id': actions.contains(RevaluationAction.post)
                    ? 7
                    : null,
                'reversal_journal_id':
                    actions.contains(RevaluationAction.reverse) ? 8 : null,
                'positions': [
                  {
                    'name': 'Cash',
                    'currency_id': 2,
                    'native': '1520',
                    'carrying_base': '10',
                    'adjustment': '-2',
                  },
                ],
              },
      }),
    );
  }

  @override
  Future<Either<Failure, int>> run(
    RevaluationAction action,
    int branch,
    int period,
  ) async {
    expect((branch, period), (4, 5));
    actions.add(action);
    return const Right(8);
  }
}

Future<AccessCubit> _access() async {
  final repo = _Access();
  when(repo.getMyAccess).thenAnswer(
    (_) async => const Right(
      AccessSnapshot(
        userId: 'user',
        username: 'operator',
        email: null,
        isSuperAdmin: false,
        roles: [],
        permissions: {Permission('accounting.post')},
        branches: [
          AccessBranch(
            id: 4,
            code: 'A',
            name: 'Branch',
            canView: true,
            canOperate: true,
          ),
        ],
        warehouses: [],
        posTerminals: [],
      ),
    ),
  );
  final access = AccessCubit(getMyAccess: GetMyAccessUseCase(repo));
  addTearDown(access.close);
  await access.load();
  return access;
}

void main() {
  for (final width in [360.0, 600.0, 900.0, 1200.0]) {
    for (final direction in TextDirection.values) {
      for (final dark in [false, true]) {
        testWidgets('revaluation positions at $width $direction dark=$dark', (
          tester,
        ) async {
          useTranslations(Locale(direction == TextDirection.rtl ? 'ar' : 'en'));
          final access = await _access();
          final remote = _Remote()..actions.add(RevaluationAction.draft);
          await pumpScreenMatrix(
            tester,
            width: width,
            direction: direction,
            dark: dark,
            home: BlocProvider.value(
              value: access,
              child: Scaffold(
                body: RevaluationPage(
                  remote: remote,
                  messages: FlashMessages(),
                  period: 5,
                ),
              ),
            ),
          );
          expect(find.byType(AppBatchedMoneyText), findsNWidgets(3));
        });
      }
    }
  }
  testWidgets(
    'review precedes posting and the reversal uses its own confirmed action',
    (tester) async {
      setScreenSize(tester, const Size(980, 1350));
      useTranslations(const Locale('en'));
      final access = await _access();
      final remote = _Remote();
      await tester.pumpWidget(
        buildTestApp(
          home: BlocProvider.value(
            value: access,
            child: Scaffold(
              body: RevaluationPage(
                remote: remote,
                messages: FlashMessages(),
                period: 5,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(RevaluationKeys.postAction.en), findsNothing);
      Future<void> run(RevaluationKeys action) async {
        final button = find.text(action.en);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
      }

      await run(RevaluationKeys.draftAction);
      expect(find.byType(AppBatchedMoneyText), findsNWidgets(3));
      await run(RevaluationKeys.postAction);
      expect(find.text(RevaluationKeys.posted.en), findsOneWidget);
      await run(RevaluationKeys.reverseAction);
      expect(find.text(RevaluationKeys.reversed.en), findsOneWidget);
      expect(remote.actions, RevaluationAction.values);
    },
  );
}
