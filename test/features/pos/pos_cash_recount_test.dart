import 'package:accounting_software/app/core/error/exceptions/api_exception.dart';
import 'package:accounting_software/app/core/foundation/types/api_result.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text_field/app_text_field.dart';
import 'package:accounting_software/app/core/network/api_client_interface.dart';
import 'package:accounting_software/app/core/network/api_end_points.dart';
import 'package:accounting_software/app/features/pos/data/pos_repository.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/domain/pos_models.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_close.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';
import 'pos_cashier_test_fixture.dart';

class _RecountApi extends Fake implements IApiClient {
  final attempts = <PosJson>[];
  final calls = <String>[];
  String? failNext;

  @override
  Future<ApiResult<T>> post<T>(
    AppEndpoint path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    JsonFactory<T>? fromJson,
    JsonListFactory<T>? fromJsonList,
    CancelToken? cancelToken,
    bool requiresAuth = true,
  }) async {
    final request = data as PosJson;
    final endpoint = path.toStringPath().split('/').last;
    calls.add(endpoint);
    if (endpoint == failNext) {
      failNext = null;
      return ApiFailure(ApiException.notFound(errorCode: 'TEST'));
    }
    switch (endpoint) {
      case 'pos_shift_summary':
        return ApiSuccess(
          fromJson!({
            'invoice_count': 0,
            'held_count': 0,
            'count_recorded': attempts.isNotEmpty,
          }),
        );
      case 'pos_cash_currencies':
        return ApiSuccess(
          fromJsonList!([
            {'account_id': 20, 'currency_id': 3},
          ]),
        );
      case 'pos_expected_cash':
        attempts.add(request);
        final count = (request['p_counts'] as List<PosJson>).single;
        return ApiSuccess(
          fromJsonList!([
            {
              'account_id': 20,
              'currency_id': 3,
              'counted_amount': count['counted_amount'],
              'expected_amount': count['counted_amount'],
              'difference': '0',
            },
          ]),
        );
      case 'pos_close_shift':
        return ApiFailure(
          ApiException.erp(errorCode: 'ERP22', details: 'POS_RECOUNT_REQUIRED'),
        );
      default:
        throw StateError('Unexpected POS endpoint');
    }
  }
}

Finder _action(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

void main() {
  for (final endpoint in ['pos_cash_currencies', 'pos_shift_summary']) {
    testWidgets('cashier can retry initial close setup after $endpoint fails', (tester) async {
      useTranslations(const Locale('en'));
      setScreenSize(tester, const Size(390, 844));
      final api = _RecountApi()..failNext = endpoint;
      final controller = cashierController(repository: PosRepository(api));
      await tester.pumpWidget(buildTestApp(
        direction: TextDirection.ltr,
        home: Scaffold(body: PosClose(controller: controller, session: 7)),
      ));
      await tester.pumpAndSettle();
      expect(find.text(PosKeys.expected.en), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      expect(_action(PosKeys.retry), findsOneWidget);
      await tester.tap(_action(PosKeys.retry));
      await tester.pumpAndSettle();
      expect(api.calls.where((name) => name == endpoint), hasLength(2));
      expect(controller.notice, isNull);
      expect(_action(PosKeys.retry), findsNothing);
      expect(find.text(PosKeys.expected.en), findsNothing);
      await tester.enterText(find.byType(EditableText).first, '5');
      await tester.tap(_action(PosKeys.preview));
      await tester.pumpAndSettle();
      expect(find.text(PosKeys.expected.en), findsOneWidget);
      expect(api.attempts, hasLength(1));
    });
  }

  for (final (locale, direction, size, textScale) in [
    (const Locale('en'), TextDirection.ltr, const Size(1280, 900), 1.0),
    (const Locale('ar'), TextDirection.rtl, const Size(390, 844), 1.5),
  ]) {
    testWidgets(
      'stale close requires a fresh blind count in ${locale.languageCode}',
      (tester) async {
        useTranslations(locale);
        setScreenSize(tester, size);
        final api = _RecountApi();
        final controller = cashierController(repository: PosRepository(api));
        addTearDown(controller.close);
        final expected = find.text(
          locale.languageCode == 'ar'
              ? PosKeys.expected.ar
              : PosKeys.expected.en,
        );

        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            locale: locale,
            textScale: textScale,
            home: Scaffold(body: PosClose(controller: controller, session: 7)),
          ),
        );
        await tester.pumpAndSettle();
        expect(expected, findsNothing);
        final counted = find.byType(EditableText).first;
        await tester.enterText(counted, '5');
        await tester.tap(_action(PosKeys.preview));
        await tester.pumpAndSettle();
        expect(expected, findsOneWidget);

        await tester.tap(_action(PosKeys.close));
        await tester.pumpAndSettle();
        await tester.tap(_action(PosKeys.confirm));
        await tester.pumpAndSettle();
        expect(controller.notice, PosKeys.cashRecountRequired);
        expect(expected, findsNothing);
        expect(_action(PosKeys.close), findsNothing);
        expect(tester.widget<EditableText>(counted).controller.text, isEmpty);
        expect(api.attempts, hasLength(1));

        await tester.enterText(counted, '4');
        await tester.tap(_action(PosKeys.recount));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is AppTextField &&
                  widget.labelKey == PosKeys.recountReason,
            ),
            matching: find.byType(EditableText),
          ),
          'Drawer movement',
        );
        await tester.pump();
        await tester.tap(_action(PosKeys.confirm));
        await tester.pumpAndSettle();
        expect(api.attempts, hasLength(2));
        expect(
          api.attempts.last['p_attempt'],
          isNot(api.attempts.first['p_attempt']),
        );
        expect(api.attempts.last['p_recount_reason'], 'Drawer movement');
        expect(expected, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
