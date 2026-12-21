import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_action_bar.dart';
import '../../../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  for (final size in const [Size(360, 800), Size(800, 900), Size(1200, 900)]) {
    for (final direction in TextDirection.values) {
      testWidgets('form actions at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        var cancels = 0;
        var saves = 0;
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: Align(
                alignment: AlignmentDirectional.topCenter,
                child: FormActionBar(
                  onCancel: () => cancels++,
                  onSave: () => saves++,
                ),
              ),
            ),
          ),
        );
        final cancel = find.widgetWithText(AppButton, CommonKeys.cancel.en);
        final save = find.widgetWithText(AppButton, CommonKeys.save.en);
        final a = tester.getRect(cancel);
        final b = tester.getRect(save);
        final context = tester.element(save);
        final gap = context.ui.spacing.sm;
        final min = AppComponentSize.formActionMinWidth.of(context);
        expect(a.width, greaterThanOrEqualTo(min));
        expect(b.width, greaterThanOrEqualTo(min));
        if (direction == TextDirection.ltr) {
          expect(b.left - a.right, closeTo(gap, 0.01));
          expect(b.right, closeTo(size.width, 0.01));
        } else {
          expect(a.left - b.right, closeTo(gap, 0.01));
          expect(b.left, closeTo(0, 0.01));
        }
        if (size.width == 360) {
          expect(a.width + b.width + gap, closeTo(size.width, 0.01));
        } else {
          expect(a.width + b.width + gap, lessThan(size.width));
        }
        await tester.tap(cancel);
        await tester.tap(save);
        expect(cancels, 1);
        expect(saves, 1);
        expect(tester.takeException(), isNull);
      });

      testWidgets('saving and permissions at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        var taps = 0;
        Future<void> pump({required bool saving, required bool enabled}) =>
            tester.pumpWidget(
              buildTestApp(
                direction: direction,
                home: Scaffold(
                  body: FormActionBar(
                    onCancel: () => taps++,
                    onSave: () => taps++,
                    saving: saving,
                    saveEnabled: enabled,
                  ),
                ),
              ),
            );
        await pump(saving: true, enabled: true);
        final cancel = find.widgetWithText(AppButton, CommonKeys.cancel.en);
        final save = find.widgetWithText(AppButton, CommonKeys.save.en);
        expect(tester.widget<AppButton>(cancel).onPressed, isNull);
        expect(tester.widget<AppButton>(save).onPressed, isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(cancel, warnIfMissed: false);
        await tester.tap(save, warnIfMissed: false);
        expect(taps, 0);

        await pump(saving: false, enabled: false);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(tester.widget<AppButton>(save).onPressed, isNull);
        expect(tester.widget<AppButton>(cancel).onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      });

      testWidgets('button group never expands at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: AppButtonGroup(
                buttons: [
                  AppButton(CommonKeys.cancel, onPressed: () {}, expand: true),
                  AppButton(CommonKeys.save, onPressed: () {}),
                ],
              ),
            ),
          ),
        );
        final buttons = find.byType(AppButton);
        expect(buttons, findsNWidgets(2));
        final a = tester.getRect(buttons.first);
        final b = tester.getRect(buttons.last);
        expect(tester.widget<AppButton>(buttons.first).expand, isFalse);
        expect(a.width + b.width, lessThan(size.width));
        final gap = tester.element(buttons.first).ui.spacing.sm;
        expect(
          direction == TextDirection.ltr ? b.left - a.right : a.left - b.right,
          closeTo(gap, 0.01),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('extremely narrow phone stacks rather than overflowing', (
    tester,
  ) async {
    setScreenSize(tester, const Size(360, 800));
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 180,
              child: FormActionBar(onCancel: () {}, onSave: () {}),
            ),
          ),
        ),
      ),
    );
    final a = tester.getRect(
      find.widgetWithText(AppButton, CommonKeys.cancel.en),
    );
    final b = tester.getRect(find.widgetWithText(AppButton, CommonKeys.save.en));
    expect(b.top, greaterThan(a.bottom));
    expect(b.width, 180);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no actions do not reserve height', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        home: const Scaffold(
          body: Column(children: [FormActionBar()]),
        ),
      ),
    );
    expect(tester.getSize(find.byType(FormActionBar)).height, 0);
    expect(find.byType(AppButton), findsNothing);
  });
}
