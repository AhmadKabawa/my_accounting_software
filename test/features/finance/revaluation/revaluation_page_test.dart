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
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_text.dart';
import 'package:accounting_software/app/core/presentation/widgets/core_entity_picker_field/core_entity_picker_field.dart';
import 'package:accounting_software/app/features/finance/revaluation/data/revaluation_remote.dart';
import 'package:accounting_software/app/features/finance/revaluation/domain/revaluation.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_keys.dart';
import 'package:accounting_software/app/features/finance/revaluation/presentation/revaluation_page.dart';

import '../../../helpers/localized_app.dart';

class _Access extends Mock implements AccessRepository {}

class _Api extends Mock implements IApiClient {}

class _Remote extends RevaluationRemote {
  _Remote() : super(_Api());
  final actions = <RevaluationAction>[];

  @override
  Future<ApiResult<RevaluationData>> read(int branch, int? period) async {
    expect(branch, 4);
    return ApiSuccess(
      RevaluationData.fromJson({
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
  Future<ApiResult<int>> run(
    RevaluationAction action,
    int branch,
    int period,
  ) async {
    expect((branch, period), (4, 5));
    actions.add(action);
    return const ApiSuccess(8);
  }
}

void main() {
  testWidgets(
    'review precedes posting and the reversal uses its own confirmed action',
    (tester) async {
      setScreenSize(tester, const Size(980, 1350));
      useTranslations(const Locale('en'));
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
      final remote = _Remote();
      await tester.pumpWidget(
        buildTestApp(
          home: BlocProvider.value(
            value: access,
            child: Scaffold(body: RevaluationPage(remote: remote)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      tester
          .widget<CoreEntityPickerField<int>>(
            find.byType(CoreEntityPickerField<int>),
          )
          .onChanged([5]);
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
      expect(find.byType(AppMoneyText), findsNWidgets(3));
      await run(RevaluationKeys.postAction);
      expect(find.text(RevaluationKeys.posted.en), findsOneWidget);
      await run(RevaluationKeys.reverseAction);
      expect(find.text(RevaluationKeys.reversed.en), findsOneWidget);
      expect(remote.actions, RevaluationAction.values);
    },
  );
}
