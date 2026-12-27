import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_money/app_money_input.dart';
import 'package:accounting_software/app/features/pos/domain/pos_keys.dart';
import 'package:accounting_software/app/features/pos/presentation/pos_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/localized_app.dart';

Finder _button(PosKeys key) => find.byWidgetPredicate(
  (widget) => widget is AppButton && widget.labelKey == key,
);

void main() {
  setUp(() => useTranslations(const Locale('en')));

  testWidgets('quantity is validated and can be confirmed from the keyboard', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await posAmountDialog(context, PosKeys.quantity, '2');
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppMoneyInput), findsNothing);
    final quantity = find.byType(EditableText);
    expect(quantity, findsOneWidget);

    await tester.enterText(quantity, '0');
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(_button(PosKeys.confirm)).onPressed, isNull);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(quantity, findsOneWidget);
    expect(result, isNull);

    await tester.enterText(quantity, '٣');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();
    expect(quantity, findsNothing);
    expect(result, '3');
  });

}
