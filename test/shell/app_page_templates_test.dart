import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_empty_state/app_empty_state.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_page_template/app_page_templates.dart';
import '../helpers/localized_app.dart';

void main() {
  setUpAll(() => useTranslations(const Locale('en')));

  testWidgets('confirming discard exits and shows the guard only once', (
    tester,
  ) async {
    var discarded = 0;

    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      body: FormPageTemplate(
                        titleKey: TemplateKeys.save,
                        dirty: true,
                        onDiscard: () => discarded++,
                        child: const Text('Form'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await Navigator.of(
      tester.element(find.byType(FormPageTemplate)),
    ).maybePop();
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmDialogContent), findsOneWidget);

    await tester.tap(find.text(CommonKeys.confirm.en));
    await tester.pumpAndSettle();

    expect(find.text('Open form'), findsOneWidget);
    expect(find.byType(ConfirmDialogContent), findsNothing);
    expect(discarded, 1);
  });

  testWidgets(
    'uses the registered default message for an error without a key',
    (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          home: Scaffold(
            body: FormPageTemplate(
              titleKey: TemplateKeys.save,
              state: AppPageState.error,
              child: const Text('Form'),
            ),
          ),
        ),
      );

      expect(find.text(TemplateKeys.defaultError.en), findsOneWidget);
    },
  );

  testWidgets('uses a ListView child without nesting another scroll view', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormPageTemplate(
            titleKey: TemplateKeys.save,
            child: ListView(children: const [Text('Scrollable form row')]),
          ),
        ),
      ),
    );

    expect(find.text('Scrollable form row'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fixed summary remains outside the scroll and above actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormPageTemplate(
            titleKey: TemplateKeys.save,
            onSave: () {},
            footerSummary: const Text('Fixed summary'),
            child: ListView(children: const [Text('Scrollable row')]),
          ),
        ),
      ),
    );
    final summary = find.text('Fixed summary');
    expect(find.descendant(of: find.byType(ListView), matching: summary), findsNothing);
    expect(tester.getRect(summary).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(AppButton)).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving disables the single save action and shows progress', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormPageTemplate(
            titleKey: TemplateKeys.save,
            onSave: () {},
            saving: true,
            child: const Text('Form'),
          ),
        ),
      ),
    );

    final button = tester.widget<AppButton>(find.byType(AppButton));
    expect(button.isLoading, isTrue);
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
  testWidgets('loading stays inside the scroll viewport without Expanded', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormPageTemplate(
            titleKey: TemplateKeys.save,
            state: AppPageState.loading,
            child: const Text('Form'),
          ),
        ),
      ),
    );
    final scroll = find.byType(SingleChildScrollView);
    expect(scroll, findsOneWidget);
    expect(
      find.descendant(of: scroll, matching: find.byType(Expanded)),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty state is vertically centered in the scroll viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildTestApp(
        home: Scaffold(
          body: FormPageTemplate(
            titleKey: TemplateKeys.save,
            state: AppPageState.empty,
            child: const Text('Form'),
          ),
        ),
      ),
    );
    expect(find.byType(AppEmptyState), findsOneWidget);
    final emptyCenter = tester.getCenter(find.byType(AppEmptyState));
    final viewportCenter = tester.getCenter(find.byType(SingleChildScrollView));
    expect((emptyCenter.dy - viewportCenter.dy).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(360, 800), Size(800, 900), Size(1200, 900)]) {
    for (final direction in TextDirection.values) {
      testWidgets('form page cap and footer at ${size.width} ${direction.name}', (
        tester,
      ) async {
        setScreenSize(tester, size);
        const bodyKey = ValueKey('form-body');
        await tester.pumpWidget(
          buildTestApp(
            direction: direction,
            home: Scaffold(
              body: FormPageTemplate(
                titleKey: TemplateKeys.emptyTitle,
                onCancel: () {},
                onSave: () {},
                child: const SizedBox(
                  key: bodyKey,
                  width: double.infinity,
                  height: 80,
                ),
              ),
            ),
          ),
        );
        final body = tester.getRect(find.byKey(bodyKey));
        final context = tester.element(find.byKey(bodyKey));
        final cap = AppComponentSize.formContentWidth.of(context);
        final paddedWidth = size.width - context.ui.spacing.md * 2;
        expect(body.width, closeTo(paddedWidth < cap ? paddedWidth : cap, 0.01));
        expect(body.center.dx, closeTo(size.width / 2, 0.01));
        final save = tester.getRect(
          find.widgetWithText(AppButton, TemplateKeys.save.en),
        );
        expect(save.top, greaterThan(body.top));
        expect(
          direction == TextDirection.ltr ? save.right : save.left,
          closeTo(direction == TextDirection.ltr ? body.right : body.left, 0.01),
        );
        if (size.width != 360) expect(save.width, lessThan(body.width));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('canceling discard keeps the form and does not discard', (
    tester,
  ) async {
    var discarded = 0;
    await tester.pumpWidget(
      buildTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      body: FormPageTemplate(
                        titleKey: TemplateKeys.save,
                        dirty: true,
                        onDiscard: () => discarded++,
                        child: const Text('Form'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await Navigator.of(
      tester.element(find.byType(FormPageTemplate)),
    ).maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(ConfirmDialogContent), findsOneWidget);
    await tester.tap(find.text(CommonKeys.cancel.en));
    await tester.pumpAndSettle();
    expect(find.text('Form'), findsOneWidget);
    expect(find.byType(ConfirmDialogContent), findsNothing);
    expect(discarded, 0);
  });
}
